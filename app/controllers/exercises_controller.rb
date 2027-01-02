class ExercisesController < ApplicationController
  before_action :set_exercise, only: %i[edit update destroy]
  skip_after_action :verify_policy_scoped, only: %i[new create]

  def index
    authorize Exercise
    @exercises = policy_scope(Exercise).for_library.name_contains(params[:name].to_s.squish)
  end

  def new
    @exercise = authorize(Exercise.new)
  end

  def create
    @exercise = authorize(Exercise.new(exercise_params))
    save_and_return_to_library
  end

  def edit
  end

  def update
    @exercise.assign_attributes(exercise_params)
    save_and_return_to_library
  end

  def destroy
    if @exercise.destroy
      redirect_to exercises_path, notice: "#{@exercise.name} deleted", status: :see_other
    else
      redirect_to edit_exercise_path(@exercise), alert: "#{@exercise.name} is used in a workout, so it can't be deleted", status: :see_other
    end
  end

  private

  def set_exercise
    @exercise = authorize(policy_scope(Exercise).find(params[:id]))
  end

  def exercise_params
    params.expect(exercise: [:name, :about, :focus, :notes, :laterality, :measure, :weighted, :assistable, :group_name,
      primary_muscle_ids: [], secondary_muscle_ids: []])
  end

  def save_and_return_to_library
    if @exercise.save
      redirect_to exercises_path, notice: "#{@exercise.name} saved", status: :see_other
    else
      render @exercise.new_record? ? :new : :edit, status: :unprocessable_content
    end
  end
end
