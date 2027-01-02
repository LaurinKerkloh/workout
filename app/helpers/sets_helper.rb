module SetsHelper
  # What was done: "8, 8, 7 × 57.5 kg", "8 × 60, 8 × 62.5 kg" for mixed weights,
  # "8 × −27 kg, 5 reps" if some are bodyweight, "10, 10, 9 L/R × 16 kg" per side
  # (the weaker side counts)
  def sets_log(sets)
    done = sets.select(&:done?)
    return if done.empty?

    rounds = done.group_by(&:number).values.map { |sides| sides.min_by { it.reps || it.seconds } }
    sides = " L/R" unless done.first.both_side?
    amounts = rounds.map { target(reps: it.reps, seconds: it.seconds, units: false) }
    weights = rounds.map(&:weight).uniq

    if weights == [nil]
      "#{amounts.join(", ")}#{sides}#{" reps" if rounds.first.reps}"
    elsif weights.include?(nil)
      "#{rounds.map { target(reps: it.reps, seconds: it.seconds, weight: it.weight) }.join(", ")}#{sides}"
    elsif weights.one?
      "#{amounts.join(", ")}#{sides} × #{weight(weights.first)} kg"
    else
      "#{rounds.map { target(reps: it.reps, seconds: it.seconds, weight: it.weight, units: false) }.join(", ")}#{sides} kg"
    end
  end

  # The plan in short: "3 × 5", "3 × 6–8", "2 × 0:45". The weight goes next to it, see sets_weight.
  def sets_target(sets)
    return if sets.empty?

    range = sets.map { it.reps || it.seconds }.minmax.uniq
    amounts = range.map { sets.first.seconds ? clock(it) : it }
    "#{sets.map(&:number).uniq.size} × #{amounts.join("–")}"
  end

  # "80 kg", "60–65 kg", "−27 to −18 kg", nil for bodyweight
  def sets_weight(sets)
    weights = sets.filter_map(&:weight)
    "#{weights.minmax.uniq.map { weight(it) }.join(weights.any?(&:negative?) ? " to " : "–")} kg" if weights.any?
  end
end
