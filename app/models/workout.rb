class Workout < ApplicationRecord
  NotAllowed = Class.new(StandardError)

  include SetCounts
  include Tree
  include Doing
  include Lifecycle
  include Editing

  belongs_to :user
  has_many :items, -> { order(:position) }, inverse_of: :workout, dependent: :destroy

  enum :status, {draft: "draft", planned: "planned", completed: "completed"}, validate: true

  scope :in_progress, -> { where.not(started_at: nil).where(ended_at: nil) }

  normalizes :name, with: -> { it.squish }
  normalizes :notes, with: -> { it.strip.presence }

  validates :name, presence: true, length: {maximum: 100}
  validates :notes, length: {maximum: 5000}
  validates :started_at, absence: true, if: :draft?
  validates :started_at, :ended_at, presence: true, if: :completed?
  validates :ended_at, absence: true, unless: :completed?

  # In progress, drafts, planned by date, completed newest first
  def self.for_list
    preload(items: {itemable: :exercise_sets}).order(Arel.sql(<<~SQL.squish))
      CASE
        WHEN workouts.started_at IS NOT NULL AND workouts.ended_at IS NULL THEN 0
        WHEN workouts.status = 'draft' THEN 1
        WHEN workouts.status = 'planned' THEN 2
        ELSE 3
      END,
      CASE WHEN workouts.status = 'planned' THEN workouts.scheduled_on END ASC NULLS LAST,
      workouts.started_at DESC, workouts.created_at DESC, workouts.id DESC
    SQL
  end

  # An empty one to fill in the editor
  def self.plan! = create!(name: "Workout #{Date.current.strftime("%-d %b")}", status: :planned)

  def in_progress? = started_at.present? && ended_at.nil?

  # Seconds so far, or in total once finished
  def duration
    ((ended_at || Time.current) - started_at).to_i if started_at
  end

  def ensure_editable!
    raise NotAllowed, "A completed workout can't be changed" if completed?
  end
end
