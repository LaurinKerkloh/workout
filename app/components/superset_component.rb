# The block holds the superset's cards. `rest` takes RestChipComponent's arguments; `rest_text` is the read-only form.
class SupersetComponent < ApplicationComponent
  renders_one :handle
  renders_one :rest, RestChipComponent
  renders_one :menu

  def initialize(letter:, rounds:, href: nil, rest_text: nil, active: false, **html)
    @letter = letter
    @rounds = rounds
    @href = href
    @rest_text = rest_text
    @active = active
    @html = html
  end

  private

  def attributes
    merge_attributes({class: class_names("wk-superset", "wk-superset--active" => @active)}, @html)
  end

  def title
    "Superset #{@letter} · #{@rounds} #{"round".pluralize(@rounds)}"
  end
end
