# frozen_string_literal: true
module Effigy
  module SVG
    module_function
    def render(model, pose)
      root = REXML::Element.new("svg")
      root.add_namespace("http://www.w3.org/2000/svg")
      root.add_attributes("width" => model.width.to_s, "height" => model.height.to_s, "viewBox" => "0 0 #{model.width} #{model.height}")
      defs = root.add_element("defs")
      model.materials.each do |name, gradient|
        g = defs.add_element(gradient.kind.to_s, {"id" => name.to_s})
        attributes(g, gradient.attributes.merge(pose.fetch(name, {})))
        gradient.stops.each do |offset, color, opacity, id|
          state = pose.fetch(id, {})
          attrs = {"offset" => state.fetch(:offset, offset).to_s,
                   "stop-color" => state.fetch(:stop_color, color).to_s,
                   "stop-opacity" => state.fetch(:stop_opacity, opacity).to_s}
          attrs["id"] = id.to_s if id
          g.add_element("stop", attrs)
        end
      end
      model.resources.each_value { |resource| defs.add_element(resource.element.deep_clone) }
      render_part(root, model, pose)
      output = String.new
      REXML::Formatters::Default.new.write(root, output)
      output
    end
    def attributes(element, attrs)
      attrs.each do |key, value|
        value = "url(##{value})" if Resources.reference?(key) && value.is_a?(Symbol)
        element.add_attribute(key.to_s.tr("_", "-"), value.to_s)
      end
    end
    def render_part(parent, part, pose)
      s = pose.fetch(part.name, {})
      group = parent.add_element("g", {"id" => part.name.to_s})
      attributes(group, part.presentation.reject { |k, _| %w[id transform].include?(k.to_s) })
      group.add_attribute("transform", part.transform(s).svg)
      group.add_attribute("opacity", s[:opacity].to_s) if s.key?(:opacity)
      part.items.each do |item|
        if item.is_a?(Part)
          render_part(group, item, pose)
        else
          tag, attrs = item
          state = attrs[:id] ? pose.fetch(attrs[:id].to_sym, {}) : {}
          attributes(group.add_element(tag.to_s), attrs.merge(state))
        end
      end
    end
  end
end
