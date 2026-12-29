module ExercisesHelper
  # "Chest · Triceps, Front delts": primary muscles, then secondary ones
  def muscles_line(exercise)
    [exercise.primary_muscles, exercise.secondary_muscles].compact_blank.map { |muscles| muscles.map(&:name).join(", ") }.join(" · ")
  end
end
