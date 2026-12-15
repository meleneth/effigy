# Effigy

Ruby DSL for articulated vector art. Sample named clips at explicit timestamps and emit static SVG. No Manyfold dependency or GitHub Actions.

Run `bundle install`, `bundle exec rspec`, and `bundle exec ruby examples/knight.rb > knight.svg`.

Initial implementation supports nested groups, geometry, reusable gradients and linear transform tracks. Rasterization is future work. Frames use half-open intervals [0,duration).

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

Imported animation targets must be named SVG groups. Existing transform lists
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
coordinate system. Stop/color animation is not yet supported.
Both Model and Artwork offer each_frame (timestamp and SVG) and frames (SVG array).
