class ExerciseSets::LogsController < ApplicationController
  include WorkoutInProgress

  def new
  end

  # A stale page must not change what was logged
  def create
    @set.log!(**values) unless @set.done?
    rest = @workout.current_rest
    redirect_to (rest && !rest.over?) ? workout_rest_path(@workout) : workout_run_path(@workout), status: :see_other
  end

  # Corrects the values. The rest goes on.
  def update
    @set.log!(**values)
    redirect_to (params[:from] == "rest") ? workout_rest_path(@workout) : workout_run_path(@workout), status: :see_other
  end

  def destroy
    @set.undo!
    redirect_to workout_run_path(@workout), status: :see_other
  end

  private

  def set_workout
    @set = authorize(policy_scope(ExerciseSet).find(params[:exercise_set_id]), :update?)
    @workout = @set.workout
  end

  def values
    params.permit(:reps, :seconds, :weight).to_h.symbolize_keys.merge(remaining: params[:remaining] == "1")
  end
end
