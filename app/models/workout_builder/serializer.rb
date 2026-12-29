# Workout → plain hash with string keys, ready for JSON. Empty values are left out.
class WorkoutBuilder::Serializer
  def initialize(workout)
    @workout = workout
  end

  def to_h = details.merge("items" => @workout.top_level_items.map { item(it) })

  def summary
    details.merge(
      "exercises_count" => @workout.exercises_count,
      "sets_count" => @workout.sets_count,
      "done_sets_count" => @workout.done_sets_count
    )
  end

  def log = details.merge("exercises" => @workout.performances.map { logged_performance(it) })

  private

  def details
    {
      "id" => @workout.id,
      "name" => @workout.name,
      "notes" => @workout.notes,
      "status" => @workout.status,
      "scheduled_on" => @workout.scheduled_on&.iso8601,
      "started_at" => @workout.started_at&.iso8601,
      "ended_at" => @workout.ended_at&.iso8601
    }.compact
  end

  def logged_performance(performance)
    {
      **performance(performance).slice("exercise_id", "exercise", "notes", "next_time_notes"),
      "superset_slot" => performance.superset_slot,
      "sets" => performance.sets.map { logged_set(it) }
    }.compact
  end

  def logged_set(set)
    set(set).slice("number", "side", "status", "reps", "seconds", "weight").reject { |_, value| value == "both" }
  end

  def item(item)
    details = case item.itemable
    when Section then {"name" => item.section.name, "items" => item.children.map { item(it) }}
    when Superset
      {"rest_between_rounds" => item.superset.rest_between_rounds, "items" => item.children.map { item(it) }}
    when Performance then performance(item.performance)
    end
    {"type" => item.itemable_type.downcase, "id" => item.id, "rest_after_seconds" => item.rest_after_seconds}
      .merge(details.compact)
  end

  def performance(performance)
    {
      "performance_id" => performance.id,
      "exercise_id" => performance.exercise_id,
      "exercise" => performance.exercise.name,
      "rest_between_sets" => performance.rest_between_sets,
      "notes" => performance.notes,
      "next_time_notes" => performance.next_time_notes,
      "sets" => performance.sets.map { set(it) }
    }
  end

  def set(set)
    {
      "id" => set.id,
      "number" => set.number,
      "side" => set.side,
      "status" => set.status,
      "reps" => set.reps,
      "seconds" => set.seconds,
      "weight" => number(set.weight),
      "completed_at" => set.completed_at&.iso8601
    }.compact
  end

  # BigDecimal would become a string in JSON
  def number(decimal)
    return if decimal.nil?

    (decimal.frac.zero? ? decimal.to_i : decimal.to_f)
  end
end
