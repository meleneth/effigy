require "effigy"

rest = "M 24 96 C 14 70 32 38 64 38 C 96 38 114 70 104 96 C 90 110 38 110 24 96 Z"
squash = "M 14 96 C 6 78 35 65 64 65 C 93 65 122 78 114 96 C 96 110 32 110 14 96 Z"
stretch = "M 36 96 C 28 60 42 16 64 16 C 86 16 100 60 92 96 C 82 110 46 110 36 96 Z"

Effigy.model(:slime) do
  canvas 128, 128
  radial_gradient :gel, center: [0.35, 0.25], radius: 0.8 do
    stop 0, "#dcfce7"
    stop 0.35, "#4ade80"
    stop 1, "#166534"
  end
  path rest, id: :body, fill: :gel, stroke: "#14532d", stroke_width: 2
  part :face do
    position 64, 72
    circle cx: -12, cy: 0, r: 4, fill: "#052e16"
    circle cx: 12, cy: 0, r: 4, fill: "#052e16"
    path "M-5 8 Q0 12 5 8", fill: "none", stroke: "#052e16", stroke_width: 2
  end
  animation :bounce, duration: 1, looping: true do
    track :body, :d do
      key 0, rest, ease: :ease_in
      key 0.25, squash, ease: :ease_out
      key 0.6, stretch, ease: :ease_in_out
      key 1, rest
    end
    track :face, :y do
      key 0, 0, ease: :ease_in
      key 0.25, 13, ease: :ease_out
      key 0.6, -18, ease: :ease_in_out
      key 1, 0
    end
  end
end
