class Workouts::CopiesController < ApplicationController
  def create
    redirect_to Workout.find(params[:workout_id]).copy!, notice: "Copied as a new workout"
  end
end
