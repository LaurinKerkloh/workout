class Item < ApplicationRecord
  include PlanGuarded
  include SetCounts

  TYPES = %w[Section Superset Performance].freeze
  REST_RANGE = 0..3600

  belongs_to :workout, inverse_of: :items
  belongs_to :parent_item, class_name: "Item", optional: true
  has_many :child_items, class_name: "Item", foreign_key: :parent_item_id, inverse_of: :parent_item, dependent: :destroy
  delegated_type :itemable, types: TYPES, inverse_of: :item, dependent: :destroy

  positioned on: %i[workout parent_item]

  validates :itemable_type, inclusion: TYPES
  validates :rest_after_seconds, numericality: {only_integer: true, in: REST_RANGE}
  validate :nesting_is_allowed, :parent_is_in_same_workout

  before_create :ensure_workout_editable
  before_destroy :ensure_workout_editable, unless: :destroyed_by_association
  after_destroy :reset_workout_tree, unless: :destroyed_by_association
  after_save :reset_workout_tree

  delegate :sets, to: :itemable

  def children = workout.children_of(self)

  def subtree = [self, *children.flat_map(&:subtree)]

  def performances = subtree.filter_map(&:performance)

  # The superset an exercise is part of, or itself
  def block = parent_item&.superset? ? parent_item : self

  def superset_letter
    index = workout.superset_items.index(self) if superset?
    ("A"..).first(index + 1).last if index
  end

  # `position` counts from 1 and is clamped to the parent's items; nil moves to the end
  def move_to!(parent:, position: nil)
    update!(parent_item: parent, position: position.presence&.to_i || :last)
  end

  private

  def nesting_is_allowed
    return unless parent_item

    allowed = case parent_item.itemable_type
    when "Section" then %w[Superset Performance]
    when "Superset" then %w[Performance]
    else []
    end
    return if allowed.include?(itemable_type)

    errors.add(:parent_item, "can't be a #{parent_item.itemable_type.downcase} for a #{itemable_type.to_s.downcase}")
  end

  def parent_is_in_same_workout
    errors.add(:parent_item, "must be in the same workout") if parent_item && parent_item.workout_id != workout_id
  end

  def reset_workout_tree = workout.reset_tree
end
