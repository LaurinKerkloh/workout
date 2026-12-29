class Item < ApplicationRecord
  include PlanGuarded
  include SetCounts

  TYPES = %w[Section Superset Performance].freeze
  REST_RANGE = 0..3600
  CHILD_TYPES = {"Section" => %w[Superset Performance], "Superset" => %w[Performance], "Performance" => []}.freeze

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

  def siblings = parent_item ? parent_item.children : workout.top_level_items

  def accepts?(item) = CHILD_TYPES.fetch(itemable_type, []).include?(item.itemable_type)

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

  # The rests of the item and its itemable, by column name
  def update_rests!(rests)
    own, others = rests.to_h.symbolize_keys.partition { |name, _| name == :rest_after_seconds }.map(&:to_h)
    transaction do
      update!(own)
      itemable.update!(others)
    end
  end

  # Removes a section or superset but keeps what is in it, in its place
  def dissolve!
    raise Workout::NotAllowed, "Only a section or superset can be dissolved" if performance?

    transaction do
      hand_down_rests
      children.each.with_index(position) { |child, place| child.reload.move_to!(parent: parent_item, position: place) }
      reload.destroy!
    end
  end

  private

  # So that the rests stay roughly what they were
  def hand_down_rests
    children.last&.update!(rest_after_seconds:) if superset? || rest_after_seconds.positive?
    return unless superset?

    performances.select { it.rest_between_sets.zero? }.each { it.update!(rest_between_sets: superset.rest_between_rounds) }
  end

  def nesting_is_allowed
    return unless parent_item

    return if parent_item.accepts?(self)

    errors.add(:parent_item, "can't be a #{parent_item.itemable_type.downcase} for a #{itemable_type.to_s.downcase}")
  end

  def parent_is_in_same_workout
    errors.add(:parent_item, "must be in the same workout") if parent_item && parent_item.workout_id != workout_id
  end

  def reset_workout_tree = workout.reset_tree
end
