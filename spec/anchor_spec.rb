require "effigy"

RSpec.describe "attachment points" do
  let(:model) do
    Effigy.model(:knight) do
      canvas 128, 128
      part :arm do
        position 20, 30
        pivot 0, 5
        part :weapon do
          position 0, 10
          anchor :tip, 10, 0
        end
      end
      animation :attack, duration: 1 do
        track :arm, :rotation do
          key 0, 0
          key 1, 90
        end
        track :arm, :scale_x do
          key 0, 2
        end
      end
    end
  end

  it "composes nested local transforms in SVG order" do
    x, y = model.anchors(animation: :attack, time: 1).fetch(:tip)
    expect(x).to be_within(1e-9).of(15)
    expect(y).to be_within(1e-9).of(55)
    expect(model.anchors.fetch(:tip)).to eq([30.0, 40.0])
  end

  it "uses one sampled pose for SVG and anchor metadata" do
    svg, anchors = model.snapshot(animation: :attack, time: 1)
    expect(svg).to eq(model.svg(animation: :attack, time: 1))
    expect(anchors).to eq(model.anchors(animation: :attack, time: 1))
    expect(svg).to include("rotate(90.0) scale(2.0 1)")
  end

  it "rejects duplicate anchor names across parts" do
    expect do
      Effigy.model(:bad) do
        canvas 10, 10
        part(:a) { anchor :tip, 0, 0 }
        part(:b) { anchor :tip, 1, 1 }
      end
    end.to raise_error(ArgumentError, /duplicate anchor/)
  end
end
