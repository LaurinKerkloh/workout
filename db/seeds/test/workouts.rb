last_full_body_a = WorkoutBuilder.create!({name: "Full body A", items: [
  {type: "performance", exercise_id: exercises.bench_press.id, rest_between_sets: 120, sets: [
    {reps: 8, weight: 57.5}, {reps: 8, weight: 57.5}, {reps: 7, weight: 57.5}
  ]},
  {type: "performance", exercise_id: exercises.plank.id, sets: [{seconds: 40}, {seconds: 45}]}
]}, user: users.laurin, status: :planned)
workouts.label last_full_body_a: complete_workout(last_full_body_a, started_at: 3.days.ago.change(hour: 18), minutes: 30, skip_last: 1,
  next_time: {exercises.bench_press => "Go to 60 kg."})

# Every shape there is: sections, an uneven superset, a unilateral and a timed exercise
workouts.label full_body_a: WorkoutBuilder.create!({name: "Full body A", scheduled_on: Date.current, items: [
  {type: "section", name: "Main", items: [
    {type: "performance", exercise_id: exercises.bench_press.id, rest_between_sets: 120, rest_after_seconds: 150,
     sets: [{reps: 8, weight: 60}, {reps: 8, weight: 60}]},
    {type: "superset", rest_between_rounds: 90, rest_after_seconds: 100, items: [
      {type: "performance", exercise_id: exercises.pull_up.id, rest_after_seconds: 15, sets: [{reps: 6}, {reps: 6}]},
      {type: "performance", exercise_id: exercises.dip.id, sets: [{reps: 8}]}
    ]},
    {type: "performance", exercise_id: exercises.bulgarian_split_squat.id, rest_between_sets: 80, rest_after_seconds: 70,
     sets: [{reps: 10, weight: 16}, {reps: 10, weight: 16}]}
  ]},
  {type: "section", name: "Finisher", items: [
    {type: "performance", exercise_id: exercises.plank.id, rest_between_sets: 60, sets: [{seconds: 45}]}
  ]}
]}, user: users.laurin, status: :planned)

workouts.label full_body_b: WorkoutBuilder.create!({name: "Full body B", notes: "Squat goes up 2.5 kg.", items: [
  {type: "performance", exercise_id: exercises.back_squat.id, rest_between_sets: 150, sets: [{reps: 5, weight: 80}]}
]}, user: users.laurin, status: :draft)

# Of another user: more recent and with the same exercises, so that it shows wherever a query forgets whose workouts it wants
workouts.label robins_last_push: complete_workout(
  WorkoutBuilder.create!({name: "Robin's push", items: [
    {type: "performance", exercise_id: exercises.bench_press.id, rest_between_sets: 90, sets: [{reps: 5, weight: 100}, {reps: 5, weight: 100}, {reps: 5, weight: 100}]},
    {type: "performance", exercise_id: exercises.dip.id, sets: [{reps: 20, weight: 30}]}
  ]}, user: users.robin, status: :planned),
  started_at: 1.day.ago.change(hour: 18), minutes: 40, next_time: {exercises.bench_press => "Robin wants 105 kg."}
)

workouts.label robins_push: WorkoutBuilder.create!({name: "Robin's push", scheduled_on: Date.current, items: [
  {type: "section", name: "Robin's main", items: [
    {type: "performance", exercise_id: exercises.bench_press.id, sets: [{reps: 5, weight: 102.5}, {reps: 5, weight: 102.5}]},
    {type: "performance", exercise_id: exercises.plank.id, sets: [{seconds: 90}]}
  ]}
]}, user: users.robin, status: :planned)

workouts.label robins_draft: WorkoutBuilder.create!({name: "Robin's legs", notes: "Robin's plan.", items: [
  {type: "performance", exercise_id: exercises.back_squat.id, sets: [{reps: 5, weight: 140}]}
]}, user: users.robin, status: :draft)
