require "effigy"

crystal = Effigy::Recipe.new do |radius:, paint:|
  regular_polygon sides: 6, radius: radius, fill: paint, stroke: "#164e63"
  star points: 6, outer: radius * 0.8, inner: radius * 0.25,
       fill: "#ffffff", opacity: 0.4
end

model = Effigy.model(:arcane) do
  canvas 128, 128
  radial_gradient :energy, center: [0.35, 0.3], radius: 0.7 do
    stop 0, "#ecfeff"
    stop 0.4, "#22d3ee"
    stop 1, "#164e63"
  end
  part :core do
    position 64, 64
    use_recipe crystal, radius: 24, paint: :energy
  end
  part :orbit do
    position 64, 64
    3.times do |i|
      part :"satellite_#{i}" do
        angle = i * 2 * Math::PI / 3
        position 45 * Math.cos(angle), 45 * Math.sin(angle)
        use_recipe crystal, radius: 9, paint: :energy
      end
    end
  end
  animation :idle, duration: 2, looping: true do
    track :orbit, :rotation do
      key 0, 0
      key 2, 360
    end
    track :energy, :r do
      key 0, 0.5, ease: :ease_in_out
      key 1, 0.8, ease: :ease_in_out
      key 2, 0.5
    end
  end
end

if $PROGRAM_NAME == __FILE__
  puts model.svg(animation: :idle, time: Float(ARGV.fetch(0, "0")))
end
model
