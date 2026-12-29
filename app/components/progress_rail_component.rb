# One segment per top-level item: [{sets: 4, state: :done}, {sets: 3, state: :active}, {sets: 8, state: :planned}]
class ProgressRailComponent < ApplicationComponent
  STATES = {done: "is-done", active: "is-active", planned: nil}.freeze

  def initialize(segments:, label:, **html)
    @segments = segments
    @label = label
    @html = html
  end

  private

  def attributes
    merge_attributes({class: "wk-progress", role: "img", aria: {label: @label}}, @html)
  end
end
