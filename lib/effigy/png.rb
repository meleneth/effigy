# frozen_string_literal: true
module Effigy
  module PNG
    SIGNATURE = "\x89PNG\r\n\x1a\n".b.freeze
    module_function

    # Header validation and dimensions, not full PNG decoding.
    def dimensions(bytes)
      unless bytes.is_a?(String) && bytes.bytesize >= 33 &&
             bytes.b.start_with?(SIGNATURE) &&
             bytes.byteslice(8, 4).unpack1("N") == 13 &&
             bytes.byteslice(12, 4) == "IHDR"
        raise Rasterizer::Error, "backend did not return a PNG header"
      end
      width, height = bytes.byteslice(16, 8).unpack("NN")
      raise Rasterizer::Error, "invalid PNG dimensions" unless width.positive? && height.positive?
      [width, height]
    end
  end
end
