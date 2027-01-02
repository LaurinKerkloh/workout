# A −/value/+ form control. The visible value is a text input, so tapping it allows typing. format: :time shows 0:45 and
# submits seconds. negative_label: a toggle for the sign, since the number pads of phones have no minus.
class StepperComponent < ApplicationComponent
  FORMATS = %i[number time].freeze

  def initialize(name:, label:, value: nil, step: 1, min: 0, max: nil, format: :number, id: nil,
    decrease_label: nil, increase_label: nil, negative_label: nil, input: {}, **html)
    raise ArgumentError, "unknown format #{format.inspect}" unless FORMATS.include?(format)

    @name = name
    @label = label
    @value = value
    @step = step
    @min = min
    @max = max
    @format = format
    @id = id || name.to_s.parameterize(separator: "_")
    @decrease_label = decrease_label
    @increase_label = increase_label
    @negative_label = negative_label
    @input = input
    @html = html
  end

  private

  def time? = @format == :time

  # With a plain hyphen: it gets submitted
  def number = weight(@value)&.sub("−", "-")

  # "Weight · kg" → "weight"
  def noun = @label.split(" · ").first.downcase

  def attributes
    merge_attributes({data: {
      controller: "stepper",
      stepper_step_value: @step,
      stepper_min_value: @min,
      stepper_max_value: @max,
      stepper_format_value: @format
    }}, @html)
  end

  def display_attributes
    own = {
      id: @id, type: "text", class: "wk-stepper__value", autocomplete: "off",
      inputmode: (time? || whole_numbers?) ? "numeric" : "decimal",
      value: time? ? clock(@value) : number,
      data: {stepper_target: "display", action: "focus->stepper#select change->stepper#typed " \
        "keydown.up->stepper#increment:prevent keydown.down->stepper#decrement:prevent"}
    }
    own[:name] = @name unless time?
    merge_attributes(own, @input)
  end

  def whole_numbers? = @step.to_i == @step
end
