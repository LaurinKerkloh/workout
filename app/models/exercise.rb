class Exercise < ApplicationRecord
  belongs_to :exercise_group, optional: true
  has_many :exercise_muscles, -> { order(:role, :id) }, dependent: :destroy, inverse_of: :exercise
  has_many :muscle_groups, through: :exercise_muscles
  has_many :performances, dependent: :restrict_with_error

  enum :laterality, {bilateral: "bilateral", unilateral: "unilateral"}, validate: true
  enum :measure, {reps: "reps", time: "time"}, prefix: :measured_by, validate: true

  normalizes :name, with: -> { it.squish }

  validates :name, presence: true, uniqueness: {case_sensitive: false}, length: {maximum: 100}
  validates :focus, length: {maximum: 200}
  validates :about, :notes, length: {maximum: 5000}
  validates :weighted, inclusion: [true, false]
  validate :set_format_is_fixed_once_used, on: :update

  scope :name_contains, ->(text) { where(arel_table[:name].matches("%#{sanitize_sql_like(text)}%", "\\")) }

  def primary_muscles = exercise_muscles.select(&:primary_role?).map(&:muscle_group)

  def secondary_muscles = exercise_muscles.select(&:secondary_role?).map(&:muscle_group)

  # The sides one set of this exercise consists of
  def sides = unilateral? ? %w[left right] : %w[both]

  # The exercises it can be swapped for, and itself
  def variants = Exercise.where(id:).or(Exercise.where(exercise_group_id: exercise_group_id || []))

  def default_targets(reps: 8)
    measured_by_time? ? {reps: nil, seconds: 30} : {reps:, seconds: nil}
  end

  private

  # Existing sets are stored per side and as reps or seconds, so they would stop making sense
  def set_format_is_fixed_once_used
    changed = %i[laterality measure].select { attribute_changed?(it) }
    return if changed.empty? || performances.none?

    changed.each { errors.add(it, "can't change once the exercise is used in a workout") }
  end
end
