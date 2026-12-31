# The set to do now. `context` says where it sits, `actions` holds Adjust and Log set. `side` shows the side switch.
class NowCardComponent < ApplicationComponent
  SIDES = {left: "Left", right: "Right"}.freeze

  # slot is the superset slot ("A2"), position is "Set 2 of 3"
  renders_one :context, ->(text, slot: nil, position: nil) do
    safe_join([
      tag.span(class: "wk-now__where") do
        safe_join([(tag.span(slot, class: "wk-superset__letter") if slot), tag.span(text, class: "wk-overline")])
      end,
      (tag.span(position, class: "wk-caption") if position)
    ])
  end
  # Replaces the big numbers, e.g. with steppers
  renders_one :target
  renders_one :note, NoteComponent
  renders_one :actions
  renders_one :footer

  def initialize(name:, reps: nil, seconds: nil, weight: nil, side: nil, done_sides: [], **html)
    raise ArgumentError, "unknown side #{side.inspect}" unless side.nil? || SIDES.key?(side)

    @name = name
    @reps = reps
    @seconds = seconds
    @weight = weight
    @side = side
    @done_sides = done_sides
    @html = html
  end

  private

  def attributes
    merge_attributes({class: "wk-now"}, @html)
  end

  def amount
    label = [@seconds ? "Time" : "Reps", @side].compact.join(" · ")
    StatComponent.new(label:, value: @seconds ? clock(@seconds) : @reps || "–")
  end

  def load
    return StatComponent.new(label: "Weight · kg", value: weight(@weight)) if @weight

    StatComponent.new(label: "Weight", value: tag.abbr("BW", title: "Bodyweight"), muted: true)
  end
end
