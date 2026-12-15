require "effigy"
RSpec.describe Effigy do
  let(:model) do
    Effigy.model(:knight) do
      canvas 128, 128
      linear_gradient :steel, from: [0, 0], to: [1, 0] do
        stop 0, "#000"
        stop 1, "#fff"
      end
      part :torso do
        rect x: 20, y: 20, width: 30, height: 40, fill: :steel
        part :arm do
          position 50, 20
          pivot 0, 5
          path "M0 0 L0 20", stroke: "black"
        end
      end
      animation :attack, duration: 1 do
        track :arm, :rotation do
          key 0, 0
          key 1, 90
        end
      end
    end
  end
  it "samples independently of previous calls" do
    first = model.svg(animation: :attack, time: 0.5)
    model.svg(animation: :attack, time: 0.9)
    expect(model.svg(animation: :attack, time: 0.5)).to eq(first)
    expect(first).to include("rotate(45.0)")
  end
  it "emits nested groups and gradient references" do
    doc = REXML::Document.new(model.svg)
    torso = doc.root.elements["g/g"]
    expect(torso.attributes["id"]).to eq("torso")
    expect(torso.elements["g"].attributes["id"]).to eq("arm")
    expect(torso.elements["rect"].attributes["fill"]).to eq("url(#steel)")
  end
  it "samples half-open frame intervals" do
    expect(model.frames(:attack, fps: 4).length).to eq(4)
    expect(model.frames(:attack, fps: 4).last).to include("rotate(67.5)")
  end
  it "rejects unknown animation targets" do
    expect do
      Effigy.model(:bad) do
        canvas 10, 10
        animation :idle, duration: 1 do
          track :missing, :x do
            key 0, 0
          end
        end
      end
    end.to raise_error(ArgumentError, /unknown part/)
  end
end
