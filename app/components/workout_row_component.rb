# A workout in the list. The caption is the block, or `caption:`.
class WorkoutRowComponent < ApplicationComponent
  def initialize(name:, status:, href:, caption: nil, highlighted: false, **html)
    @name = name
    @status = status.to_sym
    @href = href
    @caption = caption
    @highlighted = highlighted
    @html = html
  end

  private

  def attributes
    merge_attributes({class: class_names("wk-row", "wk-row--draft" => @status == :draft,
      "wk-row--highlighted" => @highlighted)}, @html)
  end
end
