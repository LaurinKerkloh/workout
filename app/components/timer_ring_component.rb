# The ring and the big time of a timer. `controller` finds its time, total, arc and label targets in here.
class TimerRingComponent < ApplicationComponent
  # color :rest or :work
  def initialize(controller:, label:, left:, total:, color: :rest)
    @controller = controller
    @label = label
    @left = left
    @total = total
    @color = color
  end

  private

  def target(name) = {"#{@controller}-target": name}

  def offset
    @left.zero? ? 0 : (1 - @left.fdiv(@total)).round(4)
  end
end
