# Counts down to `ends_at` in the browser (rest_timer_controller.js). `key` identifies the rest, e.g. the logged set's
# id: with it an adjusted end survives a reload.
class RestTimerComponent < ApplicationComponent
  STEP = 15

  def initialize(label:, seconds:, ends_at:, key: nil, **html)
    @label = label
    @seconds = seconds
    @ends_at = ends_at
    @key = key
    @html = html
  end

  private

  def attributes
    merge_attributes({class: "wk-resttimer", data: {
      controller: "rest-timer",
      rest_timer_ends_at_value: (@ends_at.to_f * 1000).round,
      rest_timer_now_value: (Time.current.to_f * 1000).round,
      rest_timer_seconds_value: @seconds,
      rest_timer_key_value: @key
    }}, @html)
  end

  def left
    @left ||= (@ends_at - Time.current).ceil.clamp(0, @seconds)
  end

  def offset
    left.zero? ? 0 : (1 - left.fdiv(@seconds)).round(4)
  end
end
