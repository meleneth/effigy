require "effigy"

RSpec.describe Effigy::Document do
  let(:source) do
    <<~SVG
      <?xml version="1.0"?>
      <svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="0 0 100 100">
        <!-- retained -->
        <defs><pattern id="texture" width="1" height="1"><path d="M0 0 L1 1"/></pattern></defs>
        <g id="arm" transform="translate(20 30)">
          <use xlink:href="#texture"/>
          <text>hello <tspan>world</tspan> !</text>
        </g>
      </svg>
    SVG
  end

  it "retains namespaces, comments, unknown geometry and mixed text" do
    doc = described_class.parse(source)
    copy = described_class.parse(doc.to_svg)
    expect(copy.fetch(:texture).name).to eq("pattern")
    expect(copy.fetch(:arm).elements["use"].attributes["xlink:href"]).to eq("#texture")
    expect(copy.to_svg).to include("<!-- retained -->", "hello ", " !")
  end

  it "edits a copy without changing the original" do
    doc = described_class.parse(source)
    copy = doc.copy.set(:arm, fill: "#abc", transform: nil)
    expect(copy.fetch(:arm).attributes["fill"]).to eq("#abc")
    expect(copy.fetch(:arm).attributes["transform"]).to be_nil
    expect(doc.fetch(:arm).attributes["fill"]).to be_nil
  end

  it "rejects duplicate identifiers, non-SVG roots and doctypes" do
    expect { described_class.parse('<svg xmlns="http://www.w3.org/2000/svg"><g id="a"/><g id="a"/></svg>') }.to raise_error(ArgumentError, /duplicate/)
    expect { described_class.parse("<html/>") }.to raise_error(ArgumentError, /root/)
    expect { described_class.parse('<!DOCTYPE svg><svg xmlns="http://www.w3.org/2000/svg"/>') }.to raise_error(ArgumentError, /DOCTYPE/)
  end
end
