# frozen_string_literal: true
module Effigy
  # Definitions use the XML DOM directly; no parallel SVG node hierarchy.
  class Resource
    include Procedural
    attr_reader :kind, :element

    SHAPES = %w[rect circle ellipse line polygon polyline path g use].freeze
    FILTERS = %w[feGaussianBlur feOffset feFlood feComposite feBlend feColorMatrix feMorphology feTurbulence feDisplacementMap feMerge feMergeNode feDropShadow feComponentTransfer feFuncR feFuncG feFuncB feFuncA feImage feTile feConvolveMatrix feDiffuseLighting feSpecularLighting feDistantLight fePointLight feSpotLight].freeze

    def initialize(kind, name, attrs)
      @kind = kind
      @element = REXML::Element.new(kind)
      SVG.attributes(element, attrs.merge(id: name))
    end

    # A deliberately small authoring helper over REXML.
    class Builder
      include Procedural
      def initialize(element, allowed)
        @element, @allowed = element, allowed
      end

      def node(tag, **attrs, &block)
        tag = tag.to_s
        raise ArgumentError, "unsupported resource element #{tag}" unless @allowed.include?(tag)
        child = @element.add_element(tag)
        SVG.attributes(child, attrs)
        Builder.new(child, @allowed).instance_eval(&block) if block
        child
      end

      %i[rect circle ellipse line polygon polyline].each do |tag|
        define_method(tag) { |**attrs| node(tag, **attrs) }
      end

      def path(d, **attrs)
        node(:path, **attrs.merge(d: d))
      end

      def group(**attrs, &block)
        node(:g, **attrs, &block)
      end

      def gaussian_blur(std_deviation:, **attrs)
        node(:feGaussianBlur, **attrs.merge(stdDeviation: std_deviation))
      end

      def offset(dx:, dy:, **attrs)
        node(:feOffset, **attrs.merge(dx: dx, dy: dy))
      end

      def merge(*inputs)
        node(:feMerge) do
          inputs.each { |input| node(:feMergeNode, in: input) }
        end
      end
    end

    def build(&block)
      Builder.new(element, kind == "filter" ? FILTERS : SHAPES).instance_eval(&block) if block
      self
    end
  end

  module Resources
    RESOURCE_TYPES = {clip_path: "clipPath", mask: "mask", pattern: "pattern", filter: "filter"}.freeze
    REFERENCE_TYPES = {fill: %w[pattern linearGradient radialGradient],
                       stroke: %w[pattern linearGradient radialGradient],
                       clip_path: %w[clipPath], mask: %w[mask], filter: %w[filter]}.freeze

    def self.reference?(key)
      REFERENCE_TYPES.key?(key.to_s.tr("-", "_").to_sym)
    end

    def self.validate_reference!(key, value, definitions)
      allowed = REFERENCE_TYPES[key.to_s.tr("-", "_").to_sym]
      return unless allowed
      kind = definitions[value.to_sym]
      raise ArgumentError, "unknown or incompatible SVG resource #{value} for #{key}" unless allowed.include?(kind)
    end

    RESOURCE_TYPES.each do |method, kind|
      define_method(method) do |name, **attrs, &block|
        name = name.to_sym
        raise ArgumentError, "duplicate resource #{name}" if resources.key?(name)
        resources[name] = Resource.new(kind, name, attrs).build(&block)
      end
    end
  end
end
