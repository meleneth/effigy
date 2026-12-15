require "effigy"

RSpec.describe Effigy::Affine do
  it "composes SVG transform lists right to left" do
    matrix = described_class.parse("translate(10, 20) scale(2 3)")
    expect(matrix.apply([4, 5])).to eq([18.0, 35.0])
  end

  it "supports rotation around a point and matrix coefficients" do
    result = described_class.parse("matrix(1 0 0 1 4 5) rotate(90 2 3)").apply([3, 3])
    expect(result[0]).to be_within(1e-9).of(6)
    expect(result[1]).to be_within(1e-9).of(9)
  end

  it "rejects malformed and unsupported transforms" do
    ["scale()", "translate(1,)", "rotate(1 2)", "foo(2)", "scale(1),"].each do |text|
      expect { described_class.parse(text) }.to raise_error(ArgumentError)
    end
  end
end

RSpec.describe "imported anchors" do
  let(:art) do
    Effigy.artwork('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100"><g transform="translate(20 30)"><g id="arm" transform="scale(2)"><path id="blade" d="M0 0 L10 0" transform="translate(5 0)"/></g></g></svg>') do
      anchor :tip, target: :blade, x: 10, y: 0
      animation :attack, duration: 1 do
        track :arm, :rotation do
          key 0, 0
          key 1, 90
        end
        event :impact, at: 1, anchor: :tip
      end
    end
  end

  it "resolves base and animated transforms including unnamed ancestors" do
    expect(art.anchors.fetch(:tip)).to eq([50.0, 30.0])
    point = art.anchors(animation: :attack, time: 1).fetch(:tip)
    expect(point[0]).to be_within(1e-9).of(20)
    expect(point[1]).to be_within(1e-9).of(60)
    expect(art.events(:attack).first[:position]).to eq(point)
    expect(art.snapshot(animation: :attack, time: 1)).to eq([
      art.svg(animation: :attack, time: 1), {tip: point}
    ])
  end

  it "rejects unsupported nested viewports" do
    source = '<svg xmlns="http://www.w3.org/2000/svg"><svg><g id="arm"/></svg></svg>'
    expect do
      Effigy.artwork(source) { anchor :tip, target: :arm, x: 0, y: 0 }
    end.to raise_error(ArgumentError, /unsupported anchor ancestor/)
  end
end
