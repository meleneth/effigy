# frozen_string_literal: true
module Effigy
  # Construction only; raw path strings remain supported.
  class PathBuilder
    def initialize
      @commands = []
    end

    def move_to(x, y)
      append("M", x, y)
    end

    def line_to(x, y)
      segment("L", x, y)
    end

    def quadratic_to(cx, cy, x, y)
      segment("Q", cx, cy, x, y)
    end

    def cubic_to(cx1, cy1, cx2, cy2, x, y)
      segment("C", cx1, cy1, cx2, cy2, x, y)
    end

    def arc_to(rx, ry, rotation, x, y, large_arc: false, sweep: true)
      segment("A", Geometry.positive(rx), Geometry.positive(ry), rotation,
              large_arc ? 1 : 0, sweep ? 1 : 0, x, y)
    end

    def close
      segment("Z")
    end

    def to_svg
      raise ArgumentError, "empty path" if @commands.empty?
      @commands.join(" ")
    end

    private

    def segment(command, *values)
      raise ArgumentError, "path must start with move_to" if @commands.empty?
      append(command, *values)
    end

    def append(command, *values)
      @commands << ([command] + values.map { |v| Geometry.coordinate(v) }).join(" ")
      self
    end
  end
end
