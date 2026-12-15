require "effigy"
model = Effigy.model(:knight) do
  canvas 128, 128
  linear_gradient :steel, from: [0, 0], to: [1, 0] do
    stop 0, "#334155"
    stop 0.5, "#e2e8f0"
    stop 1, "#64748b"
  end
  part :torso do
    rect x: 44, y: 44, width: 40, height: 50, rx: 8, fill: "#428eae"
    circle cx: 64, cy: 28, r: 18, fill: "#e5b58b"
    part :arm do
      position 84, 48
      rect x: -5, y: 0, width: 10, height: 30, rx: 4, fill: :steel
      part :sword do
        position 0, 30
        anchor :sword_tip, 40, 0
        anchor :grip, 0, 0
        path "M0 -4 L30 -4 L40 0 L30 4 L0 4 Z", fill: :steel
      end
    end
  end
  animation :attack, duration: 0.8 do
    event :windup, at: 0.24
    event :impact, at: 0.4, anchor: :sword_tip
    track :arm, :rotation do
      key 0, 0
      key 0.24, -120
      key 0.4, 40
      key 0.8, 0
    end
  end
end
if $PROGRAM_NAME == __FILE__
  puts model.svg(animation: :attack, time: Float(ARGV.fetch(0, "0")))
end
model
