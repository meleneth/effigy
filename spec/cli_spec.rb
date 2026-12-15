require "effigy"
require "effigy/cli"
require "stringio"
require "tmpdir"

RSpec.describe Effigy::CLI do
  let(:out) { StringIO.new }
  let(:err) { StringIO.new }
  let(:cli) { described_class.new(stdout: out, stderr: err) }

  around do |example|
    Dir.mktmpdir do |dir|
      @directory = dir
      @model = File.join(dir, "model.rb")
      File.write(@model, <<~RUBY)
        Effigy.model(:demo) do
          canvas 32, 32
          part :arm do
            rect x: 0, y: 0, width: 8, height: 16
          end
          animation :attack, duration: 1 do
            track :arm, :rotation do
              key 0, 0
              key 1, 90
            end
          end
        end
      RUBY
      example.run
    end
  end

  it "lists clips without a renderer" do
    expect(cli.run(["clips", @model])).to eq(0)
    expect(out.string).to eq("attack\t1.0\n")
  end

  it "samples SVG to stdout" do
    expect(cli.run(["svg", @model, "-a", "attack", "-t", "0.5"])).to eq(0)
    expect(out.string).to include("rotate(45.0)")
    expect(err.string).to be_empty
  end

  it "writes a new file and refuses to overwrite it" do
    path = File.join(@directory, "pose.svg")
    expect(cli.run(["svg", @model, "-o", path])).to eq(0)
    first = File.binread(path)
    expect(cli.run(["svg", @model, "-o", path])).to eq(1)
    expect(File.binread(path)).to eq(first)
  end

  it "rejects missing clips and invalid model return values" do
    expect(cli.run(["svg", @model, "-a", "missing"])).to eq(1)
    File.write(@model, "42")
    expect(cli.run(["svg", @model])).to eq(1)
    expect(err.string).to include("model file must return")
  end

  it "validates sequence arguments before loading the model" do
    expect(cli.run(["sequence", "/missing.rb"])).to eq(1)
    expect(err.string).to include("sequence requires")
  end

  it "reports missing renderer" do
    expect(cli.run(["png", @model, "--renderer", "/nonexistent/resvg"])).to eq(1)
    expect(err.string).to include("renderer unavailable")
  end
end
