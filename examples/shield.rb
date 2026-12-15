require "effigy"

Effigy.model(:shield) do
  canvas 128, 128

  linear_gradient :steel, from: [0, 0], to: [1, 1] do
    stop 0, "#dbeafe"
    stop 0.5, "#475569"
    stop 1, "#94a3b8"
  end

  pattern :scales, width: 12, height: 8, patternUnits: "userSpaceOnUse" do
    rect width: 12, height: 8, fill: :steel
    path "M0 0 Q6 12 12 0", fill: "none", stroke: "#1e293b", stroke_width: 1
  end

  clip_path :outline do
    path "M64 12 L106 28 L100 80 Q86 108 64 119 Q42 108 28 80 L22 28 Z"
  end

  radial_gradient :light, center: [0.5, 0.5], radius: 0.6 do
    stop 0, "white", id: :core
    stop 1, "#22d3ee", opacity: 0
  end

  filter :glow, x: "-50%", y: "-50%", width: "200%", height: "200%" do
    gaussian_blur std_deviation: 3, in: "SourceGraphic", result: "blur"
    merge "blur", "SourceGraphic"
  end

  part :body, clip_path: :outline do
    rect width: 128, height: 128, fill: :scales
    circle cx: 64, cy: 64, r: 45, fill: :light
  end

  part :rune, filter: :glow do
    position 64, 64
    star points: 6, outer: 24, inner: 10, fill: "#67e8f9"
  end

  animation :idle, duration: 2, looping: true do
    track :core, :stop_opacity do
      key 0, 0.3, ease: :ease_in_out
      key 1, 1, ease: :ease_in_out
      key 2, 0.3
    end
    track :rune, :rotation do
      key 0, 0
      key 2, 360
    end
  end
end
