class ListExercisesTool < ExerciseTool
  MAX_EXERCISES = 200

  tool_name "list_exercises"
  title "List exercises"
  description <<~TEXT
    The exercise library. Call it before create_workout or update_workout: their exercise_id must come from here.
    All users of the app share it, including its notes. Without filters it returns the whole library; filters are combined.

    laterality: "unilateral" exercises are done left and right, one planned set covers both sides.
    measure: "reps" exercises need reps in every set, "time" exercises need seconds.
    weighted: whether sets usually have a weight in kg. `about` says what the weight means, e.g. per dumbbell.
    assistable: whether sets can have a negative weight, the assistance by a band or machine.
  TEXT
  annotations(**READ_ONLY)
  input_schema(
    type: "object",
    properties: {
      name: {type: "string", maxLength: 100, description: "Part of the exercise's name, e.g. \"press\""},
      muscle: {type: "string", maxLength: 100, description: "Muscle group the exercise trains as primary or secondary, e.g. \"Chest\""},
      group: {type: "string", maxLength: 100, description: "Exercise group, e.g. \"Horizontal press\". Exercises of a group can replace each other."}
    },
    additionalProperties: false
  )

  class << self
    private

    def run(arguments, user)
      input_schema.validate_arguments(arguments)
      exercises = search(Pundit.policy_scope!(user, Exercise), **arguments)
        .preload(:exercise_group, exercise_muscles: :muscle_group).order(:name).load

      {total: exercises.size, exercises: exercises.first(MAX_EXERCISES).map { serialize(it) }}
    end

    def search(scope, name: nil, muscle: nil, group: nil)
      scope = scope.name_contains(name) if name.present?
      scope = scope.where(id: named(MuscleGroup, muscle, "muscle").exercise_muscles.select(:exercise_id)) if muscle.present?
      scope = scope.where(exercise_group: named(ExerciseGroup, group, "group")) if group.present?
      scope
    end
  end
end
