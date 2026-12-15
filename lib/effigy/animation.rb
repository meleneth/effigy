# frozen_string_literal: true
module Effigy
  class Track
    PROPERTIES = %i[x y rotation scale_x scale_y opacity x1 y1 x2 y2 cx cy r fx fy].freeze
    EASINGS = %i[linear step ease_in ease_out ease_in_out].freeze
    attr_reader :target, :property, :keys
    def initialize(target, property)
      @target, @property, @keys = target.to_sym, property.to_sym, []
      raise ArgumentError, "unknown property" unless PROPERTIES.include?(@property)
    end
    def key(time, value, ease: :linear)
      t, v = Float(time), Float(value)
      raise ArgumentError, "invalid key" unless t.finite? && v.finite? && t >= 0
      raise ArgumentError, "keys must increase" if keys.any? && t <= keys.last.first
      raise ArgumentError, "negative radius" if property == :r && v.negative?
      raise ArgumentError, "invalid opacity" if property == :opacity && !v.between?(0, 1)
      raise ArgumentError, "unknown easing" unless EASINGS.include?(ease)
      keys << [t, v, ease]
    end
    def sample(t)
      return keys.first[1] if t <= keys.first.first
      return keys.last[1] if t >= keys.last.first
      a, b = keys.each_cons(2).find { |l, r| t >= l.first && t <= r.first }
      u = (t - a.first) / (b.first - a.first)
      u = case a[2]
          when :step then t == b.first ? 1.0 : 0.0
          when :ease_in then u * u
          when :ease_out then 1 - (1 - u)**2
          when :ease_in_out then u * u * (3 - 2 * u)
          else u
          end
      a[1] * (1 - u) + b[1] * u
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
