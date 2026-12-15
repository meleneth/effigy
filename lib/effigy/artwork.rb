# frozen_string_literal: true
module Effigy
  # Animates imported artwork without reducing its SVG vocabulary to Part.
  # Each sample starts from the original document, never a previous pose.
  class Artwork
    attr_reader :clips

    def initialize(source)
      @source = Document.parse(source).to_svg.freeze
      @clips = {}
      @pivots = {}
    end

    def pivot(id, x, y)
      Document.parse(@source).fetch(id)
      pair = [Float(x), Float(y)]
      raise ArgumentError, "invalid pivot" unless pair.all?(&:finite?)
      @pivots[id.to_sym] = pair.freeze
    end

    def animation(name, **options, &block)
      name = name.to_sym
      raise ArgumentError, "duplicate clip" if clips.key?(name)
      clip = Clip.new(**options)
      clip.instance_eval(&block)
      document = Document.parse(@source)
      clip.tracks.each do |track|
        element = document.fetch(track.target)
        raise ArgumentError, "animation target must be an SVG group" unless element.name == "g" && element.namespace == Document::SVG_NS
      end
      clips[name] = clip
    end

    def svg(animation: nil, time: 0)
      document = Document.parse(@source)
      return document.to_svg unless animation
      clips.fetch(animation.to_sym).sample(time).each do |id, state|
        element = document.fetch(id)
        transform = state.keys.any? { |key| key != :opacity }
        if transform
          px, py = @pivots.fetch(id, [0, 0])
          delta = "translate(#{state.fetch(:x, 0)} #{state.fetch(:y, 0)}) translate(#{px} #{py}) rotate(#{state.fetch(:rotation, 0)}) scale(#{state.fetch(:scale_x, 1)} #{state.fetch(:scale_y, 1)}) translate(#{-px} #{-py})"
          # Base transform establishes the local coordinate system. Delta
          # operates inside that system, including the local pivot.
          element.add_attribute("transform", [element.attributes["transform"], delta].compact.join(" "))
        end
        element.add_attribute("opacity", state[:opacity].to_s) if state.key?(:opacity)
      end
      document.to_svg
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
