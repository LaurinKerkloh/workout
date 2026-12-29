class Workouts::ApprovalsController < ApplicationController
  def create
    workout = Workout.find(params[:workout_id])
    workout.approve!
    redirect_to workout, notice: "Approved as planned"
  end
end
