# frozen_string_literal: true
module Effigy
  # Structural SVG document. REXML retains unknown elements, namespaces,
  # comments and mixed content; serialization is not byte-preserving.
  class Document
    SVG_NS = "http://www.w3.org/2000/svg"
    attr_reader :xml

    def self.parse(source)
      new(REXML::Document.new(source, ignore_whitespace_nodes: false))
    end

    def initialize(xml)
      @xml = xml
      raise ArgumentError, "DOCTYPE not supported" if xml.doctype
      raise ArgumentError, "expected SVG root" unless root && root.name == "svg" && root.namespace == SVG_NS
      validate!
    end

    def root
      xml.root
    end

    def elements
      walk = ->(element) { [element] + element.elements.to_a.flat_map { |child| walk.call(child) } }
      walk.call(root)
    end

    def validate!
      ids = elements.filter_map { |element| element.attributes["id"] }
      raise ArgumentError, "duplicate SVG ID" unless ids.uniq == ids
      self
    end

    def find(id)
      elements.find { |element| element.attributes["id"] == id.to_s }
    end

    def fetch(id)
      find(id) || raise(KeyError, "unknown SVG ID #{id}")
    end

    def set(id, **attributes)
      raise ArgumentError, "ID changes require explicit reference migration" if attributes.keys.any? { |key| key.to_s == "id" }
      element = fetch(id)
      attributes.each do |key, value|
        name = key.to_s.tr("_", "-")
        value.nil? ? element.delete_attribute(name) : element.add_attribute(name, value.to_s)
      end
      self
    end

    def copy
      self.class.parse(to_svg)
    end

    def to_svg
      validate!
      output = String.new
      REXML::Formatters::Default.new.write(xml, output)
      output
    end
  end
end
