# A labelled form control: a text-like `type`, :textarea, :select (with options) or :checkbox. A block replaces the
# control and has to use `id`. `input` holds extra attributes for the control.
class FieldComponent < ApplicationComponent
  # options: anything options_for_select takes. accent: the "Next time" label style.
  def initialize(label:, name:, value: nil, type: :text, options: nil, include_blank: nil, id: nil, hint: nil,
    error: nil, accent: false, input: {}, **html)
    @label = label
    @name = name
    @value = value
    @type = type.to_sym
    @options = options
    @include_blank = include_blank
    @id = id || name.to_s.parameterize(separator: "_")
    @hint = hint
    @error = Array(error).to_sentence.presence
    @accent = accent
    @input = input
    @html = html
  end

  private

  def attributes
    merge_attributes({class: class_names("wk-field", "wk-field--checkbox" => checkbox?)}, @html)
  end

  def checkbox? = @type == :checkbox

  def label_classes
    return "label" if checkbox?

    @accent ? "wk-field__label wk-field__label--accent" : "wk-field__label wk-caption"
  end

  def input_attributes
    described_by = [("#{@id}_hint" if @hint), ("#{@id}_error" if @error)].compact.join(" ").presence
    merge_attributes({id: @id, class: ("wk-input" unless checkbox?),
      aria: {describedby: described_by, invalid: (true if @error)}}, @input)
  end

  def control
    case @type
    when :textarea then text_area_tag(@name, @value, rows: 2, **input_attributes)
    when :select then select_tag(@name, options_for_select(@options, @value), include_blank: @include_blank, **input_attributes)
    when :checkbox
      safe_join([hidden_field_tag(@name, "0", id: nil, autocomplete: "off"),
        check_box_tag(@name, "1", @value.present?, **input_attributes, class: "wk-checkbox")])
    else text_field_tag(@name, @value, type: @type, **input_attributes)
    end
  end
end
