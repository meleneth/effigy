# frozen_string_literal: true
module Effigy
  class Part
    include Procedural
    attr_reader :name, :items, :pivot_xy, :position_xy, :attachments, :presentation
    def initialize(name)
      @name, @items = name.to_sym, []
      @attachments = {}
      @presentation = {}
      @pivot_xy, @position_xy = [0, 0], [0, 0]
    end
    def pivot(x, y)
      @pivot_xy = [Float(x), Float(y)]
    end
    def position(x, y)
      @position_xy = [Float(x), Float(y)]
    end
    def anchor(name, x, y)
      name = name.to_sym
      raise ArgumentError, "duplicate anchor #{name}" if attachments.key?(name)
      attachments[name] = [Geometry.number(x), Geometry.number(y)].freeze
    end

    def transform(state)
      Transform.new(position_xy, pivot_xy, state)
    end

    def part(name, **attrs, &block)
      child = Part.new(name)
      child.presentation.merge!(attrs)
      child.instance_eval(&block) if block
      items << child
      child
    end
    %i[rect circle ellipse line polygon polyline].each do |tag|
      define_method(tag) { |**attrs| items << [tag, attrs] }
    end
    def path(d, **attrs)
      items << [:path, attrs.merge(d: d)]
    end
    def flatten
      [self] + items.grep(Part).flat_map(&:flatten)
    end
  end
  class Gradient
    attr_reader :kind, :attributes, :stops
    def initialize(kind, attributes)
      @kind, @attributes, @stops = kind, attributes, []
    end
    def stop(offset, color, opacity: 1, id: nil)
      o, a = Float(offset), Float(opacity)
      raise ArgumentError, "invalid stop" unless o.between?(0, 1) && a.between?(0, 1)
      raise ArgumentError, "unordered stop" if stops.any? && o < stops.last.first
      stops << [o, color, a, id&.to_sym]
    end
  end
  class Model < Part
    include Frames
    include Events
    include Resources
    attr_reader :width, :height, :materials, :clips, :resources
    def initialize(name)
      super
      @materials, @clips, @resources = {}, {}, {}
    end
    def canvas(w, h)
      @width, @height = Float(w), Float(h)
      raise ArgumentError, "invalid canvas" unless [width, height].all? { |v| v.finite? && v.positive? }
    end
    def linear_gradient(name, from:, to:, &block)
      gradient(name, :linearGradient, {x1: from.fetch(0), y1: from.fetch(1), x2: to.fetch(0), y2: to.fetch(1)}, &block)
    end
    def radial_gradient(name, center:, radius:, &block)
      gradient(name, :radialGradient, {cx: center.fetch(0), cy: center.fetch(1), r: radius}, &block)
    end
    def gradient(name, kind, attrs, &block)
      name = name.to_sym
      raise ArgumentError, "duplicate gradient" if materials.key?(name)
      g = Gradient.new(kind, attrs)
      g.instance_eval(&block)
      raise ArgumentError, "missing stops" if g.stops.empty?
      materials[name] = g
    end
    def animation(name, **options, &block)
      name = name.to_sym
      raise ArgumentError, "duplicate clip" if clips.key?(name)
      c = Clip.new(**options)
      c.instance_eval(&block)
      clips[name] = c
    end
    def validate!
      raise ArgumentError, "canvas required" unless width && height
      parts = flatten
      anchor_names = parts.flat_map { |p| p.attachments.keys }
      raise ArgumentError, "duplicate anchor" unless anchor_names.uniq == anchor_names
      names = parts.map(&:name)
      stop_ids = materials.values.flat_map { |g| g.stops.filter_map { |s| s[3] } }
      shape_ids = parts.flat_map do |p|
        p.items.grep(Array).filter_map { |tag, attrs| [attrs[:id].to_sym, tag] if attrs[:id] }
      end
      shape_kinds = shape_ids.to_h
      ids = names + materials.keys + stop_ids + resources.keys + shape_ids.map(&:first)
      raise ArgumentError, "duplicate ID" unless ids.uniq == ids
      raise ArgumentError, "invalid ID" unless ids.all? { |n| /\A[A-Za-z_][\w.-]*\z/.match?(n.to_s) }
      clips.each_value do |c|
        c.events.each do |marker|
          if marker.anchor && !anchor_names.include?(marker.anchor)
            raise ArgumentError, "unknown event anchor #{marker.anchor}"
          end
        end
        c.tracks.each do |t|
          if names.include?(t.target)
            allowed = %i[x y rotation scale_x scale_y opacity]
          elsif materials.key?(t.target)
            allowed = materials.fetch(t.target).kind == :linearGradient ? %i[x1 y1 x2 y2] : %i[cx cy r fx fy]
          elsif shape_kinds[t.target] == :path
            allowed = %i[d]
          elsif stop_ids.include?(t.target)
            allowed = %i[stop_color stop_opacity offset]
          else
            raise ArgumentError, "unknown part or gradient or stop #{t.target}"
          end
          raise ArgumentError, "invalid property #{t.property} for #{t.target}" unless allowed.include?(t.property)
        end
      end
      definitions = materials.transform_values { |g| g.kind.to_s }.merge(resources.transform_values(&:kind))
      parts.each do |p|
        [p.presentation, *p.items.grep(Array).map(&:last)].each do |attrs|
          attrs.each do |key, value|
            next unless value.is_a?(Symbol) && Resources.reference?(key)
            Resources.validate_reference!(key, value, definitions)
          end
        end
      end
      resources.each_value do |resource|
        resource.element.each_recursive do |node|
          node.attributes.each_attribute do |attr|
            if Resources.reference?(attr.name) && (match = /\Aurl\(#([^)]*)\)\z/.match(attr.value))
              Resources.validate_reference!(attr.name, match[1], definitions)
            end
          end
          if node.attributes["id"]
            id = node.attributes["id"].to_sym
            raise ArgumentError, "duplicate ID" if ids.include?(id)
            ids << id
          end
        end
      end
      self
    end
    def pose(animation: nil, time: 0)
      validate!
      animation ? clips.fetch(animation.to_sym).sample(time) : {}
    end

    def svg(animation: nil, time: 0)
      SVG.render(self, pose(animation: animation, time: time))
    end

    def anchors(animation: nil, time: 0)
      evaluate_anchors(pose(animation: animation, time: time))
    end

    # One pose drives both the rendered geometry and attachment metadata.
    def snapshot(animation: nil, time: 0)
      state = pose(animation: animation, time: time)
      [SVG.render(self, state), evaluate_anchors(state)]
    end

    private

    def evaluate_anchors(state)
      result = {}
      walk = lambda do |part, ancestors|
        transforms = [part.transform(state.fetch(part.name, {})), *ancestors]
        part.attachments.each do |name, point|
          result[name] = transforms.reduce(point) { |p, transform| transform.apply(p) }
        end
        part.items.grep(Part).each { |child| walk.call(child, transforms) }
      end
      walk.call(self, [])
      result
    end
  end
end
