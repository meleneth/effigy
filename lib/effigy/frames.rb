# frozen_string_literal: true
module Effigy
  module Frames
    def animated_svg(animation, fps: 30)
      AnimatedSVG.render(self, animation, fps: fps)
    end

    def each_frame(animation, fps:)
      return enum_for(__method__, animation, fps: fps) unless block_given?
      clips.fetch(animation.to_sym).frame_times(fps: fps).each do |time|
        yield time, svg(animation: animation, time: time)
      end
    end

    def frames(animation, fps:)
      each_frame(animation, fps: fps).map { |_, svg| svg }
    end
  end
end
