# Effigy

Ruby DSL for articulated vector art. Sample named clips at explicit timestamps and emit static SVG. No Manyfold dependency or GitHub Actions.

Run `bundle install`, `bundle exec rspec`, and `bundle exec ruby examples/knight.rb > knight.svg`.

Initial implementation supports nested groups, geometry, reusable gradients and linear transform tracks. Rasterization and SVG import are future work. Frames use half-open intervals [0,duration).
