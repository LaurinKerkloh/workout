Workout::Rest = Data.define(:seconds, :kind, :started_at, :next_set) do
  # nil when there is no rest between the two sets
  def self.between(set, next_set, started_at: nil)
    seconds, kind = pick(set, next_set)
    new(seconds:, kind:, started_at:, next_set:) if seconds&.positive?
  end

  def self.pick(set, next_set)
    item, next_item = set.item, next_set.item
    same_number = set.number == next_set.number
    superset = item.parent_item if item.parent_item&.superset?

    if item == next_item && same_number # the other side
      nil
    elsif superset && superset == next_item.parent_item
      same_number ? [item.rest_after_seconds, :item] : [superset.superset.rest_between_rounds, :rounds]
    elsif item == next_item
      [set.performance.rest_between_sets, :sets]
    else
      [seconds_after(superset || item, next_item), :item]
    end
  end
  private_class_method :pick

  # Leaving a section, its own rest wins if it has one
  def self.seconds_after(item, next_item)
    section = item.parent_item
    leaves_section = section && [next_item.parent_item, next_item.parent_item&.parent_item].exclude?(section)
    (leaves_section && section.rest_after_seconds.nonzero?) || item.rest_after_seconds
  end
  private_class_method :seconds_after

  def label
    case kind
    when :sets then "Rest between sets"
    when :rounds then "Rest between rounds"
    when :item then "Rest before #{next_set.exercise.name}"
    end
  end

  def ends_at = started_at && (started_at + seconds)

  def over? = ends_at.past?
end
