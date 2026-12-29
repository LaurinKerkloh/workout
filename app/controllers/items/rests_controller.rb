class Items::RestsController < ApplicationController
  include PlanEditing

  def edit
    item.workout.ensure_editable!
  end

  def update
    item.update_rests!(params.expect(item: PlanHelper::RESTS.fetch(item.itemable_type)))
    plan_changed(item.workout, sheet: :keep)
  end
end
