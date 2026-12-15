require "effigy"
require "tmpdir"
require "zlib"

RSpec.describe Effigy::Export do
  # A complete transparent RGBA PNG, with no external renderer required.
  def png_chunk(type, payload)
    [payload.bytesize].pack("N") + type + payload + [Zlib.crc32(type + payload)].pack("N")
  end

  def png(width = 2, height = 2)
    header = [width, height, 8, 6, 0, 0, 0].pack("NNCCCCC")
    pixels = ("\x00".b * (1 + width * 4)) * height
    Effigy::PNG::SIGNATURE + png_chunk("IHDR", header) +
      png_chunk("IDAT", Zlib.deflate(pixels)) + png_chunk("IEND", "".b)
  end

  let(:model) do
    Effigy.model(:orb) do
      canvas 2, 2
      circle cx: 1, cy: 1, r: 1, fill: "red"
      animation :idle, duration: 0.75 do
        track :orb, :x do
          key 0, 0
          key 0.75, 1
        end
      end
    end
  end

  it "exports ordered PNGs with reproducible timing and digests" do
    bytes = png
    backend = double("renderer")
    expect(backend).to receive(:render).exactly(2).times.and_return(bytes)
    Dir.mktmpdir do |dir|
      destination = File.join(dir, "clip")
      manifest = described_class.new(model, backend: backend).sequence(:idle, fps: 2, directory: destination)
      expect(manifest[:frames].map { |frame| frame[:time] }).to eq([0.0, 0.5])
      expect(manifest[:frames].map { |frame| frame[:duration] }).to eq([0.5, 0.25])
      expect(manifest.values_at(:width, :height)).to eq([2, 2])
      expect(File.binread(File.join(destination, "frame-000000.png"))).to eq(bytes)
      expect(JSON.parse(File.read(File.join(destination, "manifest.json")))["frames"].size).to eq(2)
      expect(manifest[:frames].first[:sha256]).to eq(Digest::SHA256.hexdigest(bytes))
    end
  end

  it "does not publish a partial sequence on backend failure" do
    backend = double("renderer")
    allow(backend).to receive(:render).and_return(png, "bad")
    Dir.mktmpdir do |dir|
      destination = File.join(dir, "clip")
      expect { described_class.new(model, backend: backend).sequence(:idle, fps: 2, directory: destination) }.to raise_error(Effigy::Rasterizer::Error)
      expect(File.exist?(destination)).to be(false)
      expect(Dir.children(dir)).to be_empty
    end
  end

  it "rejects inconsistent dimensions" do
    backend = double("renderer", render: png)
    allow(backend).to receive(:render).and_return(png, png(3, 2))
    Dir.mktmpdir do |dir|
      expect { described_class.new(model, backend: backend).sequence(:idle, fps: 2, directory: File.join(dir, "clip")) }.to raise_error(Effigy::Rasterizer::Error, /dimensions/)
    end
  end

  it "does not overwrite an existing destination" do
    backend = double("renderer")
    Dir.mktmpdir do |dir|
      expect(backend).not_to receive(:render)
      expect { described_class.new(model, backend: backend).sequence(:idle, fps: 2, directory: dir) }.to raise_error(ArgumentError, /exists/)
    end
  end
end

RSpec.describe Effigy::Rasterizer::Resvg do
  it "reports a missing executable" do
    expect { described_class.new(executable: "/nonexistent/effigy/resvg").render("<svg/>") }.to raise_error(Effigy::Rasterizer::Error, /unavailable/)
  end
end
