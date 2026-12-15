# frozen_string_literal: true
module Effigy
  # SVG transform order: T(position + delta) T(pivot) R S T(-pivot).
  class Transform
    def initialize(position, pivot, state)
      @x, @y = position
      @px, @py = pivot
      @x += state.fetch(:x, 0)
      @y += state.fetch(:y, 0)
      @angle = state.fetch(:rotation, 0)
      @sx, @sy = state.fetch(:scale_x, 1), state.fetch(:scale_y, 1)
    end

    def svg
      "translate(#{@x} #{@y}) translate(#{@px} #{@py}) rotate(#{@angle}) scale(#{@sx} #{@sy}) translate(#{-@px} #{-@py})"
    end

    def apply(point)
      x, y = point
      x = (x - @px) * @sx
      y = (y - @py) * @sy
      radians = @angle * Math::PI / 180
      c, s = Math.cos(radians), Math.sin(radians)
      [@x + @px + c * x - s * y, @y + @py + s * x + c * y]
    end
  end
end
