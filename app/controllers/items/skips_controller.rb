class Items::SkipsController < ApplicationController
  include WorkoutInProgress

  def create
    @item.performance.skip_remaining!
    redirect_to workout_run_path(@workout), status: :see_other
  end

  private

  def set_workout
    @item = authorize(policy_scope(Item).performances.find(params[:item_id]), :update?)
    @workout = @item.workout
  end
end
