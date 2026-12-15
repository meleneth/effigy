require "effigy"

RSpec.describe "animation events" do
  let(:model) do
    Effigy.model(:test) do
      canvas 32, 32
      part :arm do
        anchor :tip, 10, 0
      end
      animation :attack, duration: 1 do
        event :finish, at: 1
        event :impact, at: 0.35, anchor: :tip
        event :sound, at: 0.35
        event :impact, at: 0.8
        track :arm, :x do
          key 0, 0
          key 1, 20
        end
      end
    end
  end

  it "orders markers by time and preserves declaration order for ties" do
    expect(model.events(:attack).map { |e| e[:name] }).to eq(%i[impact sound impact finish])
  end

  it "resolves anchor coordinates at the exact event time" do
    entry = model.events(:attack).first
    expect(entry.values_at(:time, :anchor)).to eq([0.35, :tip])
    expect(entry[:position][0]).to be_within(1e-9).of(17)
    expect(entry[:position][1]).to eq(0)
    expect(model.clips[:attack].frame_times(fps: 2)).not_to include(0.35)
  end

  it "rejects invalid times and duplicate loop seam markers" do
    clip = Effigy::Clip.new(duration: 1, looping: true)
    expect { clip.event(:start, at: 0) }.not_to raise_error
    [1, -0.1, Float::INFINITY, 2].each do |time|
      expect { clip.event(:bad, at: time) }.to raise_error(ArgumentError)
    end
  end

  it "rejects unknown anchors" do
    expect do
      Effigy.model(:bad) do
        canvas 10, 10
        animation(:idle, duration: 1) { event :impact, at: 0, anchor: :missing }
      end
    end.to raise_error(ArgumentError, /unknown event anchor/)
  end

  it "supports imported events and rejects unknown anchors" do
    art = Effigy.artwork('<svg xmlns="http://www.w3.org/2000/svg"/>') do
      animation(:idle, duration: 1) { event :sound, at: 0.5 }
    end
    expect(art.events(:idle)).to eq([{name: :sound, time: 0.5}])
    expect do
      art.animation(:bad, duration: 1) { event :impact, at: 0, anchor: :missing }
    end.to raise_error(ArgumentError, /unknown event anchor/)
  end
end
