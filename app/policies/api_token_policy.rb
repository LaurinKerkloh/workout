class ApiTokenPolicy < ApplicationPolicy
  def create? = true

  def destroy? = record.user_id == user.id

  class Scope < Scope
    def resolve = scope.where(user:)
  end
end
