class Items::SkipsController < ApplicationController
  include WorkoutInProgress

  def create
    @item.performance.skip_remaining!
    redirect_to workout_run_path(@workout), status: :see_other
  end

  private

  def set_workout
    @item = Item.performances.find(params[:item_id])
    @workout = @item.workout
  end
end
