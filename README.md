# Effigy

Ruby DSL for articulated vector art. Sample named clips at explicit timestamps and emit static SVG. No Manyfold dependency or GitHub Actions.

Run `bundle install`, `bundle exec rspec`, and `bundle exec ruby examples/knight.rb > knight.svg`.

Initial implementation supports nested groups, geometry, reusable gradients and linear transform tracks. PNG rasterization is available through the optional resvg CLI. Frames use half-open intervals [0,duration).

## Existing SVG artwork

```ruby
document = Effigy::Document.parse(File.read("knight.svg"))
document.set(:arm, fill: "#abc")

art = Effigy.artwork(document.to_svg) do
  pivot :arm, 0, 5
  animation :attack, duration: 1 do
    track :arm, :rotation do
      key 0, 0
      key 1, 90
    end
  end
end

art.each_frame(:attack, fps: 30) do |time, svg|
  # Pass static SVG to a rasterizer.
end
```

Imported animation targets must be named SVG groups, gradients or stops. Existing transform lists
are preserved and local animation deltas appended. Opacity tracks replace the
group opacity. CSS transforms, existing SMIL animation, reference rewriting
and path morphing are not evaluated yet. Use static, trusted source artwork;
XML parsing is not an SVG sanitizer. DOCTYPE is rejected. Round trips are
structural, not byte-identical.

## Easing and gradient motion

Each key's optional `ease:` controls the segment from that key to the next.
Supported values: `linear`, `step`, `ease_in` (quadratic), `ease_out`
(quadratic), and `ease_in_out` (smoothstep).

```ruby
animation :pulse, duration: 1, looping: true do
  track :light, :r do
    key 0, 0.25, ease: :ease_in_out
    key 0.5, 0.75, ease: :ease_in_out
    key 1, 0.25
  end
end
```

Tracks may target named gradients as well as parts in either authoring route.
Linear gradients support x1/y1/x2/y2; radial gradients support cx/cy/r/fx/fy.
Values are unitless SVG coordinates, interpreted in the gradient's existing
coordinate system. Named gradient stops support color, opacity and offset animation.
Both Model and Artwork offer each_frame (timestamp and SVG) and frames (SVG array).

## Rasterized output

Install a compatible resvg CLI on PATH (or supply its absolute executable path).
The gem itself does not require a renderer for SVG-only operations.

```ruby
export = Effigy::Export.new(model)
File.binwrite("pose.png", export.png(animation: :attack, time: 0.24))
export.sequence(:attack, fps: 30, directory: "build/attack")
```

The same interface works with imported Artwork. A custom backend implements
`render(svg)` and returns PNG bytes. Output uses the SVG's intrinsic dimensions;
the default backend adds no background. Use a fixed SVG canvas for animation.
The sequence includes numbered PNGs and a versioned JSON manifest containing
timestamps, frame durations, dimensions and SHA-256 digests. It stages output
beside the destination and publishes only after all frames succeed. Existing
destinations are rejected; callers must serialize concurrent writers targeting
the same directory. PNG validation checks headers and dimensions, not full
decoding. Pin the renderer version, fonts and source resources for reproducible
pixel output. Only render trusted artwork; the renderer is not sandboxed here.
No atlas packing or engine-specific metadata is performed.

## Procedural geometry and recipes

```ruby
gem_shape = Effigy::Recipe.new do |radius:, paint:|
  regular_polygon sides: 6, radius: radius, fill: paint
  star points: 6, outer: radius * 0.8, inner: radius * 0.25,
       fill: "white", opacity: 0.4
end

model = Effigy.model(:gems) do
  canvas 128, 128
  part :ruby do
    position 32, 64
    use_recipe gem_shape, radius: 20, paint: "red"
  end
  part :sapphire do
    position 96, 64
    use_recipe gem_shape, radius: 20, paint: "blue"
  end
end
```

Recipes are ordinary Ruby objects with explicit parameters, scoped to the
receiving part. They can compose other recipes and use ordinary Ruby control
flow. No global registry or RNG is introduced. Geometry helpers emit standard
SVG polygon coordinates. `draw_path` constructs absolute move, line, quadratic,
cubic, arc and close commands; raw path strings remain supported unchanged.
Generated coordinates are rounded to nine decimal places.
See `examples/arcane.rb` for an animated procedural model.

