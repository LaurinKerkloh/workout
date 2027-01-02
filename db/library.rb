# The exercise library every installation starts with. Safe to run again: it only adds what's missing
# and never touches records that exist, since they may have been edited in the app.

["Chest", "Front delts", "Side delts", "Rear delts", "Triceps", "Biceps", "Forearms", "Lats", "Upper back",
  "Lower back", "Abs", "Obliques", "Glutes", "Quads", "Hamstrings", "Calves"].each do |name|
  MuscleGroup.find_or_create_by!(name:)
end

library = {
  "Horizontal press" => [
    {name: "Bench press", primary: ["Chest"], secondary: ["Triceps", "Front delts"], about: "Lower the bar to the lower chest, press up and slightly back."},
    {name: "Dumbbell bench press", primary: ["Chest"], secondary: ["Triceps", "Front delts"], about: "Press with a dumbbell in each hand. The weight is per dumbbell."},
    {name: "Incline bench press", primary: ["Chest", "Front delts"], secondary: ["Triceps"], about: "Bench at about 30°, bar to the upper chest."},
    {name: "Weighted push-up", primary: ["Chest"], secondary: ["Triceps", "Front delts", "Abs"], about: "Push-up with a plate or vest. The weight is the extra load."},
    {name: "Dip", assistable: true, primary: ["Chest", "Triceps"], secondary: ["Front delts"], about: "Shoulders down, lower until the upper arms are parallel to the floor."}
  ],
  "Vertical press" => [
    {name: "Overhead press", primary: ["Front delts"], secondary: ["Triceps", "Side delts"], about: "Press the bar from the shoulders overhead, ribs down."},
    {name: "Dumbbell shoulder press", primary: ["Front delts"], secondary: ["Triceps", "Side delts"], about: "Seated or standing. The weight is per dumbbell."}
  ],
  "Vertical pull" => [
    {name: "Pull-up", assistable: true, primary: ["Lats"], secondary: ["Biceps", "Upper back"], about: "From a dead hang until the chin is over the bar."},
    {name: "Chin-up", assistable: true, primary: ["Lats", "Biceps"], secondary: ["Upper back"], about: "Pull-up with an underhand grip."},
    {name: "Lat pulldown", primary: ["Lats"], secondary: ["Biceps", "Upper back"], about: "Pull the bar to the upper chest."}
  ],
  "Horizontal pull" => [
    {name: "Barbell row", primary: ["Upper back", "Lats"], secondary: ["Biceps", "Lower back"], about: "Hinge forward, pull the bar to the lower ribs."},
    {name: "Seated cable row", primary: ["Upper back"], secondary: ["Lats", "Biceps"], about: "Sit tall, pull the handle to the stomach."},
    {name: "Single-arm dumbbell row", laterality: "unilateral", primary: ["Lats"], secondary: ["Upper back", "Biceps"], about: "One hand on the bench, pull the elbow to the hip."}
  ],
  "Rear delts" => [
    {name: "Band pull-apart", weighted: false, primary: ["Rear delts"], secondary: ["Upper back"], about: "Straight arms, pull the band apart to the chest."},
    {name: "Face pull", primary: ["Rear delts"], secondary: ["Upper back"], about: "Pull the rope to the forehead, thumbs back."}
  ],
  "Arms and shoulders" => [
    {name: "Lateral raise", primary: ["Side delts"], secondary: ["Front delts"], about: "Raise the dumbbells to shoulder height."},
    {name: "Biceps curl", primary: ["Biceps"], secondary: ["Forearms"], about: "Elbows at the sides, no swing."},
    {name: "Triceps pushdown", primary: ["Triceps"], about: "Elbows at the sides, press the cable down."}
  ],
  "Squat" => [
    {name: "Back squat", primary: ["Quads", "Glutes"], secondary: ["Hamstrings", "Lower back"], about: "Bar on the upper back, squat to at least parallel."},
    {name: "Goblet squat", primary: ["Quads"], secondary: ["Glutes", "Abs"], about: "Hold a dumbbell or kettlebell in front of the chest."},
    {name: "Leg press", primary: ["Quads"], secondary: ["Glutes"], about: "Lower back stays on the pad."}
  ],
  "Single leg" => [
    {name: "Bulgarian split squat", laterality: "unilateral", primary: ["Quads", "Glutes"], secondary: ["Hamstrings"], about: "Rear foot on a bench. The weight is the total you hold."},
    {name: "Reverse lunge", laterality: "unilateral", primary: ["Quads", "Glutes"], secondary: ["Hamstrings"], about: "Step back, both knees to 90°."}
  ],
  "Hinge" => [
    {name: "Deadlift", primary: ["Glutes", "Hamstrings"], secondary: ["Lower back", "Upper back", "Forearms"], about: "From the floor, bar close to the legs."},
    {name: "Romanian deadlift", primary: ["Hamstrings"], secondary: ["Glutes", "Lower back"], about: "Push the hips back, soft knees, bar along the thighs."},
    {name: "Hip thrust", primary: ["Glutes"], secondary: ["Hamstrings"], about: "Upper back on a bench, drive the hips up."}
  ],
  "Leg isolation" => [
    {name: "Leg curl", primary: ["Hamstrings"], about: "Curl the pad towards the glutes, lower slowly."},
    {name: "Calf raise", primary: ["Calves"], about: "Full stretch at the bottom, pause at the top."}
  ],
  "Core" => [
    {name: "Hanging knee raise", weighted: false, primary: ["Abs"], secondary: ["Obliques", "Forearms"], about: "Hang from the bar, curl the knees to the chest."},
    {name: "Plank", measure: "time", weighted: false, primary: ["Abs"], secondary: ["Obliques"], about: "Forearms on the floor, straight line from head to heels."},
    {name: "Side plank", laterality: "unilateral", measure: "time", weighted: false, primary: ["Obliques"], secondary: ["Abs"], about: "On one forearm, hips up."},
    {name: "Pallof press", laterality: "unilateral", primary: ["Obliques"], secondary: ["Abs"], focus: "Core", about: "Press the cable away from the chest and don't let it turn you."}
  ],
  "Mobility" => [
    {name: "Cat-cow", weighted: false, primary: ["Lower back"], secondary: ["Abs"], focus: "Spine", about: "On all fours, alternate between a round and an arched back."}
  ]
}

Exercise.transaction do
  muscle_groups = MuscleGroup.all.index_by(&:name)

  library.each do |group_name, exercises|
    missing = exercises.reject { Exercise.exists?(name: it[:name]) }
    next if missing.empty?

    group = ExerciseGroup.find_or_create_by!(name: group_name)
    missing.each do |attributes|
      exercise = group.exercises.create!(attributes.except(:primary, :secondary))
      %i[primary secondary].each do |role|
        attributes.fetch(role, []).each { exercise.exercise_muscles.create!(muscle_group: muscle_groups.fetch(it), role:) }
      end
    end
  end
end
