module Workout::Doing
  SECONDS_PER_REP_SET = 40

  def next_step = sets.find(&:planned?)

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

  # Rough, in seconds
  def estimated_duration
    all = sets
    all.sum { it.seconds || SECONDS_PER_REP_SET } +
      all.each_cons(2).sum { |set, following| Workout::Rest.between(set, following)&.seconds || 0 }
  end
end