## Animated gradient stops

```ruby
linear_gradient :blade, from: [0, 0], to: [1, 0] do
  stop 0, "#334155"
  stop 0.5, "#ffffff", id: :highlight
  stop 1, "#334155"
end

animation :charge, duration: 1 do
  track :highlight, :stop_color do
    key 0, "#ffffff"
    key 1, "#a855f7"
  end
  track :highlight, :offset do
    key 0, 0.1
    key 1, 0.9
  end
end
```

Imported SVG stops use their existing XML IDs. Color keys accept #RGB and
#RRGGBB; interpolation is component-wise in encoded sRGB with nearest-byte
rounding. Stop opacity and offset are unitless numbers in [0,1]. Stops retain
declaration order; SVG's normal nondecreasing-offset clamping applies if
animated offsets cross. CSS rules overriding presentation attributes are not
evaluated. Named colors remain valid for static artwork.

## Command-line interface

Ruby model files are trusted executable source. Their final expression must
return an Effigy::Model or Effigy::Artwork. Do not run untrusted model files.
The CLI supports discovery, single SVG/PNG poses and complete PNG sequences.

```bash
bundle exec exe/effigy clips examples/arcane.rb
bundle exec exe/effigy svg examples/arcane.rb -a idle -t 0.5 -o pose.svg
bundle exec exe/effigy png examples/arcane.rb -a idle -t 0.5 -o pose.png
bundle exec exe/effigy sequence examples/arcane.rb -a idle --fps 30 -o build/arcane
```

The last command produces 60 PNGs and a JSON manifest for the two-second clip.
PNG commands require resvg on PATH or `--renderer /path/to/resvg`. SVG and PNG
default to stdout when no output is specified (or when output is "-").
Existing output files/directories are rejected. After installing the gem,
use `effigy` directly. `effigy help` and `effigy svg --help` print usage.
The knight and arcane examples also retain their direct Ruby invocation.

## Attachment points

Declare anchors within a procedural part's local coordinate system:

```ruby
part :weapon do
  position 0, 30
  anchor :sword_tip, 40, 0
  path "M0 -4 L30 -4 L40 0 L30 4 L0 4 Z"
end
```

`model.anchors(animation: :attack, time: 0.24)` returns a hash of anchor names
to [x,y] in root SVG user units. Anchors inherit all ancestor transforms,
including pivot, rotation, nonuniform scale and translation. Anchor names
must be unique per model. `model.snapshot` returns [svg, anchors] from one
sampled pose. Manifest version 2 includes an anchors object per frame and
anchor_space: svg_user_units. Coordinates are not automatically converted to
raster pixels if the renderer scales the canvas. Imported artwork supports anchors on named shapes and groups.

## Animation event markers

```ruby
animation :attack, duration: 0.8 do
  event :windup, at: 0.24
  event :impact, at: 0.4, anchor: :sword_tip
end
```

Events are ordered by timestamp, then declaration order for ties. Repeated
names are allowed. Nonlooping clips accept events on [0,duration]; looping
clips use [0,duration), with the next cycle's zero representing the seam.
`model.events(:attack)` returns one cycle of resolved markers; anchor positions
are sampled at the exact marker timestamp, independently of bake FPS.
Imported artwork supports anchored and unanchored markers. Manifest version 3 adds
top-level looping and events fields, retaining per-frame anchors from v2.
Effigy describes events but never dispatches gameplay actions.

## SVG resources

```ruby
pattern :tiles, width: 8, height: 8, patternUnits: "userSpaceOnUse" do
  rect width: 8, height: 8, fill: "#334155"
end
clip_path :outline do
  circle cx: 32, cy: 32, r: 24
end
filter :glow do
  gaussian_blur std_deviation: 2, in: "SourceGraphic", result: "blur"
  merge "blur", "SourceGraphic"
end
part :face, clip_path: :outline, filter: :glow do
  rect width: 64, height: 64, fill: :tiles
end
```

