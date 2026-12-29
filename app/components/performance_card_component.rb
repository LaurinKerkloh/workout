# An exercise in the planner. With `href` the whole card opens it, while links and buttons inside keep working.
class PerformanceCardComponent < ApplicationComponent
  renders_one :handle, ->(label: "Move #{@name}", **html) do
    tag.button(render(IconComponent.new(:handle)),
      **merge_attributes({type: "button", class: "wk-perf__handle", aria: {label:}}, html))
  end
  renders_one :menu
  renders_many :sets, types: {
    row: {renders: SetRowComponent, as: :set},
    pair: {renders: SetPairComponent, as: :set_pair}
  }
  renders_many :notes, NoteComponent
  renders_one :rest, RestChipComponent
  renders_one :add_set

  def initialize(name:, href: nil, muscles: [], secondary_muscles: [], highlighted: false, **html)
    @name = name
    @href = href
    @muscles = muscles
    @secondary_muscles = secondary_muscles
    @highlighted = highlighted
    @html = html
  end

  private

  def attributes
    merge_attributes({class: class_names("wk-card wk-perf", "wk-perf--highlighted" => @highlighted)}, @html)
  end

  def head_classes
    class_names("wk-perf__head", "wk-perf__head--fixed" => !handle?)
  end
end
