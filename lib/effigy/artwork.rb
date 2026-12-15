# frozen_string_literal: true
module Effigy
  # Animates imported artwork without reducing its SVG vocabulary to Part.
  # Each sample starts from the original document, never a previous pose.
  class Artwork
    include Frames
    include Events
    attr_reader :clips

    def initialize(source)
      @source = Document.parse(source).to_svg.freeze
      @clips = {}
      @pivots = {}
      @attachments = {}
    end

    def pivot(id, x, y)
      Document.parse(@source).fetch(id)
      pair = [Float(x), Float(y)]
      raise ArgumentError, "invalid pivot" unless pair.all?(&:finite?)
      @pivots[id.to_sym] = pair.freeze
    end

    def anchor(name, target:, x:, y:)
      name = name.to_sym
      raise ArgumentError, "duplicate anchor #{name}" if @attachments.key?(name)
      document = Document.parse(@source)
      element = document.fetch(target)
      attachment_matrix(document, element)
      @attachments[name] = [target.to_sym, [Geometry.number(x), Geometry.number(y)].freeze].freeze
    end

    def anchors(animation: nil, time: 0)
      evaluate_anchors(sample_document(animation, time))
    end

    def snapshot(animation: nil, time: 0)
      document = sample_document(animation, time)
      [document.to_svg, evaluate_anchors(document)]
    end

    def animation(name, **options, &block)
      name = name.to_sym
      raise ArgumentError, "duplicate clip" if clips.key?(name)
      clip = Clip.new(**options)
      clip.instance_eval(&block)
      document = Document.parse(@source)
      clip.tracks.each do |track|
        element = document.fetch(track.target)
        allowed = case element.name
                  when "g" then %i[x y rotation scale_x scale_y opacity]
                  when "linearGradient" then %i[x1 y1 x2 y2]
                  when "radialGradient" then %i[cx cy r fx fy]
                  when "stop" then %i[stop_color stop_opacity offset]
                  when "path" then %i[d]
                  else []
                  end
        raise ArgumentError, "invalid SVG animation target/property" unless element.namespace == Document::SVG_NS && allowed.include?(track.property)
      end
      clip.events.each do |marker|
        if marker.anchor && !@attachments.key?(marker.anchor)
          raise ArgumentError, "unknown event anchor #{marker.anchor}"
        end
      end
      clips[name] = clip
    end

    def svg(animation: nil, time: 0)
      sample_document(animation, time).to_svg
    end

    private

    def sample_document(animation, time)
      document = Document.parse(@source)
      return document unless animation
      clips.fetch(animation.to_sym).sample(time).each do |id, state|
        element = document.fetch(id)
        if element.name == "path"
          element.add_attribute("d", state.fetch(:d))
          next
        end
        if element.name == "stop"
          state.each { |key, value| element.add_attribute(key.to_s.tr("_", "-"), value.to_s) }
          next
        end
        if %w[linearGradient radialGradient].include?(element.name)
          state.each { |key, value| element.add_attribute(key.to_s, value.to_s) }
          next
        end
        transform = state.keys.any? { |key| key != :opacity }
        if transform
          px, py = @pivots.fetch(id, [0, 0])
          delta = Transform.new([0, 0], [px, py], state).svg
          # Base transform establishes the local coordinate system. Delta
          # operates inside that system, including the local pivot.
          element.add_attribute("transform", [element.attributes["transform"], delta].compact.join(" "))
        end
        element.add_attribute("opacity", state[:opacity].to_s) if state.key?(:opacity)
      end
      document
    end

    def evaluate_anchors(document)
      @attachments.transform_values do |target, point|
        attachment_matrix(document, document.fetch(target)).apply(point)
      end
    end

    # Root SVG user coordinates, not viewport or raster coordinates.
    # Reject coordinate systems we do not currently evaluate.
    def attachment_matrix(document, element)
      matrix = Affine.identity
      unless element.namespace == Document::SVG_NS && %w[g path rect circle ellipse line polygon polyline].include?(element.name)
        raise ArgumentError, "unsupported anchor target #{element.name}"
      end
      node = element
      until node.equal?(document.root)
        unless node.namespace == Document::SVG_NS && %w[g a path rect circle ellipse line polygon polyline].include?(node.name)
          raise ArgumentError, "unsupported anchor ancestor #{node.name}"
        end
        if node.attributes["style"].to_s.match?(/(?:^|;)\s*transform(?:-origin|-box)?\s*:/)
          raise ArgumentError, "CSS transforms are not supported for anchors"
        end
        matrix = Affine.parse(node.attributes["transform"]) * matrix
        node = node.parent
      end
      matrix
    end

  end
end
