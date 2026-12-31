class Workouts::ItemsController < ApplicationController
  include PlanEditing

  before_action :set_parent

  def new
    workout.ensure_editable!
    @exercises = policy_scope(Exercise).includes(:exercise_group, exercise_muscles: :muscle_group).order(:name) unless section?
  end

  def create
    added = case params[:type]
    when "section" then @workout.add_section!(params[:name].to_s)
    when "superset" then @workout.add_superset!(exercises(at_least: 2), parent: @parent)
    else @workout.add_exercises!(exercises, parent: @parent).first
    end
    plan_changed(@workout, added:)
  end

  private

  def workout
    @workout ||= authorize(policy_scope(Workout).with_tree.find(params[:workout_id]), :update?)
  end

  def set_parent
    @parent = find_parent(workout)
  end

  # In the order they were picked
  def exercises(at_least: 1)
    ids = params.permit(exercise_ids: []).fetch(:exercise_ids, []).uniq
    raise Workout::NotAllowed, "Pick at least #{at_least} #{"exercise".pluralize(at_least)}" if ids.size < at_least

    policy_scope(Exercise).find(ids)
  end

  def section? = params[:type] == "section"

  def sheet_workout = workout
end
