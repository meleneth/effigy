# frozen_string_literal: true
require "open3"
require "tmpdir"

module Effigy
  module Rasterizer
    class Error < StandardError; end

    # A backend receives SVG bytes and returns PNG bytes. No shell is involved.
    class Resvg
      def initialize(executable: "resvg")
        @executable = executable
      end

      def render(svg)
        Dir.mktmpdir("effigy-render-") do |dir|
          input = File.join(dir, "input.svg")
          output = File.join(dir, "output.png")
          File.binwrite(input, svg)
          _stdout, stderr, status = Open3.capture3(@executable, input, output)
          raise Error, "resvg failed (#{status.exitstatus}): #{stderr.strip}" unless status.success?
          raise Error, "resvg produced no PNG" unless File.file?(output)
          File.binread(output)
        end
      rescue Errno::ENOENT => e
        raise Error, "renderer unavailable: #{e.message}"
      end
    end
  end
end
