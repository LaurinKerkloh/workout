# A big number under a caption, on the NowCard and the finish screen.
class StatComponent < ApplicationComponent
  def initialize(label:, value:, unit: nil, muted: false, **html)
    @label = label
    @value = value
    @unit = unit
    @muted = muted
    @html = html
  end

  private

  def value_classes
    class_names("display wk-num", "wk-stat--muted" => @muted)
  end
end
