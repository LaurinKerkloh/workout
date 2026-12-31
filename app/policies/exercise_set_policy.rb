class ExerciseSetPolicy < WorkoutPartPolicy
  class Scope < Scope
    def resolve = scope.where(performance: Performance.where(id: Item.performances.where(workout: user.workouts).select(:itemable_id)))
  end
end
