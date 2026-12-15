# frozen_string_literal: true
module Effigy
  module Easing
    CURVES = {
      linear: ->(t) { t },
      step: ->(t) { t == 1 ? 1.0 : 0.0 },
      ease_in: ->(t) { t * t },
      ease_out: ->(t) { 1 - (1 - t)**2 },
      ease_in_out: ->(t) { t * t * (3 - 2 * t) },
      ease_in_cubic: ->(t) { t**3 },
      ease_out_cubic: ->(t) { 1 - (1 - t)**3 },
      ease_in_out_cubic: ->(t) { t < 0.5 ? 4 * t**3 : 1 - (-2 * t + 2)**3 / 2 }
    }.freeze
    module_function

    def validate!(curve)
      raise ArgumentError, "unknown easing" unless CURVES.key?(curve)
      curve
    end

    def sample(curve, progress)
      fn = CURVES.fetch(validate!(curve))
      t = Geometry.number(progress)
      raise ArgumentError, "progress outside [0,1]" unless t.between?(0, 1)
      fn.call(t)
    end
  end
end
