module Workout::Doing
  SECONDS_PER_REP_SET = 40

  def next_step = sets.find(&:planned?)

  # The set before the next step, done or skipped: where going back leads
  def previous_step
    sets.take_while { !it.planned? }.last
  end

  def step_after(set)
    all = sets
    index = all.index(set)
    all.drop(index + 1).find(&:planned?) if index
  end

  # The rest between `set` and the next planned set. Also works before `set` is logged, then without started_at.
  def rest_after(set)
    return if set.skipped?

    all = sets
    finished = all.find { it == set }
    upcoming = all.find { it.planned? && it != set }
    Workout::Rest.between(finished, upcoming, started_at: set.completed_at) if finished && upcoming
  end

  # The one done last, which isn't always the last in doing order
  def last_logged_set
    sets.select(&:done?).max_by.with_index { |set, index| [set.completed_at, index] }
  end

  # The rest since the last logged set, also when it's over
  def current_rest = last_logged_set && rest_after(last_logged_set)

  # The rest to look forward to: after all sides, or after all exercises of a superset's round
  def rest_after_round(set)
    last = sets.select { it.planned? && it.number == set.number && it.item.block == set.item.block }.last
    following = last && step_after(last)
    Workout::Rest.between(last, following) if following
  end

  # What's trained as one: exercises and supersets, without the sections around them
  def blocks
    top_level_items.flat_map { it.section? ? it.children : [it] }
  end

  # Seconds until the last logged set, which is what the finished workout will show
  def logged_duration = (logged_until - started_at).to_i

  # Rough, in seconds
  def estimated_duration
    all = sets
    all.sum { it.seconds || SECONDS_PER_REP_SET } +
      all.each_cons(2).sum { |set, following| Workout::Rest.between(set, following)&.seconds || 0 }
  end

  private

  def logged_until = last_logged_set&.completed_at || Time.current
end
