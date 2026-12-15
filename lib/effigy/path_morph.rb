# frozen_string_literal: true
require "strscan"

module Effigy
  # Deliberately restricted path dialect for deformation. Ordinary SVG
  # paths outside this dialect remain valid as non-animated artwork.
  class PathMorph
    ARITY = {"M" => 2, "L" => 2, "H" => 1, "V" => 1,
             "C" => 6, "S" => 4, "Q" => 4, "T" => 2,
             "A" => 7, "Z" => 0}.freeze
    NUMBER = /[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?/
    attr_reader :commands

    def self.parse(value)
      return value if value.is_a?(self)
      scanner = StringScanner.new(String(value))
      commands = []
      until scanner.eos?
        scanner.skip(/\s+/)
        break if scanner.eos?
        tag = scanner.scan(/[MLHVCSQTAZ]/)
        raise ArgumentError, "morph paths require explicit absolute commands" unless tag
        values = Array.new(ARITY.fetch(tag)) do |index|
          scanner.skip(/\s+/)
          if index.positive? && scanner.scan(/,/)
            scanner.skip(/\s+/)
          end
          token = scanner.scan(NUMBER)
          raise ArgumentError, "missing path operand" unless token
          if tag == "A" && [3, 4].include?(index) && !%w[0 1].include?(token)
            raise ArgumentError, "invalid arc flag"
          end
          Geometry.number(token)
        end
        if tag == "A" && values.first(2).any?(&:negative?)
          raise ArgumentError, "negative arc radius"
        end
        commands << [tag.freeze, values.freeze].freeze
      end
      raise ArgumentError, "path must start with M" unless commands.first&.first == "M"
      new(commands.freeze)
    end

    def initialize(commands)
      @commands = commands
      freeze
    end
    private_class_method :new

    def compatible?(other)
      commands.length == other.commands.length &&
        commands.zip(other.commands).all? do |(tag, a), (right, b)|
          tag == right && a.length == b.length &&
            (tag != "A" || a[3, 2] == b[3, 2])
        end
    end

    def interpolate(other, fraction)
      raise ArgumentError, "incompatible morph topology" unless compatible?(other)
      u = Geometry.number(fraction)
      raise ArgumentError, "fraction outside [0,1]" unless u.between?(0, 1)
      values = commands.zip(other.commands).map do |(tag, a), (_, b)|
        operands = a.zip(b).each_with_index.map do |(x, y), index|
          tag == "A" && [3, 4].include?(index) ? x : x * (1 - u) + y * u
        end
        [tag, operands]
      end
      serialize(values)
    end

    def to_svg
      serialize(commands)
    end

    private

    def serialize(list)
      list.map { |tag, values| ([tag] + values.map { |v| Geometry.coordinate(v) }).join(" ") }.join(" ")
    end
  end
end
