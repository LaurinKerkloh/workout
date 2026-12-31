class ExerciseSetsController < ApplicationController
  include PlanEditing

  before_action :set_exercise_set

  def update
    @set.update!(params.expect(exercise_set: %i[reps seconds weight]))
    plan_changed(@set.workout, sheet: :rows, item: @set.item, set: @set)
  end

  def destroy
    @set.destroy!
    plan_changed(@set.workout, sheet: :sets, item: @set.item)
  end

  private

  def set_exercise_set
    @set = authorize(policy_scope(ExerciseSet).find(params[:id]))
  end
end
