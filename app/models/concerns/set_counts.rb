# Counts sets the way people do: left and right of a unilateral exercise are one set.
module SetCounts
  def sets_count = counted_sets.size

  def done_sets_count = counted_sets.count { |sides| sides.all?(&:done?) }

  def skipped_sets_count
    counted_sets.count { |sides| sides.any?(&:skipped?) && sides.none?(&:planned?) }
  end

  private

  def counted_sets = sets.group_by { [it.performance_id, it.number] }.values
end
