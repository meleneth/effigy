require "effigy"

RSpec.describe "SVG resources" do
  let(:model) do
    Effigy.model(:shield) do
      canvas 64, 64
      pattern :tiles, width: 8, height: 8, patternUnits: "userSpaceOnUse" do
        rect x: 0, y: 0, width: 8, height: 8, fill: "#123456"
      end
      clip_path :outline do
        circle cx: 32, cy: 32, r: 24
      end
      mask :fade do
        rect x: 0, y: 0, width: 64, height: 64, fill: "white"
      end
      filter :glow do
        gaussian_blur std_deviation: 2, in: "SourceGraphic", result: "blur"
        merge "blur", "SourceGraphic"
      end
      part :face, clip_path: :outline, mask: :fade, filter: :glow do
        rect x: 0, y: 0, width: 64, height: 64, fill: :tiles
      end
    end
  end

  it "serializes named resource references and filter chains" do
    doc = Effigy::Document.parse(model.svg)
    expect(doc.fetch(:face).attributes["clip-path"]).to eq("url(#outline)")
    expect(doc.fetch(:face).attributes["mask"]).to eq("url(#fade)")
    expect(doc.fetch(:face).attributes["filter"]).to eq("url(#glow)")
    expect(doc.fetch(:face).elements["rect"].attributes["fill"]).to eq("url(#tiles)")
    expect(doc.fetch(:tiles).attributes["patternUnits"]).to eq("userSpaceOnUse")
    expect(doc.fetch(:glow).elements["feGaussianBlur"].attributes["stdDeviation"]).to eq("2")
    expect(doc.fetch(:glow).elements["feMerge"].elements.to_a.size).to eq(2)
  end

  it "does not detach resources on repeated serialization" do
    expect(model.svg).to eq(model.svg)
  end

  it "rejects mismatched resource types" do
    expect do
      Effigy.model(:bad) do
        canvas 10, 10
        mask(:alpha) { rect width: 10, height: 10, fill: "white" }
        rect width: 10, height: 10, fill: :alpha
      end
    end.to raise_error(ArgumentError, /incompatible/)
  end

  it "rejects collisions between resources and parts" do
    expect do
      Effigy.model(:bad) do
        canvas 10, 10
        mask(:bad) { rect width: 10, height: 10 }
      end
    end.to raise_error(ArgumentError, /duplicate ID/)
  end
end
