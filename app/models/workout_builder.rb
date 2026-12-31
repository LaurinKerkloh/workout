# Reads and writes whole workouts in one JSON format, used by the API, MCP, copies and seeds.
# The input may come from an AI client, so every key and type is checked and errors name the path.
class WorkoutBuilder
  Invalid = Class.new(StandardError)

  STATUSES = %w[draft planned].freeze
  WORKOUT_KEYS = %w[name notes scheduled_on].freeze
  ITEM_KEYS = {
    "section" => %w[name rest_after_seconds items],
    "superset" => %w[rest_between_rounds rest_after_seconds items],
    "performance" => %w[exercise_id rest_between_sets rest_after_seconds notes sets]
  }.freeze
  ALLOWED_TYPES = {
    nil => %w[section superset performance],
    "section" => %w[superset performance],
    "superset" => %w[performance]
  }.freeze
  SET_KEYS = %w[side reps seconds weight].freeze
  # Part of the serialized format, but not input: accepted and ignored
  READ_ONLY_WORKOUT_KEYS = %w[id status started_at ended_at].freeze
  READ_ONLY_ITEM_KEYS = {
    "section" => %w[id], "superset" => %w[id], "performance" => %w[id performance_id exercise next_time_notes]
  }.freeze
  READ_ONLY_SET_KEYS = %w[id number status completed_at].freeze

  class << self
    def create!(attributes, user:, status:)
      raise Invalid, "status: must be draft or planned" unless STATUSES.include?(status.to_s)

      Workout.transaction do
        workout = Workout.new(user:, status:)
        new(workout, attributes).save!
        Workout.with_tree.find(workout.id)
      end
    end

    # Changes only what is given; `items` replace the whole tree
    def replace!(workout, attributes)
      workout.with_lock do
        workout.ensure_editable!
        new(workout, attributes).save!
      end
      workout.reload
    end

    # For the API and AI clients, which may only change what still gets reviewed
    def replace_draft!(workout, attributes)
      workout.with_lock do
        raise Workout::NotAllowed, "Only a draft can be changed, this workout is #{workout.status}" unless workout.draft?

        replace!(workout, attributes)
      end
    end

    def copy!(workout)
      attributes = serialize(workout).except("scheduled_on")
      create!(attributes.merge("items" => without_notes(attributes["items"])), user: workout.user, status: :planned)
    end

    def serialize(workout) = Serializer.new(workout).to_h

    # Without the items
    def summarize(workout) = Serializer.new(workout).summary

    # What was done: a flat, compact list of the exercises in place of the items
    def log(workout) = Serializer.new(workout).log

    private

    def without_notes(items)
      items.map do |item|
        item = item.except("notes")
        item.key?("items") ? item.merge("items" => without_notes(item["items"])) : item
      end
    end
  end

  def initialize(workout, attributes)
    raise Invalid, "workout: must be an object" unless attributes.is_a?(Hash)

    @workout = workout
    @attributes = attributes.deep_stringify_keys
    @items_count = 0
  end

  def save!
    check_keys(@attributes, WORKOUT_KEYS + %w[items], READ_ONLY_WORKOUT_KEYS, nil)
    @workout.assign_attributes(workout_attributes)
    persist(@workout, nil)
    return unless @attributes.key?("items")

    items = list(@attributes["items"], "items")
    clear_items
    @exercises = Exercise.where(id: exercise_ids(items)).index_by(&:id)
    create_items(items, "items")
  end

  private

  def workout_attributes
    @attributes.slice(*WORKOUT_KEYS).to_h do |key, value|
      [key, (key == "scheduled_on") ? date(value, key) : string(value, key)]
    end
  end

  def clear_items
    if @workout.sets.any?(&:done?)
      raise Workout::NotAllowed, "Sets are already logged, so the items can't be replaced"
    end

    @workout.top_level_items.each(&:destroy!)
  end

  def create_items(items, path, parent: nil)
    items.each_with_index do |attributes, index|
      create_item(attributes, "#{path}[#{index}]", parent)
    end
  end

  def create_item(attributes, path, parent)
    type = item_type(attributes, path, parent)
    check_keys(attributes, ["type", *ITEM_KEYS[type]], READ_ONLY_ITEM_KEYS[type], path)
    count_item(path)

    itemable = build_itemable(type, attributes, path)
    persist(itemable, path)
    item = Item.new(workout: @workout, parent_item: parent, itemable:, **integers(attributes, %w[rest_after_seconds], path))
    persist(item, path)

    if type == "performance"
      create_sets(itemable, required(attributes, "sets", path), "#{path}.sets")
    else
      create_items(list(attributes.fetch("items", []), "#{path}.items"), "#{path}.items", parent: item)
    end
  end

  def item_type(attributes, path, parent)
    fail_at(path, "must be an object") unless attributes.is_a?(Hash)

    allowed = ALLOWED_TYPES.fetch(parent&.itemable_type&.downcase)
    type = attributes["type"]
    return type if allowed.include?(type)

    fail_at("#{path}.type", "must be #{allowed.to_sentence(two_words_connector: " or ", last_word_connector: " or ")} here")
  end

  def count_item(path)
    @items_count += 1
    fail_at(path, "a workout can have at most #{Workout::MAX_ITEMS} items") if @items_count > Workout::MAX_ITEMS
  end

  def build_itemable(type, attributes, path)
    case type
    when "section"
      Section.new(name: string(attributes["name"], "#{path}.name"))
    when "superset"
      Superset.new(integers(attributes, %w[rest_between_rounds], path))
    when "performance"
      Performance.new(
        exercise: exercise(required(attributes, "exercise_id", path), "#{path}.exercise_id"),
        notes: string(attributes["notes"], "#{path}.notes"),
        **integers(attributes, %w[rest_between_sets], path)
      )
    end
  end

  def exercise(id, path)
    (id.is_a?(Integer) && @exercises[id]) || fail_at(path, "unknown exercise #{id.inspect.truncate(40)}")
  end

  # Loaded up front, so that building needs one query for all exercises
  def exercise_ids(items)
    items.flat_map do |item|
      next [] unless item.is_a?(Hash)

      nested = item["items"].is_a?(Array) ? exercise_ids(item["items"]) : []
      [item["exercise_id"], *nested].grep(Integer)
    end
  end

  # Left and right of the same set share a number, a set without side becomes both
  def create_sets(performance, sets, path)
    number = 0
    all_sides = performance.exercise.sides
    taken = all_sides
    list(sets, path).each_with_index do |attributes, index|
      set_path = "#{path}[#{index}]"
      fail_at(set_path, "must be an object") unless attributes.is_a?(Hash)
      check_keys(attributes, SET_KEYS, READ_ONLY_SET_KEYS, set_path)

      sides = set_sides(attributes, performance.exercise, set_path)
      if taken.intersect?(sides)
        check_sides(all_sides - taken, "#{path}[#{index - 1}]")
        number += 1
        taken = []
      end
      taken += sides
      check_set_limit(number, path)
      sides.each { create_set(performance, attributes, number, it, set_path) }
    end
    check_sides(all_sides - taken, "#{path}[#{sets.size - 1}]")
  end

  def check_sides(missing, path)
    fail_at(path, "needs a set for the #{missing.first} side too") if missing.any?
  end

  def set_sides(attributes, exercise, path)
    side = string(attributes["side"], "#{path}.side")
    return exercise.sides if side.nil?
    return [side] if exercise.sides.include?(side)

    fail_at("#{path}.side", "must be #{exercise.sides.join(" or ")} for #{exercise.name}")
  end

  def check_set_limit(number, path)
    return if number <= ExerciseSet::MAX_PER_PERFORMANCE

    fail_at(path, "an exercise can have at most #{ExerciseSet::MAX_PER_PERFORMANCE} sets")
  end

  def create_set(performance, attributes, number, side, path)
    set = ExerciseSet.new(
      performance:, number:, side:,
      weight: number(attributes["weight"], "#{path}.weight"), **integers(attributes, %w[reps seconds], path)
    )
    persist(set, path)
  end

  def persist(record, path)
    record.save!
  rescue ActiveRecord::RecordInvalid
    error = record.errors.first
    fail_at([path, error.attribute].compact.join("."), error.message)
  end

  def check_keys(attributes, known, read_only, path)
    unknown = (attributes.keys - known - read_only).first or return
    fail_at([path, unknown.to_s.truncate(40)].compact.join("."), "unknown key")
  end

  def required(attributes, key, path)
    attributes.fetch(key) { fail_at("#{path}.#{key}", "is required") }
  end

  def list(value, path)
    value.is_a?(Array) ? value : fail_at(path, "must be a list")
  end

  def string(value, path)
    (value.nil? || value.is_a?(String)) ? value : fail_at(path, "must be a string")
  end

  # Keys that are missing or null are left to the column defaults
  def integers(attributes, keys, path)
    attributes.slice(*keys).compact.to_h do |key, value|
      fail_at("#{path}.#{key}", "must be a whole number") unless value.is_a?(Integer)
      [key.to_sym, value]
    end
  end

  def number(value, path)
    case value
    when nil, Integer, BigDecimal then value
    when Float then value.finite? ? value : fail_at(path, "must be a number")
    else fail_at(path, "must be a number")
    end
  end

  def date(value, path)
    case value
    when nil, Date then value
    when /\A\d{4}-\d{2}-\d{2}\z/ then Date.iso8601(value)
    else fail_at(path, "must be a date like 2026-12-16")
    end
  rescue Date::Error
    fail_at(path, "must be a date like 2026-12-16")
  end

  def fail_at(path, message)
    raise Invalid, "#{path}: #{message}"
  end
end
