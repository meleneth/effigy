# frozen_string_literal: true
module Effigy
  module Geometry
    module_function

    def number(value)
      n = Float(value)
      raise ArgumentError, "nonfinite coordinate" unless n.finite?
      n
    end

    def positive(value)
      n = number(value)
      raise ArgumentError, "expected positive dimension" unless n.positive?
      n
    end

    def count(value)
      n = Integer(value)
      raise ArgumentError, "invalid vertex count" unless n == value && n.between?(3, 4096)
      n
    end

    def polar(radius, angle, center)
      raise ArgumentError, "expected coordinate pair" unless center.size == 2
      x, y = center.map { |v| number(v) }
      [x + radius * Math.cos(angle), y + radius * Math.sin(angle)]
    end

    def regular_polygon(sides:, radius:, center: [0, 0], rotation: -90)
      n, r = count(sides), positive(radius)
      a = number(rotation) * Math::PI / 180
      Array.new(n) { |i| polar(r, a + 2 * Math::PI * i / n, center) }
    end

    def star(points:, outer:, inner:, center: [0, 0], rotation: -90)
      n, r, s = count(points), positive(outer), positive(inner)
      raise ArgumentError, "inner radius must be smaller" unless s < r
      a = number(rotation) * Math::PI / 180
      Array.new(n * 2) { |i| polar(i.even? ? r : s, a + Math::PI * i / n, center) }
    end

    def coordinate(value)
      n = number(value).round(9)
      n == n.to_i ? n.to_i.to_s : n.to_s
    end

    def points_attribute(points)
      points.map { |x, y| "#{coordinate(x)},#{coordinate(y)}" }.join(" ")
    end
  end
end
