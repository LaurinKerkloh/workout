# One set. :active is the screen's accent; :current marks the same set where the accent is already taken (under a
# NowCard). With `href` the whole row is a link. `meta` (or the block) is the text on the right.
class SetRowComponent < ApplicationComponent
  STATES = %i[planned active current done skipped].freeze

  def initialize(number:, reps: nil, seconds: nil, weight: nil, state: :planned, meta: nil, href: nil, **html)
    raise ArgumentError, "unknown state #{state.inspect}" unless STATES.include?(state)

    @number = number
    @values = {reps:, seconds:, weight:}
    @state = state
    @meta = meta
    @href = href
    @html = html
  end

  private

  def attributes
    own = {href: @href, class: class_names("wk-set", "wk-set--#{@state}" => @state != :planned)}
    own[:aria] = {current: "step"} if %i[active current].include?(@state)
    merge_attributes(own, @html)
  end
end
