require "effigy"

art = Effigy.artwork(File.read(ARGV.fetch(0))) do
  pivot :arm, 0, 0
  animation :swing, duration: 1 do
    track :arm, :rotation do
      key 0, 0
      key 0.5, -90
      key 1, 0
    end
  end
end

puts art.svg(animation: :swing, time: Float(ARGV.fetch(1, "0.5")))
