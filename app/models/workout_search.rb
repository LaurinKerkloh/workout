# Finds workouts for the API and MCP. The filters come from outside, so bad values raise Invalid.
class WorkoutSearch
  Invalid = Class.new(StandardError)

  DEFAULT_LIMIT = 10
  MAX_LIMIT = 50

  # workouts: the ones to search, all of them the user may see
  # from, to: days on which the workout was done, inclusive
  def initialize(workouts, status: nil, from: nil, to: nil, exercise_id: nil, limit: nil)
    @scope = workouts
    @status = status_filter(status)
    @from = date(from, "from")
    @to = date(to, "to")
    @exercise_id = integer(exercise_id, "exercise_id")
    @limit = integer(limit, "limit") || DEFAULT_LIMIT
    raise Invalid, "limit: must be between 1 and #{MAX_LIMIT}" unless @limit.in?(1..MAX_LIMIT)
    raise Invalid, "from: must not be after to" if @from && @to && @from > @to
  end

  def workouts
    scope = @scope.for_list.limit(@limit)
    scope = scope.where(status: @status) if @status
    scope = scope.where(started_at: @from&.beginning_of_day..@to&.end_of_day) if @from || @to
    scope = scope.where(id: workouts_with_exercise) if @exercise_id
    scope
  end

  private

  def workouts_with_exercise
    Item.where(itemable_type: "Performance", itemable_id: Performance.where(exercise_id: @exercise_id).select(:id))
      .select(:workout_id)
  end

  def status_filter(value)
    return if value.blank?

    Workout.statuses.key?(value) ? value : raise(Invalid, "status: must be #{Workout.statuses.keys.to_sentence(last_word_connector: " or ")}")
  end

  def date(value, name)
    return if value.blank?
    raise Date::Error unless value.to_s.match?(/\A\d{4}-\d{2}-\d{2}\z/)

    Date.iso8601(value.to_s)
  rescue Date::Error
    raise Invalid, "#{name}: must be a date like 2026-12-16"
  end

  def integer(value, name)
    return if value.blank?

    Integer(value.to_s, 10, exception: false) || raise(Invalid, "#{name}: must be a whole number")
  end
end
