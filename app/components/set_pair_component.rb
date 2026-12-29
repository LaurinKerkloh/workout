# A unilateral set: one number, a line per side. Each side is a hash with reps:/seconds:, weight:, state:
# (:planned, :done or :skipped) and optionally href: and data: of the link. `state` :active or :current highlights the
# pair and its first planned side, or `side` (:left or :right) if given; a pair without planned sides shows as done or
# skipped by itself.
class SetPairComponent < ApplicationComponent
  STATES = %i[planned active current].freeze
  SIDE_STATES = %i[planned done skipped].freeze
  NAMES = {left: "Left", right: "Right"}.freeze

  Side = Data.define(:key, :state, :values, :href, :data, :up) do
    def letter = NAMES.fetch(key).first

    def name = NAMES.fetch(key)

    def done? = state == :done

    def skipped? = state == :skipped
  end

  def initialize(number:, left:, right:, state: :planned, side: nil, **html)
    raise ArgumentError, "unknown state #{state.inspect}" unless STATES.include?(state)

    @number = number
    @state = state
    @side = side
    @left = left
    @right = right
    @html = html
  end

  private

  def sides
    @sides ||= begin
      up = @side || {left: @left, right: @right}.find { |_, side| side.fetch(:state, :planned) == :planned }&.first
      {left: @left, right: @right}.map do |key, side|
        state = side.fetch(:state, :planned)
        raise ArgumentError, "unknown state #{state.inspect}" unless SIDE_STATES.include?(state)

        Side.new(key:, state:, values: side.slice(:reps, :seconds, :weight), href: side[:href], data: side[:data],
          up: @state != :planned && key == up)
      end
    end
  end

  def pair_state
    return :done if sides.any?(&:done?) && sides.none? { it.state == :planned }
    return :skipped if sides.all?(&:skipped?)

    @state
  end

  def attributes
    own = {class: class_names("wk-set wk-set--pair", "wk-set--#{pair_state}" => pair_state != :planned)}
    own[:aria] = {current: "step"} if %i[active current].include?(pair_state)
    merge_attributes(own, @html)
  end

  def side_classes(side)
    class_names("wk-set__line", "wk-set__line--skipped" => side.skipped?, "wk-set__line--up" => side.up)
  end

  def tick_classes(side)
    class_names("wk-tick", "wk-tick--done" => side.done?, "wk-tick--skipped" => side.skipped?,
      "wk-tick--active" => side.up && @state == :active)
  end
end
