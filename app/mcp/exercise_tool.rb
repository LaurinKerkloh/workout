# What the tools for the exercise library share. Clients see muscles and groups by name, not by ID.
class ExerciseTool < ApplicationTool
  class << self
    private

    def named(model, name, argument)
      records = model.order(:name).to_a
      records.find { it.name.casecmp?(name.squish) } ||
        fail_with("#{argument}: unknown, use one of #{records.map(&:name).join(", ")}")
    end

    def serialize(exercise)
      {
        **exercise.slice(:id, :name).symbolize_keys,
        group: exercise.group_name,
        primary_muscles: exercise.primary_muscles.map(&:name),
        secondary_muscles: exercise.secondary_muscles.map(&:name),
        **exercise.slice(:laterality, :measure, :weighted, :assistable, :focus, :about, :notes).symbolize_keys
      }.compact
    end
  end
end
