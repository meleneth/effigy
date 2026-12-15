Gem::Specification.new do |s|
  s.name = "effigy"
  s.version = "0.1.0"
  s.summary = "Declarative articulated SVG models"
  s.authors = ["Mel"]
  s.required_ruby_version = ">= 3.1"
  s.files = Dir["lib/**/*.rb", "README.md", "examples/**/*.rb", "exe/*"]
  s.bindir = "exe"
  s.executables = ["effigy"]
  s.require_paths = ["lib"]
  s.add_dependency "rexml", ">= 3.2", "< 4"
end
