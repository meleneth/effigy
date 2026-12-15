# frozen_string_literal: true
require "strscan"

module Effigy
  # SVG 2D affine matrices [a,b,c,d,e,f], acting on column vectors.
  class Affine
    NUMBER = /[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?/
    attr_reader :values

    def initialize(*values)
      raise ArgumentError, "expected six affine coefficients" unless values.size == 6
      @values = values.map { |v| Geometry.number(v) }.freeze
      freeze
    end

    def self.identity
      new(1, 0, 0, 1, 0, 0)
    end

    def self.translation(x, y = 0)
      new(1, 0, 0, 1, x, y)
    end

    def self.rotation(angle)
      t = angle * Math::PI / 180
      c, s = Math.cos(t), Math.sin(t)
      new(c, s, -s, c, 0, 0)
    end

    def *(other)
      a, b, c, d, e, f = values
      g, h, i, j, k, l = other.values
      self.class.new(a*g+c*h, b*g+d*h, a*i+c*j, b*i+d*j,
                     a*k+c*l+e, b*k+d*l+f)
    end

    def apply(point)
      a, b, c, d, e, f = values
      x, y = point
      [a*x+c*y+e, b*x+d*y+f]
    end

    def self.parse(source)
      scanner = StringScanner.new(source.to_s)
      result = identity
      scanner.skip(/\s*/)
      until scanner.eos?
        name = scanner.scan(/[A-Za-z]+/)
        scanner.skip(/\s*/)
        raise ArgumentError, "invalid SVG transform" unless name && scanner.scan(/\(/)
        scanner.skip(/\s*/)
        args = []
        until scanner.scan(/\)/)
          token = scanner.scan(NUMBER)
          raise ArgumentError, "invalid transform operand" unless token
          args << Geometry.number(token)
          whitespace = scanner.skip(/\s+/)
          if scanner.scan(/,/)
            scanner.skip(/\s*/)
            raise ArgumentError, "missing transform operand" unless scanner.check(NUMBER)
          elsif !whitespace && !scanner.check(/\)/)
            raise ArgumentError, "missing transform separator"
          end
        end
        result *= from_command(name, args)
        whitespace = scanner.skip(/\s+/)
        if scanner.scan(/,/)
          scanner.skip(/\s*/)
          raise ArgumentError, "trailing transform separator" if scanner.eos?
        elsif !whitespace && !scanner.eos?
          raise ArgumentError, "missing transform separator"
        end
      end
      result
    end

    def self.from_command(name, args)
      x, y, z = args
      case [name, args.size]
      when ["matrix", 6] then new(*args)
      when ["translate", 1], ["translate", 2] then translation(x, y || 0)
      when ["scale", 1], ["scale", 2] then new(x, 0, 0, y || x, 0, 0)
      when ["rotate", 1] then rotation(x)
      when ["rotate", 3] then translation(y, z) * rotation(x) * translation(-y, -z)
      when ["skewX", 1] then new(1, 0, Math.tan(x * Math::PI / 180), 1, 0, 0)
      when ["skewY", 1] then new(1, Math.tan(x * Math::PI / 180), 0, 1, 0, 0)
      else raise ArgumentError, "invalid SVG transform #{name}"
      end
    end
    private_class_method :from_command
  end
end
