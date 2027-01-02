class Exercise < ApplicationRecord
  include MuscleRoles

  belongs_to :exercise_group, optional: true
  has_many :performances, dependent: :restrict_with_error
  has_many :exercise_sets, through: :performances

  enum :laterality, {bilateral: "bilateral", unilateral: "unilateral"}, validate: true
  enum :measure, {reps: "reps", time: "time"}, prefix: :measured_by, validate: true

  normalizes :name, with: -> { it.squish }

  validates :name, presence: true, uniqueness: {case_sensitive: false}, length: {maximum: 100}
  validates :focus, length: {maximum: 200}
  validates :about, :notes, length: {maximum: 5000}
  validates :group_name, length: {maximum: 100}
  validates :weighted, :assistable, inclusion: [true, false]
  validate :assistance_is_a_weight
  validate :set_format_is_fixed_once_used, :assisted_sets_stay_valid, on: :update

  scope :name_contains, ->(text) { where(arel_table[:name].matches("%#{sanitize_sql_like(text)}%", "\\")) }

  # By group, those without one last
  scope :for_library, -> {
    left_joins(:exercise_group).preload(:exercise_group, exercise_muscles: :muscle_group)
      .order(Arel.sql("exercise_groups.id IS NULL, exercise_groups.name COLLATE NOCASE, exercises.name COLLATE NOCASE"))
  }

  def group_name = exercise_group&.name

  # An unknown name makes a new group, saved together with the exercise
  def group_name=(name)
    name = name.to_s.squish
    self.exercise_group = if name.present?
      ExerciseGroup.find_by("LOWER(name) = LOWER(?)", name) || ExerciseGroup.new(name:)
    end
  end

  def used? = persisted? && performances.exists?

  # The sides one set of this exercise consists of
  def sides = unilateral? ? %w[left right] : %w[both]

  # In kg. Below zero is assistance, so that higher is always harder.
  def weight_range = (assistable? ? -2000 : 0)..2000

  # The exercises it can be swapped for, and itself
  def variants = Exercise.where(id:).or(Exercise.where(exercise_group_id: exercise_group_id || []))

  def default_targets(reps: 8)
    measured_by_time? ? {reps: nil, seconds: 30} : {reps:, seconds: nil}
  end

  private

  def assistance_is_a_weight
    errors.add(:assistable, "needs an exercise with weight") if assistable? && !weighted?
  end

  def assisted_sets_stay_valid
    # As SQL, because ExerciseSet normalizes the 0 of a range to nil
    return unless assistable_changed?(to: false) && exercise_sets.where("exercise_sets.weight < 0").exists?

    errors.add(:assistable, "can't be turned off, there are assisted sets")
  end

  # Existing sets are stored per side and as reps or seconds, so they would stop making sense
  def set_format_is_fixed_once_used
    changed = %i[laterality measure].select { attribute_changed?(it) }
    return if changed.empty? || !used?

    changed.each { errors.add(it, "can't change once the exercise is used in a workout") }
  end
end
