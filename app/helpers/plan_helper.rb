# Texts and component arguments for the list, the review, the editor and the log
module PlanHelper
  # Which rests an item has, in the order the sheet shows them
  RESTS = {
    "Performance" => %i[rest_between_sets rest_after_seconds],
    "Superset" => %i[rest_between_rounds rest_after_seconds],
    "Section" => %i[rest_after_seconds]
  }.freeze

  def count_of(number, noun) = "#{number} #{noun.pluralize(number)}"

  # "2 h ago", "3 weeks ago"
  def ago(time)
    seconds = (Time.current - time).to_i.clamp(0..)
    days = (Date.current - time.to_date).to_i
    if seconds < 1.minute
      "just now"
    elsif seconds < 1.hour
      "#{seconds / 60} min ago"
    elsif seconds < 1.day
      "#{seconds / 3600} h ago"
    elsif days < 14
      "#{count_of([days, 1].max, "day")} ago"
    elsif days < 60
      "#{days / 7} weeks ago"
    elsif days < 730
      "#{days / 30} months ago"
    else
      "#{days / 365} years ago"
    end
  end

  def minutes(seconds) = "#{(seconds / 60.0).ceil} min"

  # ---- Workouts ----

  def workout_status(workout) = workout.in_progress? ? :in_progress : workout.status.to_sym

  def workout_caption(workout, estimate: false)
    parts = case workout_status(workout)
    when :in_progress then ["Started #{ago(workout.started_at)}", sets_progress(workout)]
    when :draft then ["Created #{ago(workout.created_at)}", exercises_and_supersets(workout)]
    when :planned
      [day(workout.scheduled_on), count_of(workout.exercises_count, "exercise"), count_of(workout.sets_count, "set"),
        ("~#{minutes(workout.estimated_duration)}" if estimate)]
    when :completed then [day(workout.started_at), minutes(workout.duration), sets_progress(workout)]
    end
    parts.compact.join(" · ")
  end

  def workout_subtitle(workout)
    parts = case workout_status(workout)
    when :in_progress then ["In progress", sets_progress(workout)]
    when :draft then ["Draft", scheduled_day(workout) || "not scheduled"]
    when :planned then ["Planned", scheduled_day(workout), count_of(workout.sets_count, "set")]
    when :completed then [day(workout.started_at), minutes(workout.duration), sets_progress(workout)]
    end
    parts.compact.join(" · ")
  end

  def sets_progress(workout) = "#{workout.done_sets_count} of #{count_of(workout.sets_count, "set")}"

  # ---- Items ----

  def item_name(item)
    if item.section? then item.section.name
    elsif item.superset? then "Superset #{item.superset_letter}"
    else item.performance.exercise.name
    end
  end

  # "A1 · Pull-up"
  def slot_name(performance) = [performance.superset_slot, performance.exercise.name].compact.join(" · ")

  # "2 exercises · 1 superset", counting only what is directly in the section
  def item_counts(item)
    supersets, exercises = item.children.partition(&:superset?)
    [(count_of(exercises.size, "exercise") if exercises.any? || supersets.empty?),
      (count_of(supersets.size, "superset") if supersets.any?)].compact.join(" · ")
  end

  # "Main · exercise 3 of 6"
  def item_place(item)
    all = item.workout.performances
    group = item.parent_item && item_name(item.parent_item)
    [group, "exercise #{all.index(item.performance) + 1} of #{all.size}"].compact.join(" · ").upcase_first
  end

  # The rest that follows an item in the plan: [item to edit, seconds]. Leaving a section, its own rest wins.
  # After a round of a superset comes the rest between rounds, so its last exercise has none.
  def rest_after(item)
    parent = item.parent_item
    return [item, item.rest_after_seconds] unless item == item.siblings.last
    return if parent.nil? || parent.superset? || parent == item.workout.top_level_items.last

    parent.rest_after_seconds.positive? ? [parent, parent.rest_after_seconds] : [item, item.rest_after_seconds]
  end

  # Where an item can move to: [label, parent, position]. One step out leads to the place after the parent it leaves.
  def move_targets(item)
    parents = [nil, *item.workout.top_level_items.flat_map(&:subtree).select { it.accepts?(item) }] - [item.parent_item]
    leaving = item.parent_item

    parents.map do |parent|
      if leaving && parent == leaving.parent_item then ["Out of #{item_name(leaving)}", parent, leaving.siblings.index(leaving) + 2]
      else [parent ? item_name(parent) : "No section", parent, nil]
      end
    end
  end

  # Warm-ups are done without looking at the plan
  def starts_collapsed?(section) = section.name.match?(/\Awarm/i)

  # ---- Exercises ----

  # "Hamstrings, glutes · per side"
  def exercise_caption(exercise)
    muscles = exercise.primary_muscles.map(&:name).join(", ").capitalize.presence
    [muscles, ("per side" if exercise.unilateral?), ("bodyweight" unless exercise.weighted?)].compact.join(" · ").upcase_first
  end

  # "Last 3 × 5 × 77.5 kg"
  def last_caption(performance)
    done = performance.last_performance&.sets&.select(&:done?)
    ["Last #{sets_target(done)}", sets_weight(done)].compact.join(" × ") if done.present?
  end

  def swap_caption(exercise, last, current:)
    text = if last
      done = last.sets.find(&:done?)
      "last #{target(**done.targets)}#{current ? "," : " ·"} #{ago(last.workout.started_at)}"
    else
      "never done"
    end
    current ? "Current · #{text}" : text.upcase_first
  end

  # ---- Sets ----

  # Arguments per set number: [:row, SetRow's] or [:pair, SetPair's]. `selected` is the set being edited.
  def set_rows(performance, selected: nil, meta: nil, &href)
    performance.sets.group_by(&:number).map do |number, sets|
      next [:pair, pair_arguments(number, sets, selected, &href)] unless sets.first.both_side?

      set = sets.first
      active = set == selected
      [:row, {number:, **set.targets, state: active ? :active : set.status.to_sym, href: href&.call(set),
              meta: active ? "editing" : meta&.call(set)}]
    end
  end

  def last_time(performance)
    ->(set) { performance.last_set_for(set)&.then { target(**it.targets, units: false) } }
  end

  private

  def pair_arguments(number, sets, selected, &href)
    sides = sets.to_h { [it.side.to_sym, {**it.targets, state: it.status.to_sym, href: href&.call(it)}] }
    active = sets.include?(selected)
    {number:, **sides, state: active ? :active : :planned, side: (selected.side.to_sym if active)}
  end

  def exercises_and_supersets(workout)
    [count_of(workout.exercises_count, "exercise"),
      (count_of(workout.supersets_count, "superset") if workout.supersets_count.positive?)].compact.join(" · ")
  end

  # Within a line, so "today" but "Wed 16 Dec"
  def scheduled_day(workout)
    text = day(workout.scheduled_on)
    %w[Today Tomorrow].include?(text) ? text.downcase : text
  end
end
