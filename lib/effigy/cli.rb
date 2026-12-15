# frozen_string_literal: true
require "optparse"

module Effigy
  class CLI
    COMMANDS = %w[clips svg png sequence animated-svg].freeze

    def initialize(stdout: $stdout, stderr: $stderr)
      @stdout, @stderr = stdout, stderr
    end

    def run(arguments)
      args = arguments.dup
      command = args.shift
      if command.nil? || %w[-h --help help].include?(command)
        @stdout.puts("Usage: effigy <clips|svg|png|sequence|animated-svg> MODEL.rb [options]")
        return 0
      end
      raise ArgumentError, "unknown command #{command}" unless COMMANDS.include?(command)

      options = { time: 0.0, fps: 30.0, renderer: "resvg" }
      parser = OptionParser.new do |o|
        o.banner = "Usage: effigy #{command} MODEL.rb [options]"
        o.on("-a", "--animation NAME") { |v| options[:animation] = v }
        o.on("-t", "--time SECONDS", Float) { |v| options[:time] = v }
        o.on("--fps RATE", Float) { |v| options[:fps] = v }
        o.on("-o", "--output PATH") { |v| options[:output] = v }
        o.on("--renderer PATH") { |v| options[:renderer] = v }
        o.on("-h", "--help") { options[:help] = true }
      end
      parser.parse!(args)
      if options[:help]
        @stdout.puts(parser)
        return 0
      end
      raise ArgumentError, "expected exactly one model file" unless args.size == 1
      raise ArgumentError, "invalid time" unless options[:time].finite?
      if command == "sequence"
        raise ArgumentError, "sequence requires --animation and --output" unless options[:animation] && options[:output]
        raise ArgumentError, "invalid fps" unless options[:fps].finite? && options[:fps].positive?
      end
      if command == "animated-svg"
        raise ArgumentError, "animated-svg requires --animation" unless options[:animation]
        raise ArgumentError, "invalid fps" unless options[:fps].finite? && options[:fps].positive?
      end
      source = load_model(args.first)
      animation = options[:animation]
      source.clips.fetch(animation.to_sym) if animation
      case command
      when "clips"
        source.clips.each { |name, clip| @stdout.puts("#{name}\t#{clip.duration}") }
      when "svg"
        write(source.svg(animation: animation, time: options[:time]), options[:output])
      when "animated-svg"
        write(source.animated_svg(animation, fps: options[:fps]), options[:output])
      when "png", "sequence"
        exporter = Export.new(source, backend: Rasterizer::Resvg.new(executable: options[:renderer]))
        if command == "png"
          write(exporter.png(animation: animation, time: options[:time]), options[:output])
        else
          result = exporter.sequence(animation, fps: options[:fps], directory: options[:output])
          @stdout.puts("Exported #{result[:frames].size} frames to #{options[:output]}")
        end
      end
      0
    rescue OptionParser::ParseError, ArgumentError, KeyError, SystemCallError, Rasterizer::Error, REXML::ParseException, SyntaxError, LoadError => e
      @stderr.puts("effigy: #{e.message}")
      1
    end

    private

    # Trusted Ruby source. The last expression must return a model or artwork.
    # An anonymous module avoids leaking constants between invocations.
    def load_model(path)
      path = File.expand_path(path)
      source = Module.new.module_eval(File.read(path), path, 1)
      unless source.is_a?(Model) || source.is_a?(Artwork)
        raise ArgumentError, "model file must return Effigy::Model or Effigy::Artwork"
      end
      source
    end

    def write(bytes, path)
      if path && path != "-"
        File.open(path, File::WRONLY | File::CREAT | File::EXCL, 0o644) do |file|
          file.binmode
          file.write(bytes)
        end
      else
        @stdout.binmode if @stdout.respond_to?(:binmode)
        @stdout.write(bytes)
      end
    end
  end
end
