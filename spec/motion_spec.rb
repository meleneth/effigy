require "effigy"

RSpec.describe Effigy::PolylinePath do
  it "samples distance rather than vertex index" do
    path = described_class.new([[0, 0], [10, 0], [10, 30]])
    expect(path.length).to eq(40)
    expect(path.point_at(0.5)).to eq([10, 10])
  end

  it "handles repeated points and stationary paths" do
    expect(described_class.new([[1, 2], [1, 2], [3, 2]]).point_at(0.5)).to eq([2, 2])
    expect(described_class.new([[1, 2], [1, 2]]).point_at(0.7)).to eq([1, 2])
  end

  it "owns immutable geometry" do
    input = [[0, 0], [10, 0]]
    path = described_class.new(input)
    input.last[0] = 90
    expect(path.point_at(1)).to eq([10, 0])
    expect(path.points.last).to be_frozen
  end
end

RSpec.describe Effigy::Easing do
  it "retains existing curves and exposes explicit cubic variants" do
    expect(described_class.sample(:ease_in, 0.5)).to eq(0.25)
    expect(described_class.sample(:ease_in_cubic, 0.5)).to eq(0.125)
    expect(described_class.sample(:ease_out_cubic, 0.5)).to eq(0.875)
    expect(described_class.sample(:ease_in_out_cubic, 0.5)).to eq(0.5)
  end
end

RSpec.describe Effigy::Motion do
  it "eases time before sampling spatial distance, with explicit endpoint holds" do
    clip = Effigy::Clip.new(duration: 4)
    clip.path_move(:arm, [[0, 0], [10, 0], [10, 30]], at: 1, duration: 2, ease: :ease_in)
    expect(clip.sample(0)[:arm]).to eq({x: 0, y: 0})
    expect(clip.sample(2)[:arm]).to eq({x: 10, y: 0})
    expect(clip.sample(4)[:arm]).to eq({x: 10, y: 30})
    expect(clip.sample(2)[:arm]).to eq({x: 10, y: 0})
  end

  it "composes independent movement, fade and rotation" do
    model = Effigy.model(:orb) do
      canvas 64, 64
      anchor :center, 0, 0
      animation :fly, duration: 2 do
        move :orb, from: [0, 0], to: [20, 30], duration: 2
        fade :orb, from: 1, to: 0, duration: 2
        rotate :orb, from: 0, to: 90, duration: 2
      end
    end
    expect(model.anchors(animation: :fly, time: 1)[:center]).to eq([10, 15])
    expect(model.svg(animation: :fly, time: 1)).to include("rotate(45.0)", "opacity='0.5'")
  end

  it "rejects channel collisions atomically" do
    clip = Effigy::Clip.new(duration: 2)
    clip.track(:orb, :y) { key 0, 0 }
    expect { clip.move(:orb, from: [0, 0], to: [1, 1], duration: 1) }.to raise_error(ArgumentError, /duplicate track/)
    expect(clip.tracks.map(&:property)).to eq([:y])
  end

  it "rejects intervals outside the clip" do
    clip = Effigy::Clip.new(duration: 2)
    expect { clip.fade(:orb, from: 0, to: 1, at: 1, duration: 2) }.to raise_error(ArgumentError)
  end
end
