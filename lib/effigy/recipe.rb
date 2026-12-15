# frozen_string_literal: true
module Effigy
  class Recipe
    def initialize(&block)
      raise ArgumentError, "recipe requires a block" unless block
      @block = block
    end

    def apply(part, **parameters)
      part.instance_exec(**parameters, &@block)
      part
    end
  end

  module Procedural
    def regular_polygon(sides:, radius:, center: [0, 0], rotation: -90, **attributes)
      polygon(**attributes.merge(points: Geometry.points_attribute(
        Geometry.regular_polygon(sides: sides, radius: radius, center: center, rotation: rotation)
      )))
    end

    def star(points:, outer:, inner:, center: [0, 0], rotation: -90, **attributes)
      polygon(**attributes.merge(points: Geometry.points_attribute(
        Geometry.star(points: points, outer: outer, inner: inner, center: center, rotation: rotation)
      )))
    end

    def draw_path(**attributes, &block)
      builder = PathBuilder.new
      builder.instance_eval(&block)
      path(builder.to_svg, **attributes)
    end

    def use_recipe(recipe, **parameters)
      recipe.apply(self, **parameters)
    end
  end
end
