class Items::DissolutionsController < ApplicationController
  include PlanEditing

  def create
    item.dissolve!
    plan_changed(item.workout)
  end
end
