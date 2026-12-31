class WorkoutsController < ApplicationController
  before_action :set_workout, only: %i[edit update destroy]

  def index
    @overview = Workout::Overview.new(current_user.workouts, page: params[:page])
  end

  def show
    @workout = Workout.with_tree.find(params[:id])
    Performance.preload_last(@workout.performances) unless @workout.completed?
    render screen
  end

  def create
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
    @workout = Workout.find(params[:id])
  end

  def screen
    return :log if @workout.completed?

    (@workout.draft? && !params[:edit]) ? :review : :editor
  end
end
