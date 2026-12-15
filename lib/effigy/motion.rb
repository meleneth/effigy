# frozen_string_literal: true
module Effigy
  # A projected coordinate of one distance-parameterized path. Implements
  # the same target/property/sample protocol as a keyframe Track.
  class PathAxis
    attr_reader :target, :property

    def initialize(target, property, path, at, duration, ease)
      @target, @property = target.to_sym, property
      @path, @at, @duration, @ease = path, at, duration, ease
      freeze
    end

    def sample(time)
      progress = ((time - @at) / @duration).clamp(0, 1)
      @path.point_at(Easing.sample(@ease, progress))[@property == :x ? 0 : 1]
    end
  end

  module Motion
    # Coordinates are animation deltas in the target's parent space,
    # matching ordinary x/y tracks. Before/after the interval hold endpoints.
    def path_move(target, path, duration:, at: 0, ease: :linear)
      path = PolylinePath.new(path) unless path.is_a?(PolylinePath)
      start, span = motion_interval(at, duration)
      Easing.validate!(ease)
      axes = %i[x y].map { |property| PathAxis.new(target, property, path, start, span, ease) }
      add_motion_tracks(axes)
    end

    def move(target, from:, to:, **timing)
      path_move(target, [from, to], **timing)
    end

    def fade(target, from:, to:, **timing)
      tween(target, :opacity, from: from, to: to, **timing)
    end

    def rotate(target, from:, to:, **timing)
      tween(target, :rotation, from: from, to: to, **timing)
    end

    def tween(target, property, from:, to:, duration:, at: 0, ease: :linear)
      start, span = motion_interval(at, duration)
      track(target, property) do
        key start, from, ease: ease
        key start + span, to
      end
    end

    private

    def motion_interval(at, span)
      start, length = Geometry.number(at), Geometry.number(span)
      unless start >= 0 && length.positive? && start + length <= duration && start + length > start
        raise ArgumentError, "motion outside clip interval"
      end
      [start, length]
    end

    def add_motion_tracks(new_tracks)
      if new_tracks.any? { |t| tracks.any? { |old| old.target == t.target && old.property == t.property } }
        raise ArgumentError, "duplicate track"
      end
      tracks.concat(new_tracks)
      new_tracks
    end
  end
end
