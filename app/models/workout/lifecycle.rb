module Workout::Lifecycle
  def approve!
    transition do
      raise Workout::NotAllowed, "Only a draft can be approved" unless draft?

      update!(status: :planned)
    end
  end

  def start!
    transition do
      raise Workout::NotAllowed, "Only a planned workout can be started" unless planned? && !in_progress?
      raise Workout::NotAllowed, "Another workout is in progress" if Workout.in_progress.exists?

      update!(started_at: Time.current)
    end
  end

  # notes: {performance_id => next_time_notes}
  def finish!(notes: {})
    transition do
      raise Workout::NotAllowed, "Only a workout in progress can be finished" unless in_progress?

      save_next_time_notes(notes)
      all = sets
      ExerciseSet.where(id: all.select(&:planned?)).update_all(status: :skipped, updated_at: Time.current)
      update!(status: :completed, ended_at: all.filter_map(&:completed_at).max || Time.current)
      reset_tree
    end
  end

  # What was done becomes the new plan. Notes of the performances show up there as "last time" instead.
  def copy!
    WorkoutBuilder.copy!(self)
  end

  private

  def transition
    with_lock { yield }
    self
  end

  def save_next_time_notes(notes)
    by_id = performances.index_by(&:id)
    notes.each do |id, text|
      performance = by_id[id.to_i] or raise ActiveRecord::RecordNotFound, "No performance #{id} in this workout"
      performance.update!(next_time_notes: text)
    end
  end
end
