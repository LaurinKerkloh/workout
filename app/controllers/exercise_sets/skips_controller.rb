class ExerciseSets::SkipsController < ApplicationController
  include WorkoutInProgress

  # A stale page must not throw away what was logged
  def create
    @set.skip! unless @set.done?
    redirect_to workout_run_path(@workout), status: :see_other
  end

  private

  def set_workout
    @set = ExerciseSet.find(params[:exercise_set_id])
    @workout = @set.workout
  end
end
