# frozen_string_literal: true
require "rexml/document"
require_relative "effigy/animation"
require_relative "effigy/model"
require_relative "effigy/svg"
module Effigy
  def self.model(name, &block)
    Model.new(name).tap { |m| m.instance_eval(&block); m.validate! }
  end
end
