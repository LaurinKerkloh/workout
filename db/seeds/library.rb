# Names the records of db/library.rb, e.g. exercises.bench_press and muscle_groups.chest
{exercises => Exercise, exercise_groups => ExerciseGroup, muscle_groups => MuscleGroup}.each do |stored, model|
  model.find_each { stored.label it.name.parameterize.underscore.to_sym => it }
end
