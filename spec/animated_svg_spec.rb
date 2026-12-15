require "effigy"

RSpec.describe Effigy::AnimatedSVG do
  def source(looping:)
    Effigy.model(:test) do
      canvas 32, 32
      part :arm do
        rect width: 5, height: 10
      end
      animation :attack, duration: 1, looping: looping do
        track :arm, :rotation do
          key 0, 0
          key 1, 90
        end
      end
    end
  end

  it "uses exact frame samples and holds the terminal pose for nonlooping clips" do
    model = source(looping: false)
    doc = Effigy::Document.parse(model.animated_svg(:attack, fps: 2))
    node = doc.fetch(:arm).elements["animate"]
    expect(node.attributes["attributeName"]).to eq("transform")
    expect(node.attributes["calcMode"]).to eq("discrete")
    expect(node.attributes["keyTimes"]).to eq("0;0.5;1")
    expect(node.attributes["values"].split(";").last).to include("rotate(90.0)")
    expect(node.attributes["fill"]).to eq("freeze")
    expect(node.attributes["repeatCount"]).to eq("1")
    expect(model.svg).not_to include("<animate")
  end

  it "loops without including a duplicate seam sample" do
    doc = Effigy::Document.parse(source(looping: true).animated_svg(:attack, fps: 2))
    node = doc.fetch(:arm).elements["animate"]
    expect(node.attributes["keyTimes"]).to eq("0;0.5")
    expect(node.attributes["repeatCount"]).to eq("indefinite")
  end

  it "exports imported path morphs" do
    art = Effigy.artwork('<svg xmlns="http://www.w3.org/2000/svg"><path id="body" d="M0 0 L1 1"/></svg>') do
      animation :bend, duration: 1 do
        track :body, :d do
          key 0, "M0 0 L1 1"
          key 1, "M0 0 L3 3"
        end
      end
    end
    node = Effigy::Document.parse(art.animated_svg(:bend, fps: 2)).fetch(:body).elements["animate"]
    expect(node.attributes["values"]).to eq("M 0 0 L 1 1;M 0 0 L 2 2;M 0 0 L 3 3")
  end

  it "rejects competing native animation" do
    art = Effigy.artwork('<svg xmlns="http://www.w3.org/2000/svg"><g><animate attributeName="opacity" from="0" to="1" dur="1s"/></g></svg>') do
      animation(:idle, duration: 1) {}
    end
    expect { art.animated_svg(:idle, fps: 2) }.to raise_error(ArgumentError, /native animations/)
  end
end
