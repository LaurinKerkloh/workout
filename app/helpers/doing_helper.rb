# Words and component arguments for the screens used while training
module DoingHelper
  def elapsed_time(workout)
    millis = ->(time) { (time.to_f * 1000).round }
    tag.span(clock(workout.duration), data: {
      controller: "elapsed", elapsed_since_value: millis.call(workout.started_at), elapsed_now_value: millis.call(Time.current)
    })
  end

  def sets_progress(workout) = "#{workout.done_sets_count} of #{pluralize(workout.sets_count, "set")}"

  def progress_segments(workout)
    up = workout.next_step
    workout.blocks.reject { it.sets.empty? }.map do |item|
      state = if item.sets.include?(up) then :active
      elsif item.sets.none?(&:planned?) then :done
      else :planned
      end
      {sets: item.sets_count, state:}
    end
  end

  # "Main · per side", "Superset A · round 2 of 3"
  def set_context(set)
    [
      set.item.block.superset? ? "Superset #{set.item.block.superset_letter} · #{set_position(set)}" : set.item.parent_item&.section&.name,
      ("per side" unless set.both_side?)
    ].compact.join(" · ")
  end

  # "Set 2 of 3", in a superset "round 2 of 3"
  def set_position(set)
    superset = set.item.block.superset
    superset ? "round #{set.number} of #{superset.rounds_count}" : "Set #{set.number} of #{set.performance.rounds_count}"
  end

  def log_label(set) = set.both_side? ? "Log set" : "Log #{set.side} side"

  def adjust_label(set)
    [set.exercise.measured_by_time? ? "time" : "reps", ("weight" if set.exercise.weighted?)].compact.join(" or ").prepend("Adjust ")
  end

  # Arguments of SetRowComponent, or of one side of SetPairComponent. Sets that aren't planned open their log.
  def set_row(set)
    link = {href: new_exercise_set_log_path(set), data: {turbo_frame: "sheet"}} unless set.planned?
    {**set.targets, state: set.status.to_sym, **link.to_h}
  end

  # "last 7 × 57.5"
  def last_values(set)
    last = set.performance.last_set_for(set)
    "last #{target(**last.targets, units: false)}" if last
  end

  # One column per exercise, two for a unilateral one: then each cell is one set
  def round_grid(superset, current)
    columns = superset.performances.flat_map { |performance| performance.exercise.sides.map { [performance, it] } }
    {
      columns: columns.map { |performance, side| "#{performance.superset_slot} #{(side == "both") ? performance.exercise.name : side.first.upcase}" },
      rounds: (1..superset.rounds_count).map do |number|
        columns.map do |performance, side|
          set = performance.sets.find { it.number == number && it.side == side }
          round_cell(set, current) if set
        end
      end
    }
  end

  # Arguments of NextUpComponent for a set. The label comes from the screen, and the round if it's a new one.
  def next_up(set, after: nil)
    new_round = set.item.block.superset? && [after&.item&.block, after&.number] != [set.item.block, set.number]
    unit = if set.weight then "kg"
    elsif set.reps then "rep".pluralize(set.reps)
    end
    {
      name: [set.exercise.name, (set_position(set) if new_round), (set.side unless set.both_side?)].compact.join(" · "),
      target: target(**set.targets, units: false), unit:
    }
  end

  # On the rest screen: "Next up · set 3 of 3", "Next up · A2"
  def next_up_label(set)
    "Next up · #{set.performance.superset_slot || set_position(set).downcase_first}"
  end

  # The other exercises of a superset come one by one; otherwise the rows above already show what's left of this one
  def upcoming_set(workout, set)
    return workout.step_after(set) if set.item.block.superset?

    workout.sets.drop_while { it != set }.find { it.planned? && it.performance_id != set.performance_id }
  end

  # "Then A3 · no rest" inside a round, otherwise "After this · Superset A1"
  def upcoming_label(workout, set, upcoming)
    slot = upcoming.performance.superset_slot
    if set.item.block == upcoming.item.block
      return "Then #{slot}" unless set.number == upcoming.number

      rest = workout.rest_after(set)
      return "Then #{slot} · #{rest ? "#{clock(rest.seconds)} rest" : "no rest"}"
    end
    ["After this", ("Superset #{slot}" if slot)].compact.join(" · ")
  end

  # Goes after the time in a rest chip: "1:30" "rest after the round"
  def rest_hint(set)
    unit = if set.item.block.superset? then "the round"
    elsif set.both_side? then "this set"
    else "both sides"
    end
    "rest after #{unit}"
  end

  # "Bench press set 2 · 8 × 60 kg"
  def logged_set(set)
    ["#{set.exercise.name} set #{set.number}", (set.side unless set.both_side?), target(**set.targets)].compact.join(" · ")
  end

  # "1 set skipped", "2 sets not done"
  def open_sets(performance)
    planned = performance.sets.select(&:planned?).map(&:number).uniq.size
    skipped = performance.sets.select(&:skipped?).map(&:number).uniq.size
    [("#{pluralize(skipped, "set")} skipped" if skipped > 0), ("#{pluralize(planned, "set")} not done" if planned > 0)].compact.join(", ").presence
  end

  private

  def round_cell(set, current)
    row = set_row(set)
    {value: target(**set.targets.except(:weight), units: false), **row.slice(:href, :data),
     state: (set == current) ? :active : row[:state]}
  end
end
