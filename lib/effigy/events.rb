# frozen_string_literal: true
module Effigy
  # Markers describe a single clip cycle; runtime dispatch is the consumer's job.
  module Events
    def events(animation)
      clip = clips.fetch(animation.to_sym)
      clip.events.map do |marker|
        entry = {name: marker.name, time: marker.time}
        if marker.anchor
          unless respond_to?(:anchors)
            raise ArgumentError, "anchor events require attachment support"
          end
          point = anchors(animation: animation, time: marker.time).fetch(marker.anchor) do
            raise ArgumentError, "unknown event anchor #{marker.anchor}"
          end
          entry[:anchor] = marker.anchor
          entry[:position] = point
        end
        entry
      end
    end
  end

  class Marker
    attr_reader :name, :time, :anchor

    def initialize(name, time, anchor)
      @name = name.to_sym
      @time = Float(time)
      @anchor = anchor&.to_sym
      raise ArgumentError, "empty event name" if @name.to_s.empty?
      raise ArgumentError, "invalid event time" unless @time.finite? && @time >= 0
      freeze
    end
  end
end
