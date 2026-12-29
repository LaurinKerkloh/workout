class Items::SwapsController < ApplicationController
  include PlanEditing

  def show
    item.workout.ensure_editable!
    @options = performance.swap_options
  end

  def update
    performance.swap_exercise!(performance.exercise.variants.find(params.expect(:exercise_id)))
    plan_changed(item.workout, sheet: :sets, item:)
  end

  private

  def performance = item.performance || raise(ActiveRecord::RecordNotFound, "Only exercises can be swapped")
end
