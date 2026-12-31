class ItemPolicy < WorkoutPartPolicy
  class Scope < Scope
    def resolve = scope.where(workout: user.workouts)
  end
end
