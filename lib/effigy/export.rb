# frozen_string_literal: true
require "json"
require "fileutils"
require "tmpdir"
require "digest"

module Effigy
  # Exports a complete clip as an independent directory, never an atlas.
  class Export
    def initialize(source, backend: Rasterizer::Resvg.new)
      @source = source
      @backend = backend
    end

    def png(animation: nil, time: 0)
      bytes = @backend.render(@source.svg(animation: animation, time: time))
      PNG.dimensions(bytes)
      bytes
    end

    def sequence(animation, fps:, directory:)
      destination = File.expand_path(directory)
      parent = File.dirname(destination)
      raise ArgumentError, "destination already exists" if File.exist?(destination) || File.symlink?(destination)
      rate = Float(fps)
      clip = @source.clips.fetch(animation.to_sym)
      times = clip.frame_times(fps: rate)
      events = @source.events(animation)
      FileUtils.mkdir_p(parent)
      Dir.mktmpdir(".effigy-stage-", parent) do |stage|
        payload = File.join(stage, "frames")
        Dir.mkdir(payload)
        entries = []
        dimensions = nil
        times.each_with_index do |time, index|
          if @source.respond_to?(:snapshot)
            svg, anchors = @source.snapshot(animation: animation, time: time)
            bytes = @backend.render(svg)
          else
            anchors = {}
            bytes = png(animation: animation, time: time)
          end
          size = PNG.dimensions(bytes)
          dimensions ||= size
          raise Rasterizer::Error, "inconsistent frame dimensions" unless dimensions == size
          filename = format("frame-%06d.png", index)
          File.binwrite(File.join(payload, filename), bytes)
          entries << {
            index: index, time: time,
            duration: [1.0 / rate, clip.duration - time].min,
            file: filename, sha256: Digest::SHA256.hexdigest(bytes),
            anchors: anchors
          }
        end
        manifest = {
          format_version: 3, anchor_space: "svg_user_units", animation: animation.to_s, fps: rate,
          duration: clip.duration, width: dimensions.fetch(0),
          height: dimensions.fetch(1), looping: clip.looping, events: events, frames: entries
        }
        File.write(File.join(payload, "manifest.json"), JSON.pretty_generate(manifest) + "\n")
        raise ArgumentError, "destination already exists" if File.exist?(destination) || File.symlink?(destination)
        File.rename(payload, destination)
        manifest
      end
    end
  end
end
