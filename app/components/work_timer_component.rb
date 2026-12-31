# Times a set in the browser (work_timer_controller.js): a countdown to get ready, then the set itself. At the end, or
# when it is stopped, it sends the seconds held to `url`.
class WorkTimerComponent < ApplicationComponent
  READY_SECONDS = 5

  def initialize(seconds:, url:, cancel_url:, **html)
    @seconds = seconds
    @url = url
    @cancel_url = cancel_url
    @html = html
  end

  private

  def attributes
    merge_attributes({class: "wk-worktimer", data: {
      controller: "work-timer", work_timer_seconds_value: @seconds, work_timer_ready_value: READY_SECONDS
    }}, @html)
  end
end
