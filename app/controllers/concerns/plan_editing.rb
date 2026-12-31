# For everything that changes a plan from the editor or one of its sheets. The answer is a set of Turbo Streams that
# morph the editor in place: it keeps its scroll position, and a sheet on top of it can stay open.
module PlanEditing
  extend ActiveSupport::Concern

  included do
    # All pages of these controllers are sheets, which only make sense on top of the editor
    before_action :redirect_to_plan, if: -> { request.get? && !turbo_frame_request? }
    helper_method :plan_path
  end

  private

  def plan_path(workout) = workout.draft? ? workout_path(workout, edit: 1) : workout_path(workout)

  # sheet: :close, :keep, :sets (shows the sets sheet for `item`) or :rows (updates only the rows in it)
  def plan_changed(workout, sheet: :close, item: nil, set: nil, added: nil)
    respond_to do |format|
      format.turbo_stream do
        next head :no_content if workout.completed?

        @workout = policy_scope(Workout).with_tree.find(workout.id)
        Performance.preload_last(@workout.performances)
        item = @workout.items.find { it.id == item.id } if item
        render "workouts/plan_changed", locals: {sheet:, item:, set:, added:}
      end
      format.html { redirect_to plan_path(workout), status: :see_other }
    end
  end

  # nil for the top level
  def find_parent(workout)
    id = params.permit(:parent_id)[:parent_id]
    workout.items.find(id) if id.present?
  end

  def redirect_to_plan = redirect_to(plan_path(sheet_workout))

  def sheet_workout = item.workout

  def item
    @item ||= authorize(policy_scope(Workout).tree_item(params[:item_id] || params[:id]), :update?)
  end
end
