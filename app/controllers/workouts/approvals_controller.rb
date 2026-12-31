class Workouts::ApprovalsController < ApplicationController
  def create
    workout = authorize(policy_scope(Workout).find(params[:workout_id]), :update?)
    workout.approve!
    redirect_to workout, notice: "Approved as planned"
  end
end
