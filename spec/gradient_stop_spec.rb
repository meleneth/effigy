require "effigy"

RSpec.describe "gradient stop animation" do
  def animate(target)
    target.animation(:charge, duration: 1) do
      track :highlight, :stop_color do
        key 0, "#000"
        key 1, "#ffffff"
      end
      track :highlight, :stop_opacity do
        key 0, 0
        key 1, 1
      end
      track :highlight, :offset do
        key 0, 0.25
        key 1, 0.75
      end
    end
  end

  def check_sample(target)
    node = Effigy::Document.parse(target.svg(animation: :charge, time: 0.5)).fetch(:highlight)
    expect(node.attributes["stop-color"]).to eq("#808080")
    expect(node.attributes["stop-opacity"]).to eq("0.5")
    expect(node.attributes["offset"]).to eq("0.5")
  end

  it "samples named procedural stops without mutating the base" do
    model = Effigy.model(:orb) do
      canvas 32, 32
      linear_gradient :shine, from: [0, 0], to: [1, 0] do
        stop 0, "#000"
        stop 0.25, "#123", id: :highlight
        stop 1, "#fff"
      end
      circle cx: 16, cy: 16, r: 16, fill: :shine
    end
    animate(model)
    check_sample(model)
    expect(Effigy::Document.parse(model.svg).fetch(:highlight).attributes["stop-color"]).to eq("#123")
  end

  it "samples imported stop attributes" do
    art = Effigy.artwork('<svg xmlns="http://www.w3.org/2000/svg"><defs><linearGradient id="shine"><stop id="highlight" offset="0.25" stop-color="#000"/></linearGradient></defs></svg>')
    animate(art)
    check_sample(art)
  end

  it "rejects unsupported color keys and out of range offsets" do
    expect { Effigy::Track.new(:a, :stop_color).key(0, "red") }.to raise_error(ArgumentError)
    expect { Effigy::Track.new(:a, :offset).key(0, 1.1) }.to raise_error(ArgumentError)
  end

  it "rejects stop IDs colliding with parts" do
    expect do
      Effigy.model(:orb) do
        canvas 32, 32
        linear_gradient :shine, from: [0, 0], to: [1, 0] do
          stop 0, "#000", id: :orb
        end
      end
    end.to raise_error(ArgumentError, /duplicate ID/)
  end
end
