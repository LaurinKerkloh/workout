# For the screens used while training. Anything else about the workout happens on its own page.
module WorkoutInProgress
  extend ActiveSupport::Concern

  included do
    before_action :set_workout, :require_workout_in_progress
    # Going back must not show a set that is logged already
    before_action :no_store
  end

  private

  def set_workout
    @workout = authorize(policy_scope(Workout).with_tree.find(params[:workout_id]), :update?)
  end

  def require_workout_in_progress
    return if @workout.in_progress?

    flash.keep
    redirect_to workout_path(@workout), status: :see_other
  end
end
