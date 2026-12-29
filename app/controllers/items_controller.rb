class ItemsController < ApplicationController
  include PlanEditing

  TEXTS = {"Section" => %i[name], "Performance" => %i[notes next_time_notes]}.freeze

  # The menu sheet
  def show
    item.workout.ensure_editable!
  end

  # The sheet with the sets
  def edit
    item.workout.ensure_editable!
    return redirect_to(item_path(item)) unless item.performance?

    @set = item.sets.find { it.id == params[:set].to_i }
  end

  def update
    item.itemable.update!(params.expect(item: texts))
    plan_changed(item.workout, sheet: item.section? ? :close : :keep)
  end

  def destroy
    item.destroy!
    plan_changed(item.workout)
  end

  private

  def texts = TEXTS[item.itemable_type] || raise(ActiveRecord::RecordNotFound, "Nothing to write on a superset")
end
