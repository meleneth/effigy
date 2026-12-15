# frozen_string_literal: true
module Effigy
  class Track
    PROPERTIES = %i[x y rotation scale_x scale_y opacity x1 y1 x2 y2 cx cy r fx fy stop_color stop_opacity offset d].freeze
    EASINGS = %i[linear step ease_in ease_out ease_in_out].freeze
    attr_reader :target, :property, :keys
    def initialize(target, property)
      @target, @property, @keys = target.to_sym, property.to_sym, []
      raise ArgumentError, "unknown property" unless PROPERTIES.include?(@property)
    end
    def key(time, value, ease: :linear)
      t = Float(time)
      v = case property
          when :stop_color then normalize_color(value)
          when :d then PathMorph.parse(value)
          else Float(value)
          end
      raise ArgumentError, "invalid key" unless t.finite? && (v.is_a?(String) || v.is_a?(PathMorph) || v.finite?) && t >= 0
      raise ArgumentError, "keys must increase" if keys.any? && t <= keys.last.first
      raise ArgumentError, "negative radius" if property == :r && v.negative?
      raise ArgumentError, "invalid opacity" if %i[opacity stop_opacity offset].include?(property) && !v.between?(0, 1)
      raise ArgumentError, "unknown easing" unless EASINGS.include?(ease)
      if property == :d && keys.any? && !keys.last[1].compatible?(v)
        raise ArgumentError, "incompatible morph topology"
      end
      keys << [t, v, ease]
    end
    def sample(t)
      return output(keys.first[1]) if t <= keys.first.first
      return output(keys.last[1]) if t >= keys.last.first
      a, b = keys.each_cons(2).find { |l, r| t >= l.first && t <= r.first }
      u = (t - a.first) / (b.first - a.first)
      u = case a[2]
          when :step then t == b.first ? 1.0 : 0.0
          when :ease_in then u * u
          when :ease_out then 1 - (1 - u)**2
          when :ease_in_out then u * u * (3 - 2 * u)
          else u
          end
      return a[1].interpolate(b[1], u) if property == :d
      return interpolate_color(a[1], b[1], u) if property == :stop_color
      a[1] * (1 - u) + b[1] * u
    end

    private

    def output(value)
      property == :d ? value.to_svg : value
    end

    def normalize_color(value)
      hex = String(value)
      raise ArgumentError, "expected #RGB or #RRGGBB color" unless /\A#(?:[0-9a-fA-F]{3}|[0-9a-fA-F]{6})\z/.match?(hex)
      hex = "#" + hex[1..].chars.map { |c| c * 2 }.join if hex.length == 4
      hex.downcase
    end

    def interpolate_color(a, b, u)
      left, right = [a, b].map { |color| color[1..].scan(/../).map { |c| c.to_i(16) } }
      "#" + left.zip(right).map { |x, y| format("%02x", (x * (1 - u) + y * u).round) }.join
    end
  end
  class Clip
    attr_reader :duration, :tracks, :looping
    def initialize(duration:, looping: false)
      @duration, @looping, @tracks = Float(duration), looping, []
      @events = []
      raise ArgumentError, "invalid duration" unless @duration.finite? && @duration.positive?
    end
    def event(name, at:, anchor: nil)
      marker = Marker.new(name, at, anchor)
      if marker.time > duration || (looping && marker.time == duration)
        raise ArgumentError, "event outside clip interval"
      end
      @events << marker
      marker
    end

    def events
      @events.each_with_index.sort_by { |marker, index| [marker.time, index] }.map(&:first)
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
