class WorkoutHistoryTool < ApplicationTool
  tool_name "workout_history"
  title "Workout history"
  description <<~TEXT
    Completed workouts, newest first, with notes and what was done. Read it before planning.

    Each exercise lists its sets with the reps, seconds and weight (kg) that were done. Sets with status "skipped"
    were not done and show the plan instead. `next_time_notes` is what the person wants to change next time.
    A negative weight is assistance by a band or machine, so -20 is harder than -27.
    `superset_slot` such as "A2" means second exercise of superset A.

    Filter by date, or by exercise_id to follow the progress of one exercise. get_workout returns a single workout
    with its sections and rests.
  TEXT
  annotations(**READ_ONLY)
  input_schema(
    type: "object",
    properties: {
      from: {type: "string", format: "date", description: "First day, YYYY-MM-DD"},
      to: {type: "string", format: "date", description: "Last day (included), YYYY-MM-DD"},
      exercise_id: {type: "integer", description: "Only workouts with this exercise, an ID from list_exercises"},
      limit: {
        type: "integer", minimum: 1, maximum: WorkoutSearch::MAX_LIMIT, default: WorkoutSearch::DEFAULT_LIMIT,
        description: "Maximum number of workouts"
      }
    },
    additionalProperties: false
  )

  class << self
    private

    def run(arguments, user)
      input_schema.validate_arguments(arguments)
      workouts = WorkoutSearch.new(Pundit.policy_scope!(user, Workout), status: "completed", **arguments).workouts.with_tree

      {workouts: workouts.map { WorkoutBuilder.log(it).except("status") }}
    end
  end
end
