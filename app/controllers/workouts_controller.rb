class WorkoutsController < ApplicationController
  before_action :set_workout, only: %i[edit update destroy]
  skip_after_action :verify_policy_scoped, only: :create

  def index
    authorize Workout
    @overview = Workout::Overview.new(policy_scope(Workout), page: params[:page])
  end

  def show
    @workout = authorize(policy_scope(Workout).with_tree.find(params[:id]))
    Performance.preload_last(@workout.performances) unless @workout.completed?
    render screen
  end

  def create
    authorize Workout
    redirect_to current_user.workouts.plan!
  end

  # The menu sheet
  def edit
    redirect_to @workout unless turbo_frame_request?
  end

  def update
    @workout.update!(params.expect(workout: %i[name notes scheduled_on]))
    redirect_back_or_to @workout, status: :see_other
  end

  def destroy
    @workout.destroy!
    redirect_to root_path, notice: "#{@workout.name} deleted", status: :see_other
  end

  private

  def set_workout
    @workout = authorize(policy_scope(Workout).find(params[:id]))
  end

  def screen
    return :log if @workout.completed?

    (@workout.draft? && !params[:edit]) ? :review : :editor
  end
end
