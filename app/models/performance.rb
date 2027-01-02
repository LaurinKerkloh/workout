class Performance < ApplicationRecord
  has_one :item, as: :itemable, inverse_of: :itemable
  belongs_to :exercise
  has_many :exercise_sets, -> { order(:number, :side) }, dependent: :destroy, inverse_of: :performance
  delegate :workout, to: :item

  normalizes :notes, :next_time_notes, with: -> { it.strip.presence }

  validates :rest_between_sets, numericality: {only_integer: true, in: Item::REST_RANGE}
  validates :notes, :next_time_notes, length: {maximum: 5000}

  # Not PlanGuarded: notes for next time stay editable after the workout
  before_update -> { workout.ensure_editable! }, if: -> { (changed - %w[next_time_notes updated_at]).any? }

  class << self
    # exercise_id => its most recent performance with done sets, in a completed workout of the same user from before
    # `workout` started
    def last_by_exercise(exercise_ids, workout:)
      finished = joins(item: :workout).merge(Workout.completed.where(user_id: workout.user_id))
        .where(exercise_id: exercise_ids, id: ExerciseSet.done.select(:performance_id))
      finished = finished.where(workouts: {started_at: ...workout.started_at}) if workout.started_at
      ranked = finished.select(<<~SQL.squish)
        performances.id, ROW_NUMBER() OVER (
          PARTITION BY performances.exercise_id ORDER BY workouts.started_at DESC, performances.id DESC
        ) AS recency
      SQL

      where(id: unscoped.from(ranked, :ranked).where("ranked.recency = 1").select("ranked.id"))
        .preload(:exercise_sets, item: :workout).index_by(&:exercise_id)
    end

    # Fills `last_performance` for all given performances with one lookup per workout
    def preload_last(performances)
      performances.group_by(&:workout).each do |workout, group|
        last = last_by_exercise(group.map(&:exercise_id).uniq, workout:)
        group.each { it.last_performance = last[it.exercise_id] }
      end
      performances
    end
  end

  attr_writer :last_performance

  def last_performance
    self.class.preload_last([self]) unless defined?(@last_performance)
    @last_performance
  end

  def last_set_for(set)
    last_performance&.sets&.find { it.done? && it.number == set.number && it.side == set.side }
  end

  # In doing order: by number, left before right
  def sets = exercise_sets.to_a

  def rounds_count = sets.last&.number || 0

  def superset_slot
    "#{item.parent_item.superset_letter}#{item.position}" if item.parent_item&.superset?
  end

  # Another set like the last one. Returns the new records, two for a unilateral exercise.
  def add_set!
    previous = sets.select { it.number == rounds_count }
    transaction do
      exercise.sides.map do |side|
        targets = (previous.find { it.side == side } || previous.first)&.targets || exercise.default_targets
        exercise_sets.create!(number: previous.any? ? previous.first.number + 1 : 1, side:, **targets)
      end
    end
  end

  # Sets that are done or skipped keep what was logged
  def apply_to_all!(set)
    transaction do
      sets.each { it.update!(set.targets) if it.planned? && it != set }
    end
  end

  def skip_remaining!
    transaction { sets.select(&:planned?).each(&:skip!) }
  end

  # [exercise, its last performance or nil], most recently done first
  def swap_options
    variants = exercise.variants.to_a
    last = self.class.last_by_exercise(variants.map(&:id), workout:)
    variants.sort_by { [-last[it.id]&.workout&.started_at.to_f, it.name] }.map { [it, last[it.id]] }
  end

  def swap_exercise!(new_exercise)
    raise Workout::NotAllowed, "Sets are already logged for #{exercise.name}" if sets.any?(&:done?)

    old_exercise = exercise
    transaction do
      update!(exercise: new_exercise)
      change_sides unless old_exercise.laterality == new_exercise.laterality
      sets.each do |set|
        set.assign_attributes(new_exercise.default_targets(reps: 10)) unless old_exercise.measure == new_exercise.measure
        set.weight = nil if !new_exercise.weighted? || (set.weight&.negative? && !new_exercise.assistable?)
        set.save!
      end
    end
    forget_last_performance
  end

  def reload(...)
    forget_last_performance
    super
  end

  private

  def forget_last_performance
    remove_instance_variable(:@last_performance) if defined?(@last_performance)
  end

  # Plain deletes and inserts: the values are only valid for the new exercise after the whole swap
  def change_sides
    sets.group_by(&:number).each_value do |old_sides|
      kept, *others = old_sides
      others.each(&:delete)
      first_side, *new_sides = exercise.sides
      kept.update_columns(side: first_side)
      new_sides.each { |side| kept.dup.tap { it.side = side }.save!(validate: false) }
    end
    exercise_sets.reset
  end
end
