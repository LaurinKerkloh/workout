class UpdateWorkoutTool < ApplicationTool
  tool_name "update_workout"
  title "Change a draft"
  description <<~TEXT
    Changes a draft. Planned and completed workouts can't be changed: create a new draft instead.
    Only the fields you send change. `items` replaces the whole tree, so to change a part, take the items from
    get_workout, edit them and send all of them back; the ids, numbers and statuses in there are ignored.
    Keep the rationale in notes up to date. Returns the changed workout.
  TEXT
  annotations(read_only_hint: false, destructive_hint: true, idempotent_hint: true, open_world_hint: false)
  input_schema(
    type: "object",
    properties: {id: {type: "integer", description: "The draft's ID"}, **WorkoutSchema::PROPERTIES},
    required: %w[id],
    "$defs": WorkoutSchema::DEFS
  )

  class << self
    private

    def run(arguments, user)
      draft = find_workout(arguments[:id], user, :update?)
      WorkoutBuilder.serialize(WorkoutBuilder.replace_draft!(draft, arguments))
    end
  end
end
