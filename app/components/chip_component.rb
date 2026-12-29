# A muscle group: primary by default, `secondary: true` for the outlined one.
class ChipComponent < ApplicationComponent
  def initialize(text, secondary: false, **html)
    @text = text
    @secondary = secondary
    @html = html
  end

  private

  def attributes
    merge_attributes({class: class_names("wk-chip", "wk-chip--secondary" => @secondary)}, @html)
  end
end
