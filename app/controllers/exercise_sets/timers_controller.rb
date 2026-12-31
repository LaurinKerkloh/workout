class ExerciseSets::TimersController < ApplicationController
  include WorkoutInProgress

  def show
    redirect_to workout_run_path(@workout) unless @set.planned? && @set.timed?
  end

  private

  def set_workout
    @set = authorize(policy_scope(ExerciseSet).find(params[:exercise_set_id]), :update?)
    @workout = @set.workout
  end
end
