# Logs a planned workout as if it was done back then: sets spread evenly over the time, the last ones skipped.
# next_time: {exercise => note}
def complete_workout(workout, started_at:, minutes:, skip_last: 0, next_time: {})
  sets = workout.sets
  step = minutes.minutes / (sets.size - skip_last)

  sets.each.with_index(1) do |set, index|
    if index > sets.size - skip_last
      set.update!(status: :skipped)
    else
      set.update!(status: :done, completed_at: started_at + (step * index))
    end
  end
  workout.performances.each { it.update!(next_time_notes: next_time[it.exercise]) if next_time.key?(it.exercise) }
  workout.update!(status: :completed, started_at:, ended_at: started_at + minutes.minutes)
  workout
end
