module WorkoutHelpers
  def build_workout(*items, user: users.laurin, status: :planned, **attributes)
    WorkoutBuilder.create!({name: "Test", items:, **attributes}, user:, status:)
  end

  def performance_of(exercise, *sets, **attributes)
    {type: "performance", exercise_id: exercise.id, sets:, **attributes}
  end

  # "Pull-up 1", "Bulgarian split squat 2 left"
  def describe_set(set)
    [set.exercise.name, set.number, (set.side unless set.both_side?)].compact.join(" ")
  end

  # Logs the sets in doing order up to and including the one described, and returns it
  def log_until(workout, description)
    workout.sets.each do |set|
      set.log!
      return set if describe_set(set) == description
    end
    raise ArgumentError, "No set #{description}"
  end

  def count_queries(&)
    count = 0
    counter = ->(event) { count += 1 unless %w[SCHEMA TRANSACTION].include?(event.payload[:name]) }
    ActiveSupport::Notifications.subscribed(counter, "sql.active_record", &)
    count
  end
end

RSpec.configure do |config|
  config.include WorkoutHelpers
  config.include ActiveSupport::Testing::TimeHelpers
end
