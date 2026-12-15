require "effigy"

RSpec.describe Effigy::Artwork do
  let(:source) { '<svg xmlns="http://www.w3.org/2000/svg"><g id="arm" transform="translate(20 30)"><path d="M0 0 L0 30"/></g></svg>' }
  let(:artwork) do
    Effigy.artwork(source) do
      pivot :arm, 0, 5
      animation :attack, duration: 1 do
        track :arm, :rotation do
          key 0, 0
          key 1, 90
        end
      end
    end
  end

  it "composes the original transform and local animated pivot" do
    node = Effigy::Document.parse(artwork.svg(animation: :attack, time: 0.5)).fetch(:arm)
    expect(node.attributes["transform"]).to include("translate(20 30) translate(0 0) translate(0.0 5.0) rotate(45.0)")
    expect(node.elements["path"].attributes["d"]).to eq("M0 0 L0 30")
  end

  it "does not accumulate transforms between samples" do
    first = artwork.svg(animation: :attack, time: 0.5)
    artwork.svg(animation: :attack, time: 1)
    expect(artwork.svg(animation: :attack, time: 0.5)).to eq(first)
    expect(Effigy::Document.parse(artwork.svg).fetch(:arm).attributes["transform"]).to eq("translate(20 30)")
  end

  it "exports timestamped frame sequences" do
    expect(artwork.each_frame(:attack, fps: 4).map { |time, _svg| time }).to eq([0.0, 0.25, 0.5, 0.75])
  end
end
