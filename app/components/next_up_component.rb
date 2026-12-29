class NextUpComponent < ApplicationComponent
  def initialize(label:, name:, target:, unit: nil, href: nil, **html)
    @label = label
    @name = name
    @target = target
    @unit = unit
    @href = href
    @html = html
  end

  private

  def attributes
    merge_attributes({class: "wk-nextup", href: @href}, @html)
  end
end
