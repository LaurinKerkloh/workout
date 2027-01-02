class ExerciseSet < ApplicationRecord
  include PlanGuarded

  MAX_PER_PERFORMANCE = 30

  belongs_to :performance, inverse_of: :exercise_sets
  delegate :item, :workout, :exercise, to: :performance

  enum :side, {both: "both", left: "left", right: "right"}, suffix: true, validate: true
  enum :status, {planned: "planned", done: "done", skipped: "skipped"}, validate: true

  # 0 kg is bodyweight, so a weight can be taken off again with a stepper
  normalizes :weight, with: -> { it unless it.zero? }

  validates :number, numericality: {only_integer: true, in: 1..MAX_PER_PERFORMANCE}
  validates :reps, numericality: {only_integer: true, in: 0..1000}, allow_nil: true
  validates :seconds, numericality: {only_integer: true, in: 0..36_000}, allow_nil: true
  validates :weight, numericality: {in: -2000..2000}, allow_nil: true
  validate :side_matches_exercise, :target_matches_exercise, :assistance_matches_exercise, if: -> { performance&.exercise }

  before_create :ensure_workout_editable
  before_destroy :ensure_workout_editable, unless: :destroyed_by_association
  after_destroy :close_gap, unless: :destroyed_by_association

  # Has a time to count down
  def timed? = seconds.to_i.positive?

  def targets = {reps:, seconds:, weight:}

  # Values left out or blank keep the target. Logging again corrects the values but not the time.
  # remaining: the exercise's sets to come get the same values.
  def log!(reps: nil, seconds: nil, weight: nil, remaining: false)
    ensure_in_progress
    transaction do
      # Not from memory: a double tap may have logged it in the meantime
      logged_at = self.class.where(id:).pick(:completed_at)
      update!({reps:, seconds:, weight:}.compact_blank.merge(status: :done, completed_at: logged_at || Time.current))
      performance.apply_to_all!(self) if remaining
    end
  end

  def undo!
    update!(status: :planned, completed_at: nil)
  end

  def skip!
    ensure_in_progress
    update!(status: :skipped, completed_at: nil)
  end

  private

  def ensure_in_progress
    raise Workout::NotAllowed, "Start the workout first" unless workout.in_progress?
  end

  def side_matches_exercise
    return if exercise.sides.include?(side)

    errors.add(:side, "must be #{exercise.sides.to_sentence(two_words_connector: " or ")} for #{exercise.name}")
  end

  def target_matches_exercise
    used, unused = exercise.measured_by_time? ? %i[seconds reps] : %i[reps seconds]
    errors.add(used, :blank) if self[used].nil?
    errors.add(unused, "must be empty, #{exercise.name} is measured in #{used}") if self[unused]
  end

  def assistance_matches_exercise
    return unless weight&.negative? && !exercise.assistable?

    errors.add(:weight, "can't be negative, #{exercise.name} can't be assisted")
  end

  # A set goes with its other side, and later sets move up. One by one because of the unique index.
  def close_gap
    others = performance.exercise_sets.reset
    others.select { it.number == number }.each(&:delete)
    others.select { it.number > number }.each { it.update_columns(number: it.number - 1) }
    performance.exercise_sets.reset
  end
end
