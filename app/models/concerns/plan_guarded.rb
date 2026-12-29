# For the parts of a workout's plan: they can't change once the workout is completed.
module PlanGuarded
  extend ActiveSupport::Concern

  included do
    before_update :ensure_workout_editable
  end

  private

  def ensure_workout_editable
    workout.ensure_editable!
  end
end
