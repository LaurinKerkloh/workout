# A one-line card: an exercise in the draft review or a superset, or a collapsed group. `trailing` is the text on the
# right, `leading` goes before the title. With a block it becomes a <details> that opens to show the block.
class SummaryCardComponent < ApplicationComponent
  renders_one :leading
  renders_one :trailing

  def initialize(title:, caption: nil, target: nil, unit: nil, href: nil, open: false, **html)
    @title = title
    @caption = caption
    @target = target
    @unit = unit
    @href = href
    @open = open
    @html = html
  end

  private

  def attributes
    merge_attributes({class: "wk-card wk-summary"}, @html)
  end

  def details_attributes
    merge_attributes({class: "wk-collapse", open: @open}, @html)
  end
end
