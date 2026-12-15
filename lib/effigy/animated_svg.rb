# frozen_string_literal: true
module Effigy
  # Script-free, discrete SMIL preview of the exact sampled SVG poses.
  # Only changing attributes are animated; geometry is not duplicated.
  module AnimatedSVG
    module_function

    def render(source, animation, fps:)
      clip = source.clips.fetch(animation.to_sym)
      times = clip.frame_times(fps: fps)
      # Nonlooping previews hold the actual terminal pose.
      times << clip.duration unless clip.looping
      document = Document.parse(source.svg(animation: animation, time: times.first))
      nodes = document.elements
      original = nodes.map { |node| attributes(node) }
      values = original.map { |attrs| attrs.transform_values { |value| [value] } }

      times.drop(1).each do |time|
        sample = Document.parse(source.svg(animation: animation, time: time))
        other = sample.elements
        unless other.size == nodes.size
          raise ArgumentError, "animated SVG requires stable element topology"
        end
        other.each_with_index do |node, index|
          attrs = attributes(node)
          unless node.expanded_name == nodes[index].expanded_name &&
                 attrs.keys.sort == original[index].keys.sort
            raise ArgumentError, "animated SVG requires stable element attributes"
          end
          attrs.each { |key, value| values[index].fetch(key) << value }
        end
      end

      # Existing animations can compete with the generated timeline.
      if nodes.any? { |node| %w[animate animateTransform animateMotion set].include?(node.name) }
        raise ArgumentError, "source SVG already contains native animations"
      end

      key_times = times.map { |time| format("%.17g", time / clip.duration) }.join(";")
      nodes.each_with_index do |node, index|
        values[index].each do |attribute, samples|
          next if samples.uniq.size == 1
          raise ArgumentError, "unsupported animated attribute #{attribute}" unless
            %w[transform opacity d x1 y1 x2 y2 cx cy r fx fy stop-color stop-opacity offset].include?(attribute)
          node.add_element("animate", {
            "attributeName" => attribute, "calcMode" => "discrete",
            "dur" => "#{clip.duration}s", "keyTimes" => key_times,
            "values" => samples.join(";"),
            "repeatCount" => clip.looping ? "indefinite" : "1",
            "fill" => "freeze"
          })
        end
      end
      document.to_svg
    end

    def attributes(node)
      result = {}
      node.attributes.each_attribute { |attr| result[attr.expanded_name] = attr.value }
      result
    end
  end
end
