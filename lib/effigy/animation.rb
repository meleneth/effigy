# frozen_string_literal: true
module Effigy
  class Track
    PROPERTIES = %i[x y rotation scale_x scale_y opacity].freeze
    attr_reader :target, :property, :keys
    def initialize(target, property)
      @target, @property, @keys = target.to_sym, property.to_sym, []
      raise ArgumentError, "unknown property" unless PROPERTIES.include?(@property)
    end
    def key(time, value)
      t, v = Float(time), Float(value)
      raise ArgumentError, "invalid key" unless t.finite? && v.finite? && t >= 0
      raise ArgumentError, "keys must increase" if keys.any? && t <= keys.last.first
      raise ArgumentError, "invalid opacity" if property == :opacity && !v.between?(0, 1)
      keys << [t, v]
    end
    def sample(t)
      return keys.first.last if t <= keys.first.first
      return keys.last.last if t >= keys.last.first
      a, b = keys.each_cons(2).find { |l, r| t >= l.first && t <= r.first }
      a.last + (b.last - a.last) * (t - a.first) / (b.first - a.first)
    end
  end
  class Clip
    attr_reader :duration, :tracks
    def initialize(duration:, looping: false)
      @duration, @looping, @tracks = Float(duration), looping, []
      raise ArgumentError, "invalid duration" unless @duration.finite? && @duration.positive?
    end
    def track(target, property, &block)
      t = Track.new(target, property)
      t.instance_eval(&block)
      raise ArgumentError, "invalid track keys" if t.keys.empty? || t.keys.last.first > duration
      raise ArgumentError, "duplicate track" if tracks.any? { |a| a.target == t.target && a.property == t.property }
      tracks << t
    end
    def sample(time)
      t = Float(time)
      raise ArgumentError, "invalid time" unless t.finite?
      t = @looping ? t % duration : t.clamp(0, duration)
      tracks.each_with_object({}) { |track, pose| (pose[track.target] ||= {})[track.property] = track.sample(t) }
    end
    def frame_times(fps:)
      rate = Float(fps)
      raise ArgumentError, "invalid fps" unless rate.finite? && rate.positive?
      Array.new((duration * rate).ceil) { |i| i / rate }
    end
  end
end
