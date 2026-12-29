class Workouts::FinishesController < ApplicationController
  include WorkoutInProgress

  def show
  end

  def create
    @workout.finish!(notes:)
    flash[:saved_draft] = "finish:#{@workout.id}"
    if params[:copy]
      redirect_to workout_path(@workout.copy!), notice: "#{@workout.name} is finished. This is the copy for next time.", status: :see_other
    else
      redirect_to root_path, notice: "#{@workout.name} is finished", status: :see_other
    end
  end

  private

  # {performance_id => text}
  def notes
    params.permit(next_time_notes: {}).to_h.fetch(:next_time_notes, {}).transform_values(&:to_s)
  end
end
