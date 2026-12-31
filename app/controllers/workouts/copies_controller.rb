class Workouts::CopiesController < ApplicationController
  def create
    workout = authorize(policy_scope(Workout).find(params[:workout_id]), :show?)
    redirect_to workout.copy!, notice: "Copied as a new workout"
  end
end
