# columns: ["A1 Pull", "A2 Dip"]; rounds: one array per round, aligned with the columns, of {value:, state:} or nil
# where the exercise has no set in that round.
class RoundGridComponent < ApplicationComponent
  STATES = {planned: "planned", active: "now", done: "done", skipped: "skipped"}.freeze

  def initialize(columns:, rounds:, label: "Superset rounds", **html)
    @columns = columns
    @rounds = rounds
    @label = label
    @html = html
  end

  private

  def attributes
    merge_attributes({class: "wk-rounds", role: "table", aria: {label: @label}, style: "--cols:#{@columns.size}"}, @html)
  end

  def cell(set)
    state = set.fetch(:state, :planned)
    word = STATES.fetch(state)
    tag.span(role: "cell", class: class_names("wk-rounds__cell", "wk-rounds__cell--#{state}" => state != :planned)) do
      safe_join([set[:value], tag.span(" #{word}", class: "wk-hidden")])
    end
  end

  def round_classes(round)
    class_names("wk-caption", "wk-rounds__now" => round.any? { it && it[:state] == :active })
  end
end
