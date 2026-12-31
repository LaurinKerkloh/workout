class CreateWorkoutTool < ApplicationTool
  tool_name "create_workout"
  title "Draft a workout"
  description <<~TEXT
    Creates a workout with all its items in one call. It is always a draft, which the person reviews in the app.
    Call workout_history and list_exercises first, and put a one-line rationale into notes.

    Unknown keys and exercises are errors that name the path, e.g. "items[1].items[0].exercise_id: unknown exercise 99";
    nothing is saved then. Returns the created workout. Example (the exercise IDs are made up):
    #{WorkoutSchema::EXAMPLE}
  TEXT
  annotations(read_only_hint: false, destructive_hint: false, idempotent_hint: false, open_world_hint: false)
  input_schema(
    type: "object",
    properties: WorkoutSchema::PROPERTIES,
    required: %w[name items],
    "$defs": WorkoutSchema::DEFS
  )

  class << self
    private

    def run(arguments, user)
      Pundit.authorize(user, Workout, :create?)
      WorkoutBuilder.serialize(WorkoutBuilder.create!(arguments, user:, status: :draft))
    end
  end
end
