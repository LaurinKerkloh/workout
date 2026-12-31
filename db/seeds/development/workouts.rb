def repeat(count, **values) = Array.new(count) { values }

def performance(exercise, sets, **attributes)
  {type: "performance", exercise_id: exercise.id, sets:, **attributes}
end

def full_body_a(bench_sets)
  [
    {type: "section", name: "Warm-up", items: [
      performance(exercises.band_pull_apart, repeat(2, reps: 15), rest_between_sets: 30, rest_after_seconds: 30),
      performance(exercises.goblet_squat, repeat(2, reps: 10, weight: 16), rest_between_sets: 60, rest_after_seconds: 90)
    ]},
    {type: "section", name: "Main", items: [
      performance(exercises.bench_press, bench_sets, rest_between_sets: 120, rest_after_seconds: 120),
      {type: "superset", rest_between_rounds: 90, rest_after_seconds: 120, items: [
        performance(exercises.pull_up, repeat(3, reps: 6)),
        performance(exercises.dip, repeat(3, reps: 8)),
        performance(exercises.hanging_knee_raise, repeat(2, reps: 12))
      ]},
      performance(exercises.bulgarian_split_squat, repeat(3, reps: 10, weight: 16), rest_between_sets: 90, rest_after_seconds: 90)
    ]},
    {type: "section", name: "Finisher", items: [
      performance(exercises.plank, repeat(2, seconds: 45), rest_between_sets: 60)
    ]}
  ]
end

last_bench = [{reps: 8, weight: 57.5}, {reps: 8, weight: 57.5}, {reps: 7, weight: 57.5}]
last_full_body_a = WorkoutBuilder.create!({name: "Full body A", scheduled_on: 3.days.ago.to_date, items: full_body_a(last_bench)}, user: users.laurin, status: :planned)
workouts.label last_full_body_a: complete_workout(last_full_body_a, started_at: 3.days.ago.change(hour: 18), minutes: 52,
  next_time: {exercises.bench_press => "Go to 60 kg. Pause at the bottom."})

lower_body = WorkoutBuilder.create!({name: "Lower body", scheduled_on: 5.days.ago.to_date, items: [
  {type: "section", name: "Warm-up", items: [
    performance(exercises.cat_cow, repeat(2, reps: 8), rest_after_seconds: 30)
  ]},
  {type: "section", name: "Main", items: [
    performance(exercises.back_squat, repeat(3, reps: 5, weight: 77.5), rest_between_sets: 150, rest_after_seconds: 150),
    performance(exercises.romanian_deadlift, repeat(3, reps: 8, weight: 60), rest_between_sets: 120, rest_after_seconds: 120),
    performance(exercises.reverse_lunge, repeat(3, reps: 10, weight: 12), rest_between_sets: 90, rest_after_seconds: 90),
    performance(exercises.leg_curl, repeat(4, reps: 12, weight: 35), rest_between_sets: 90, rest_after_seconds: 60)
  ]},
  {type: "section", name: "Finisher", items: [
    performance(exercises.calf_raise, repeat(3, reps: 15, weight: 40), rest_between_sets: 60)
  ]}
]}, user: users.laurin, status: :planned)
workouts.label lower_body: complete_workout(lower_body, started_at: 5.days.ago.change(hour: 18), minutes: 47, skip_last: 2,
  next_time: {exercises.back_squat => "Go up 2.5 kg."})

workouts.label full_body_a: WorkoutBuilder.create!({
  name: "Full body A", scheduled_on: Date.current, items: full_body_a(repeat(3, reps: 8, weight: 60))
}, user: users.laurin, status: :planned)

workouts.label upper_body_pull: WorkoutBuilder.create!({name: "Upper body pull", scheduled_on: 3.days.from_now.to_date, items: [
  {type: "section", name: "Main", items: [
    performance(exercises.lat_pulldown, repeat(4, reps: 10, weight: 50), rest_between_sets: 120, rest_after_seconds: 120),
    performance(exercises.barbell_row, repeat(4, reps: 8, weight: 55), rest_between_sets: 120, rest_after_seconds: 120),
    {type: "superset", rest_between_rounds: 60, items: [
      performance(exercises.face_pull, repeat(3, reps: 15, weight: 20)),
      performance(exercises.biceps_curl, repeat(3, reps: 12, weight: 12))
    ]},
    performance(exercises.single_arm_dumbbell_row, repeat(3, reps: 10, weight: 24), rest_between_sets: 90)
  ]}
]}, user: users.laurin, status: :planned)

full_body_b = WorkoutBuilder.create!({
  name: "Full body B",
  notes: "Built from your last 3 lower-body sessions. Squat goes up 2.5 kg, as your note asked.",
  items: [
    {type: "section", name: "Warm-up", items: [
      performance(exercises.cat_cow, repeat(2, reps: 8), rest_after_seconds: 30)
    ]},
    {type: "section", name: "Main", items: [
      performance(exercises.back_squat, repeat(3, reps: 5, weight: 80), rest_between_sets: 150, rest_after_seconds: 150),
      {type: "superset", rest_between_rounds: 90, items: [
        performance(exercises.romanian_deadlift, repeat(3, reps: 8, weight: 60)),
        performance(exercises.pallof_press, repeat(3, reps: 10, weight: 10))
      ]}
    ]}
  ]
}, user: users.laurin, status: :draft)
full_body_b.update!(created_at: 2.hours.ago)
workouts.label full_body_b: full_body_b

# Of another user: more recent than the same exercises above, so that it shows if it leaks
robins_push = WorkoutBuilder.create!({name: "Robin's push", scheduled_on: 1.day.ago.to_date, items: [
  performance(exercises.bench_press, repeat(3, reps: 5, weight: 100), rest_between_sets: 180, rest_after_seconds: 180),
  performance(exercises.dip, repeat(3, reps: 10, weight: 20), rest_between_sets: 120)
]}, user: users.robin, status: :planned)
workouts.label robins_last_push: complete_workout(robins_push, started_at: 1.day.ago.change(hour: 18), minutes: 35,
  next_time: {exercises.bench_press => "Go to 102.5 kg."})
workouts.label robins_push: robins_push.copy!
