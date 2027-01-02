# JSON schema of the input WorkoutBuilder takes. WorkoutBuilder does the checking, this tells clients what to send.
module WorkoutSchema
  REST = {type: "integer", minimum: Item::REST_RANGE.min, maximum: Item::REST_RANGE.max, default: 0}.freeze
  REST_AFTER = REST.merge(description: "Seconds of rest after this item, before the next one").freeze

  PROPERTIES = {
    name: {type: "string", minLength: 1, maxLength: 100, description: "Short name, e.g. \"Full body B\""},
    notes: {
      type: %w[string null], maxLength: 5000,
      description: "One-line rationale: what the plan is based on and what changes. Shown to the person above the draft."
    },
    scheduled_on: {type: %w[string null], format: "date", description: "Day the workout is planned for, YYYY-MM-DD"},
    items: {
      type: "array", maxItems: Workout::MAX_ITEMS,
      description: "The workout in order. At most #{Workout::MAX_ITEMS} items including nested ones.",
      items: {anyOf: [{"$ref": "#/$defs/section"}, {"$ref": "#/$defs/superset"}, {"$ref": "#/$defs/performance"}]}
    }
  }.freeze

  DEFS = {
    section: {
      type: "object",
      description: "A named part of the workout such as \"Warm-up\" or \"Main\". Only at the top level.",
      properties: {
        type: {type: "string", const: "section"},
        name: {type: "string", minLength: 1, maxLength: 100},
        rest_after_seconds: REST_AFTER,
        items: {type: "array", items: {anyOf: [{"$ref": "#/$defs/superset"}, {"$ref": "#/$defs/performance"}]}}
      },
      required: %w[type name items]
    },
    superset: {
      type: "object",
      description: "Exercises done in alternation, one set of each per round. At the top level or in a section.",
      properties: {
        type: {type: "string", const: "superset"},
        rest_between_rounds: REST.merge(description: "Seconds of rest after each round, usually 60 to 120"),
        rest_after_seconds: REST_AFTER,
        items: {type: "array", description: "Two or more exercises", items: {"$ref": "#/$defs/performance"}}
      },
      required: %w[type items]
    },
    performance: {
      type: "object",
      description: "One exercise with its sets",
      properties: {
        type: {type: "string", const: "performance"},
        exercise_id: {type: "integer", description: "ID from list_exercises"},
        rest_between_sets: REST.merge(description: "Seconds of rest between sets, usually 60 to 180. Unused in a superset."),
        rest_after_seconds: REST_AFTER.merge(description: "Seconds of rest before the next item; in a superset, before the next exercise of the round"),
        notes: {type: %w[string null], maxLength: 5000, description: "Cue or remark for this exercise"},
        sets: {
          type: "array", minItems: 1, maxItems: ExerciseSet::MAX_PER_PERFORMANCE * 2,
          description: "One entry per set, at most #{ExerciseSet::MAX_PER_PERFORMANCE} sets",
          items: {"$ref": "#/$defs/set"}
        }
      },
      required: %w[type exercise_id sets]
    },
    set: {
      type: "object",
      description: "Target of one set: reps for exercises with measure \"reps\", seconds for measure \"time\", never both",
      properties: {
        reps: {type: "integer", minimum: 0, maximum: 1000},
        seconds: {type: "integer", minimum: 0, maximum: 36_000},
        weight: {
          type: "number", minimum: -2000, maximum: 2000,
          description: "kg, up to two decimals. Leave out for bodyweight. Negative for assistance by a band or machine, " \
            "only for exercises that are assistable: -27 takes off 27 kg."
        },
        side: {
          type: "string", enum: %w[both left right],
          description: "Leave out: a set of a unilateral exercise then becomes a left and a right one. Only for different " \
            "targets per side: send a \"left\" entry followed by a \"right\" one. Bilateral exercises only have \"both\"."
        }
      }
    }
  }.freeze

  EXAMPLE = {
    name: "Full body B", notes: "Built from last Friday: squat goes up 2.5 kg.", scheduled_on: "2026-12-16", items: [
      {type: "section", name: "Main", items: [
        {type: "performance", exercise_id: 1, rest_between_sets: 150, rest_after_seconds: 150, sets: [{reps: 5, weight: 80}, {reps: 5, weight: 80}]},
        {type: "superset", rest_between_rounds: 90, items: [
          {type: "performance", exercise_id: 2, sets: [{reps: 8}, {reps: 8}]},
          {type: "performance", exercise_id: 3, sets: [{seconds: 45}, {seconds: 45}]}
        ]}
      ]}
    ]
  }.to_json.freeze
end
