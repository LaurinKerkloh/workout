class WorkoutPolicy < ApplicationPolicy
  def index? = true

  def show? = own?

  def create? = true

  def update? = own?

  def destroy? = own?

  class Scope < Scope
    def resolve = scope.where(user:)
  end

  private

  def own? = record.user_id == user.id
end
