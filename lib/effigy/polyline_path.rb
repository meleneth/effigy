# frozen_string_literal: true
module Effigy
  # Spatial geometry only. Progress is a fraction of distance, not time.
  class PolylinePath
    attr_reader :points, :length

    def initialize(points)
      @points = points.map do |point|
        raise ArgumentError, "expected coordinate pair" unless point.is_a?(Array) && point.size == 2
        point.map { |v| Geometry.number(v) }.freeze
      end.freeze
      raise ArgumentError, "path requires two points" if @points.size < 2
      @lengths = [0.0]
      @points.each_cons(2) do |a, b|
        @lengths << @lengths.last + Math.hypot(b[0] - a[0], b[1] - a[1])
      end
      @length = Geometry.number(@lengths.last)
      @lengths.freeze
      freeze
    end

    def point_at(progress)
      t = Geometry.number(progress).clamp(0, 1)
      return points.first.dup if t.zero? || length.zero?
      return points.last.dup if t == 1
      distance = t * length
      right = @lengths.bsearch_index { |value| value > distance }
      return points.last.dup unless right
      left = right - 1
      u = (distance - @lengths[left]) / (@lengths[right] - @lengths[left])
      points[left].zip(points[right]).map { |a, b| a * (1 - u) + b * u }
    end
  end
end
