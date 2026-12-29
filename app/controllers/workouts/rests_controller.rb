class Workouts::RestsController < ApplicationController
  include WorkoutInProgress

  # Also shows a rest that is over: only the timer knows if it was extended, and it moves on by itself
  def show
    @rest = @workout.current_rest
    redirect_to workout_run_path(@workout) unless @rest
  end
end