Masks, patterns, clipping paths and filters are named definitions backed by
REXML elements. Shape helpers and recipes are available inside geometric
resources. Filters expose gaussian_blur, offset, merge and an explicit
`node(:feColorMatrix, **attributes)` escape hatch for supported SVG primitives.
Use SVG spelling for case-sensitive attributes such as patternUnits and
stdDeviation; snake case translates to hyphens. Symbolic paint, clip, mask
and filter references emit url(#id). Use strings for literal values.
Resource definitions are static in this iteration; animated gradient stops
and ordinary part tracks remain supported. Filter support depends on the
renderer. Resource graphs are not exhaustively validated (e.g. arbitrary
literal URLs, dependency cycles and filter input names).
See examples/shield.rb for a combined demonstration.

## Geometry deformation

Named procedural paths (using `id:`) and imported SVG paths can animate
their `d` attribute:

```ruby
path "M0 0 Q10 20 20 0 Z", id: :body
animation :bend, duration: 1 do
  track :body, :d do
    key 0, "M0 0 Q10 20 20 0 Z", ease: :ease_in_out
    key 1, "M0 0 Q30 40 20 0 Z"
  end
end
```

Morph keys require explicit uppercase absolute M/L/H/V/C/S/Q/T/A/Z
commands, with one command per operand group, and identical command
topology throughout a track. Arc flags must match. Coordinates and control
points interpolate using the existing easing functions, rounded to nine
decimal places on output. No automatic topology matching, relative command
normalization or mesh deformation. Nonanimated paths still accept raw SVG.
The authored base path is independent of the animation keys. Anchors remain
part-local and do not automatically follow deformed contours.
See examples/slime.rb for squash-and-stretch.

## Animated SVG previews

```ruby
File.write("preview.svg", model.animated_svg(:attack, fps: 30))
```

```bash
bundle exec exe/effigy animated-svg examples/slime.rb -a bounce --fps 30 -o slime.svg
```

The exporter samples the existing evaluator and emits discrete SMIL animation
on changing attributes only. It does not generate JavaScript or duplicate
geometry for every frame. Looping clips retain the same half-open sample
interval as PNG sequences; nonlooping clips additionally sample the terminal
pose and freeze there. This is a sampled preview, not continuous native
spline translation. Browser SMIL support is required. Input must have stable
element structure and must not already contain native animations; existing
CSS animations or external resources are not made self-contained. Events
remain metadata in the PNG manifest and are not dispatched by SVG previews.

## Imported attachment points

```ruby
art = Effigy.artwork(File.read("knight.svg")) do
  anchor :sword_tip, target: :blade, x: 40, y: 0
  animation :attack, duration: 1 do
    track :arm, :rotation do
      key 0, 0
      key 1, 90
    end
    event :impact, at: 0.75, anchor: :sword_tip
  end
end
```

Anchors are declared before clips that reference them. They resolve through
the sampled SVG DOM, including unnamed ancestors and original transform
lists (matrix, translate, scale, rotate, skewX, skewY). Coordinates are root
SVG user units, excluding the root viewport transform. The same snapshot
and event APIs and manifest v3 apply to both authoring routes. Nested SVG
viewports, use instances, resource coordinate systems and CSS transforms
are not evaluated; use ordinary groups and shapes with SVG transform
attributes. External or stylesheet-defined transforms are not detected.

## Motion primitives

Spatial paths are immutable and distance-parameterized, independently of
timing. Motion primitives write the same target channels as keyframe tracks.

```ruby
route = Effigy::PolylinePath.new([[0, 0], [30, 0], [30, 60]])
animation :fly, duration: 2 do
  path_move :orb, route, at: 0.25, duration: 1.5, ease: :ease_in_out_cubic
  fade :orb, from: 1, to: 0, at: 1.5, duration: 0.5
  rotate :orb, from: 0, to: 180, duration: 2
end
```

Move is the two-point case of path_move. Fade and rotate delegate to tween.
Motion coordinates are x/y animation deltas, not absolute document positions.
Outside a motion interval its endpoints are held, consistent with keyframes.
Independent channels compose; overlapping ownership of one target/property is
rejected rather than implicitly blended. Existing ease_in/ease_out/ease_in_out
retain their original meanings; explicit cubic variants are available. All
outputs sample the same timeline. No frame-dependent mutation or callbacks.
