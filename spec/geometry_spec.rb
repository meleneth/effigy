require "effigy"

RSpec.describe Effigy::Geometry do
  it "constructs regular polygons in SVG coordinates" do
    points = described_class.regular_polygon(sides: 4, radius: 10)
    expect(described_class.points_attribute(points)).to eq("0,-10 10,0 0,10 -10,0")
  end

  it "alternates star radii" do
    points = described_class.star(points: 5, outer: 10, inner: 3)
    expect(points.size).to eq(10)
    points.each_with_index do |(x, y), i|
      expect(Math.hypot(x, y)).to be_within(1e-9).of(i.even? ? 10 : 3)
    end
  end

  it "rejects invalid geometry" do
    expect { described_class.regular_polygon(sides: 2, radius: 5) }.to raise_error(ArgumentError)
    expect { described_class.star(points: 5, outer: 3, inner: 4) }.to raise_error(ArgumentError)
    expect { described_class.regular_polygon(sides: 4, radius: Float::INFINITY) }.to raise_error(ArgumentError)
  end
end

RSpec.describe Effigy::PathBuilder do
  it "emits absolute commands and lexical arc flags" do
    path = described_class.new
    path.move_to(0, 0).line_to(10, 0).quadratic_to(12, 5, 10, 10)
    path.cubic_to(8, 12, 2, 12, 0, 10).arc_to(5, 5, 0, 0, 0).close
    expect(path.to_svg).to eq("M 0 0 L 10 0 Q 12 5 10 10 C 8 12 2 12 0 10 A 5 5 0 0 1 0 0 Z")
  end

  it "requires an initial move" do
    expect { described_class.new.line_to(1, 2) }.to raise_error(ArgumentError)
  end
end

RSpec.describe Effigy::Recipe do
  it "composes parameterized geometry into independent parts" do
    recipe = described_class.new do |radius:, paint:|
      regular_polygon sides: 4, radius: radius, fill: paint
      draw_path stroke: paint do
        move_to 0, 0
        line_to radius, 0
      end
    end
    model = Effigy.model(:test) do
      canvas 100, 100
      part(:a) { use_recipe recipe, radius: 10, paint: "red" }
      part(:b) { use_recipe recipe, radius: 20, paint: "blue" }
    end
    doc = Effigy::Document.parse(model.svg)
    expect(doc.fetch(:a).elements["polygon"].attributes["fill"]).to eq("red")
    expect(doc.fetch(:b).elements["polygon"].attributes["fill"]).to eq("blue")
    expect(doc.fetch(:a).elements["path"].attributes["d"]).to eq("M 0 0 L 10 0")
    expect(doc.fetch(:b).elements["path"].attributes["d"]).to eq("M 0 0 L 20 0")
  end
end
