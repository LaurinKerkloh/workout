class Workouts::RunsController < ApplicationController
  include WorkoutInProgress

  skip_before_action :require_workout_in_progress, only: :create

  def show
    @set = @workout.next_step
    return if @set

    flash.keep
    redirect_to workout_finish_path(@workout)
  end

  def create
    @workout.start! unless @workout.in_progress?
    redirect_to workout_run_path(@workout), status: :see_other
  end
end
