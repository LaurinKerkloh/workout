# The items as a tree, loaded once with everything the screens show. Changing an item resets it.
module Workout::Tree
  extend ActiveSupport::Concern

  ITEMABLES = [:exercise_sets, {exercise: [:exercise_group, {exercise_muscles: :muscle_group}]}].freeze

  included do
    scope :with_tree, -> { preload(items: {itemable: ITEMABLES}) }
  end

  class_methods do
    # An item inside its loaded tree, so that its parent and children need no more queries
    def tree_item(id)
      workout = with_tree.find(Item.where(id:).pick(:workout_id) || raise(ActiveRecord::RecordNotFound, "No item #{id}"))
      workout.top_level_items
      workout.items.find { it.id == id.to_i }
    end
  end

  def top_level_items = children_of(nil)

  def children_of(item) = tree.fetch(item&.id, [])

  def performances = top_level_items.flat_map(&:performances)

  def superset_items = top_level_items.flat_map(&:subtree).select(&:superset?)

  # In doing order: supersets round by round, left before right
  def sets = top_level_items.flat_map(&:sets)

  def exercises_count = performances.size

  def supersets_count = superset_items.size

  def reset_tree
    items.reset
    @tree = nil
  end

  def reload(...)
    @tree = nil
    super
  end

  private

  def tree
    @tree ||= begin
      unless items.loaded?
        ActiveRecord::Associations::Preloader.new(records: [self], associations: {items: {itemable: ITEMABLES}}).call
      end
      by_id = items.index_by(&:id)
      items.each { it.association(:parent_item).target = by_id[it.parent_item_id] }
      items.group_by(&:parent_item_id)
    end
  end
end
