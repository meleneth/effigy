# frozen_string_literal: true
require "rexml/document"
require_relative "effigy/events"
require_relative "effigy/easing"
require_relative "effigy/polyline_path"
require_relative "effigy/motion"
require_relative "effigy/animation"
require_relative "effigy/frames"
require_relative "effigy/geometry"
require_relative "effigy/path_builder"
require_relative "effigy/path_morph"
require_relative "effigy/recipe"
require_relative "effigy/transform"
require_relative "effigy/affine"
require_relative "effigy/resources"
require_relative "effigy/model"
require_relative "effigy/svg"
require_relative "effigy/document"
require_relative "effigy/animated_svg"
require_relative "effigy/artwork"
require_relative "effigy/rasterizer"
require_relative "effigy/png"
require_relative "effigy/export"
module Effigy
  def self.artwork(source, &block)
    Artwork.new(source).tap { |art| art.instance_eval(&block) if block }
  end

  def self.model(name, &block)
    Model.new(name).tap { |m| m.instance_eval(&block); m.validate! }
  end
end
