# Each method returns the new item.
module Workout::Editing
  MAX_ITEMS = 100
  DEFAULT_REST_BETWEEN_SETS = 120
  DEFAULT_REST_BETWEEN_ROUNDS = 90
  DEFAULT_SETS = 3

  def add_exercise!(exercise, parent: nil)
    transaction do
      item = add_item!(Performance.new(exercise:, rest_between_sets: DEFAULT_REST_BETWEEN_SETS), parent:)
      prefilled_sets(exercise).each { item.performance.exercise_sets.create!(it) }
      item
    end
  end

  def add_exercises!(exercises, parent: nil)
    raise Workout::NotAllowed, "Pick an exercise first" if exercises.empty?

    transaction { exercises.map { add_exercise!(it, parent:) } }
  end

  def add_section!(name)
    add_item!(Section.new(name:))
  end

  def add_superset!(exercises, parent: nil)
    raise Workout::NotAllowed, "Pick at least two exercises for a superset" unless exercises.many?

    transaction do
      item = add_item!(Superset.new(rest_between_rounds: DEFAULT_REST_BETWEEN_ROUNDS), parent:)
      exercises.each { add_exercise!(it, parent: item) }
      item
    end
  end

  private

  def add_item!(itemable, parent: nil)
    raise Workout::NotAllowed, "A workout can have at most #{MAX_ITEMS} items" if Item.where(workout: self).count >= MAX_ITEMS

    transaction do
      itemable.save! # on its own for its validation errors
      Item.create!(workout: self, parent_item: parent, itemable:)
    end
  end

  def prefilled_sets(exercise)
    last = Performance.last_by_exercise([exercise.id], before: started_at)[exercise.id]
    rounds = last ? last.sets.select(&:done?).group_by(&:number).values : Array.new(DEFAULT_SETS) { [] }

    rounds.flat_map.with_index(1) do |done, number|
      exercise.sides.map do |side|
        targets = (done.find { it.side == side } || done.first)&.targets || exercise.default_targets
        {number:, side:, **targets}
      end
    end
  end
end
