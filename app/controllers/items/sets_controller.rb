class Items::SetsController < ApplicationController
  include PlanEditing

  def create
    set = performance.add_set!.first
    plan_changed(item.workout, sheet: params[:sheet] ? :sets : :keep, item:, set:)
  end

  # Applies one set's targets to all
  def update
    set = performance.exercise_sets.find(params.expect(:set_id))
    performance.apply_to_all!(set)
    plan_changed(item.workout, sheet: :sets, item:, set:)
  end

  private

  def performance = item.performance || raise(ActiveRecord::RecordNotFound, "Only exercises have sets")
end
