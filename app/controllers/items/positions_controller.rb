class Items::PositionsController < ApplicationController
  include PlanEditing

  def update
    parent = find_parent(item.workout)
    item.move_to!(parent:, position: params[:position].to_s)
    plan_changed(item.workout)
  end
end
