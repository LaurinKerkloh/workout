# "1:30 between sets"; a link with `href`, centred on a dashed rule with `line: true` (between items).
class RestChipComponent < ApplicationComponent
  def initialize(seconds:, text: nil, href: nil, line: false, **html)
    @seconds = seconds.to_i
    @text = text
    @href = href
    @line = line
    @html = html
  end

  private

  def attributes
    merge_attributes({href: @href, class: class_names("wk-restchip", "wk-restchip--zero" => @seconds.zero?)}, @html)
  end

  def label
    @seconds.zero? ? "No rest" : [clock(@seconds), @text].compact.join(" ")
  end

  def says_rest?
    label.match?(/rest/i)
  end

  def chip
    content_tag(@href ? :a : :span, **attributes) do
      safe_join([render(IconComponent.new(:timer)), (tag.span("Rest ", class: "wk-hidden") unless says_rest?), label])
    end
  end
end
