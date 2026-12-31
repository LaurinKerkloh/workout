# The library is shared by everybody who is signed in. That only unused exercises can be deleted is up to the model.
class ExercisePolicy < ApplicationPolicy
  def index? = true

  def show? = true

  def create? = true

  def update? = true

  def destroy? = true

  class Scope < Scope
    def resolve = scope.all
  end
end
