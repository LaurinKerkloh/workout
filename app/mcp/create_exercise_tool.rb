class CreateExerciseTool < ExerciseTool
  MUSCLES = {type: "array", maxItems: 20, items: {type: "string", maxLength: 100}}.freeze

  tool_name "create_exercise"
  title "Add an exercise"
  description <<~TEXT
    Adds an exercise to the library, for a workout that needs one that isn't there. Unlike a workout it is no draft: it
    is there at once, for all users of the app, and you can't change or delete it. So call list_exercises first and check
    that it doesn't exist under another name. One exercise per variant that is loaded differently, e.g. "Bench press"
    and "Dumbbell bench press", but bodyweight, weighted and assisted pull-ups are all "Pull-up". Returns the exercise with the id for create_workout and update_workout.
  TEXT
  annotations(read_only_hint: false, destructive_hint: false, idempotent_hint: false, open_world_hint: false)
  input_schema(
    type: "object",
    properties: {
      name: {type: "string", maxLength: 100, description: "In the style of the library, e.g. \"Romanian deadlift\""},
      primary_muscles: {**MUSCLES, minItems: 1, description: "Muscle groups by name, as in list_exercises. An unknown one is an error that lists all."},
      secondary_muscles: {**MUSCLES, description: "Muscle groups that help. None of the primary ones."},
      laterality: {type: "string", enum: Exercise.lateralities.keys, description: "\"unilateral\" if left and right are done one after the other. Fixed once the exercise is used."},
      measure: {type: "string", enum: Exercise.measures.keys, description: "\"time\" for holds and carries. Fixed once the exercise is used."},
      weighted: {type: "boolean", description: "Whether sets usually have a weight in kg, false for bodyweight exercises"},
      assistable: {type: "boolean", default: false, description: "Whether a band or machine can take off weight, as for pull-ups. Needs weighted."},
      group: {type: "string", maxLength: 100, description: "Exercises that can replace each other, e.g. \"Horizontal press\". Use a group from list_exercises if one fits; an unknown name makes a new group."},
      focus: {type: "string", maxLength: 200, description: "What it trains in a few words"},
      about: {type: "string", maxLength: 5000, description: "How it's done, and what the weight means, e.g. per dumbbell"}
    },
    required: %w[name primary_muscles laterality measure weighted],
    additionalProperties: false
  )

  class << self
    private

    def run(arguments, user)
      input_schema.validate_arguments(arguments)
      exercise = Pundit.authorize(user, Exercise.new(attributes(**arguments)), :create?)
      exercise.save!
      serialize(exercise)
    end

    def attributes(primary_muscles:, secondary_muscles: [], group: nil, **rest)
      {
        **rest,
        group_name: group,
        primary_muscle_ids: muscle_ids(primary_muscles, "primary_muscles"),
        secondary_muscle_ids: muscle_ids(secondary_muscles, "secondary_muscles")
      }
    end

    def muscle_ids(names, argument) = names.map { named(MuscleGroup, it, argument).id }
  end
end
