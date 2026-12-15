require "effigy"

RSpec.describe Effigy::Track do
  it "uses outgoing key easing and preserves exact key values" do
    track = described_class.new(:arm, :rotation)
    track.key(0, 0, ease: :ease_in)
    track.key(1, 100, ease: :step)
    track.key(2, 20)
    expect(track.sample(0.5)).to eq(25)
    expect(track.sample(1)).to eq(100)
    expect(track.sample(1.9)).to eq(100)
    expect(track.sample(2)).to eq(20)
  end

  it "rejects unknown easing" do
    expect { described_class.new(:a, :x).key(0, 0, ease: :unknown) }.to raise_error(ArgumentError)
  end
end

RSpec.describe "gradient animation" do
  it "samples native gradient coordinates without changing base artwork" do
    model = Effigy.model(:orb) do
      canvas 32, 32
      radial_gradient :light, center: [0.5, 0.5], radius: 0.5 do
        stop 0, "#fff"
        stop 1, "#000"
      end
      circle cx: 16, cy: 16, r: 16, fill: :light
      animation :pulse, duration: 1 do
        track :light, :r do
          key 0, 0.25
          key 1, 0.75
        end
      end
    end
    node = ->(svg) { Effigy::Document.parse(svg).fetch(:light) }
    expect(node.call(model.svg(animation: :pulse, time: 0)).attributes["r"]).to eq("0.25")
    expect(node.call(model.svg(animation: :pulse, time: 1)).attributes["r"]).to eq("0.75")
    expect(node.call(model.svg).attributes["r"]).to eq("0.5")
    expect(model.each_frame(:pulse, fps: 2).map { |t, _| t }).to eq([0.0, 0.5])
  end

  it "animates imported gradients without inserting transforms" do
    source = '<svg xmlns="http://www.w3.org/2000/svg"><defs><linearGradient id="shine" x1="0"><stop offset="0" stop-color="white"/></linearGradient></defs></svg>'
    art = Effigy.artwork(source) do
      animation :shine, duration: 1 do
        track :shine, :x1 do
          key 0, 0
          key 1, 1
        end
      end
    end
    node = Effigy::Document.parse(art.svg(animation: :shine, time: 0.25)).fetch(:shine)
    expect(node.attributes["x1"]).to eq("0.25")
    expect(node.attributes["transform"]).to be_nil
  end

  it "rejects gradient properties on parts" do
    expect do
      Effigy.model(:bad) do
        canvas 32, 32
        animation :bad, duration: 1 do
          track :bad, :r do
            key 0, 1
          end
        end
      end
    end.to raise_error(ArgumentError, /invalid property/)
  end
end
