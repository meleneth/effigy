require "effigy"

RSpec.describe Effigy::PathMorph do
  it "interpolates compatible curves and retains closure" do
    a = described_class.parse("M0,0 C10 0 20 10 30 20 Z")
    b = described_class.parse("M 0 10 C 20 10 30 20 40 30 Z")
    expect(a.interpolate(b, 0.5)).to eq("M 0 5 C 15 5 25 15 35 25 Z")
  end

  it "rejects relative, implicit, malformed and incompatible commands" do
    ["m0 0", "M0 0 1 1", "M0 0 L1", "M0 0 X1 2", "M0 0 A1 2 0 2 0 3 4"].each do |path|
      expect { described_class.parse(path) }.to raise_error(ArgumentError)
    end
    a = described_class.parse("M0 0 L1 1")
    b = described_class.parse("M0 0 Q1 1 2 2")
    expect { a.interpolate(b, 0.5) }.to raise_error(ArgumentError, /topology/)
  end

  it "retains arc flags and rejects flag changes" do
    a = described_class.parse("M0 0 A10 20 0 0 1 30 40")
    b = described_class.parse("M0 0 A20 30 0 0 1 40 50")
    expect(a.interpolate(b, 0.5)).to eq("M 0 0 A 15 25 0 0 1 35 45")
    expect(a.compatible?(described_class.parse("M0 0 A10 20 0 1 1 30 40"))).to be(false)
  end
end

RSpec.describe "path deformation" do
  def animate(source)
    source.animation(:bend, duration: 1) do
      track :body, :d do
        key 0, "M0 0 Q10 20 20 0 Z", ease: :ease_in
        key 1, "M0 0 Q30 40 20 0 Z"
      end
    end
  end

  it "samples procedural and imported paths identically" do
    model = Effigy.model(:slime) do
      canvas 64, 64
      path "M0 0 Q10 20 20 0 Z", id: :body
    end
    art = Effigy.artwork('<svg xmlns="http://www.w3.org/2000/svg"><path id="body" d="M0 0 Q10 20 20 0 Z"/></svg>')
    [model, art].each do |source|
      animate(source)
      node = Effigy::Document.parse(source.svg(animation: :bend, time: 0.5)).fetch(:body)
      expect(node.attributes["d"]).to eq("M 0 0 Q 15 25 20 0 Z")
      expect(Effigy::Document.parse(source.svg).fetch(:body).attributes["d"]).to eq("M0 0 Q10 20 20 0 Z")
    end
  end

  it "rejects incompatible keyframes immediately" do
    track = Effigy::Track.new(:body, :d)
    track.key(0, "M0 0 L1 1")
    expect { track.key(1, "M0 0 Q1 1 2 2") }.to raise_error(ArgumentError, /topology/)
  end

  it "rejects shape IDs colliding with parts" do
    expect do
      Effigy.model(:body) do
        canvas 32, 32
        path "M0 0 L1 1", id: :body
      end
    end.to raise_error(ArgumentError, /duplicate ID/)
  end
end
