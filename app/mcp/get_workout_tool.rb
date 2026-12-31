class GetWorkoutTool < ApplicationTool
  tool_name "get_workout"
  title "Get workout"
  description <<~TEXT
    One workout of any status (draft, planned or completed) with its full tree of sections, supersets, exercises
    and sets, in the format create_workout and update_workout take. IDs come from workout_history and create_workout.
  TEXT
  annotations(**READ_ONLY)
  input_schema(
    type: "object",
    properties: {id: {type: "integer", description: "The workout's ID"}},
    required: %w[id],
    additionalProperties: false
  )

  class << self
    private

    def run(arguments, user)
      input_schema.validate_arguments(arguments)
      WorkoutBuilder.serialize(find_workout(arguments[:id], user, :show?))
    end
  end
end
