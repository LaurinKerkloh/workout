# What is inside a workout belongs to the workout's user. Adding something to a workout changes the workout, so that
# is up to its policy.
class WorkoutPartPolicy < ApplicationPolicy
  delegate :show?, :update?, to: :workout_policy

  # Taking out a part is a change of the workout, too
  def destroy? = update?

  private

  def workout_policy = WorkoutPolicy.new(user, record.workout)
end
