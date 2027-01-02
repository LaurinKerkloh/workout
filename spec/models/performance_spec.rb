RSpec.describe Performance do
  let(:workout) { workouts.full_body_a }

  def performance(name) = workout.performances.find { it.exercise.name == name }

  def targets(performance) = performance.reload.sets.map { [it.number, it.side, it.reps, it.seconds, it.weight&.to_f] }

  describe "#superset_slot" do
    it "combines letter and position" do
      expect(workout.performances.map(&:superset_slot)).to eq([nil, "A1", "A2", nil, nil])
    end
  end

  describe "#last_performance" do
    it "finds the exercise in the last completed workout" do
      expect(performance("Bench press").last_performance.workout).to eq(workouts.last_full_body_a)
    end

    it "is nil when the exercise was never done" do
      expect(performance("Dip").last_performance).to be_nil
    end

    it "is one of the same user, in every way it's looked up", :aggregate_failures do
      expect(users.robin.workouts.completed.sole.started_at).to be > workouts.last_full_body_a.started_at
      bench_press = performance("Bench press")

      expect(described_class.preload_last([bench_press]).first.last_performance.workout).to eq(workouts.last_full_body_a)
      expect(bench_press.swap_options.to_h[exercises.bench_press].workout).to eq(workouts.last_full_body_a)
      expect(workout.add_exercise!(exercises.bench_press).sets.map(&:weight)).to eq([57.5] * 3)
    end

    it "is looked up per user for workouts of several" do
      both = [workout, workouts.robins_push].map { |plan| plan.performances.first }

      expect(described_class.preload_last(both).map { it.last_performance.workout }).to eq([workouts.last_full_body_a, workouts.robins_last_push])
    end

    it "takes the most recent one" do
      newer = build_workout(performance_of(exercises.bench_press, {reps: 5, weight: 62.5}))
      complete_workout(newer, started_at: 1.day.ago, minutes: 5)

      expect(performance("Bench press").last_performance.workout).to eq(newer)
    end

    it "ignores performances where every set was skipped" do
      skipped = build_workout(performance_of(exercises.bench_press, {reps: 5}), performance_of(exercises.dip, {reps: 5}))
      complete_workout(skipped, started_at: 1.day.ago, minutes: 5)
      ExerciseSet.where(performance: skipped.performances.first).update_all(status: "skipped", completed_at: nil)

      expect(performance("Bench press").last_performance.workout).to eq(workouts.last_full_body_a)
    end

    it "looks back from the workout itself, not from today" do
      later = build_workout(performance_of(exercises.bench_press, {reps: 5}))
      complete_workout(later, started_at: 1.day.ago, minutes: 5)

      expect(workouts.last_full_body_a.performances.first.last_performance).to be_nil
    end

    it "is looked up once for a whole workout, including nothing found" do
      described_class.preload_last(workout.performances)

      expect(count_queries { workout.performances.each(&:last_performance) }).to eq(0)
    end
  end

  describe "#last_set_for" do
    it "matches the number" do
      bench_press = performance("Bench press")

      expect(bench_press.last_set_for(bench_press.sets.second)).to have_attributes(number: 2, weight: 57.5)
    end

    it "matches the side" do
      last = build_workout(performance_of(exercises.bulgarian_split_squat, {side: "left", reps: 9}, {side: "right", reps: 7}))
      complete_workout(last, started_at: 1.day.ago, minutes: 5)
      split_squat = performance("Bulgarian split squat")

      expect(split_squat.sets.map { split_squat.last_set_for(it)&.reps }).to eq([9, 7, nil, nil])
    end

    it "leaves out skipped sets" do
      plank = performance("Plank")
      plank.add_set!

      expect(plank.sets.map { plank.last_set_for(it)&.seconds }).to eq([40, nil])
    end
  end

  describe "#add_set!" do
    it "repeats the last set" do
      performance("Bench press").add_set!

      expect(targets(performance("Bench press")).last).to eq([3, "both", 8, nil, 60.0])
    end

    it "adds both sides of a unilateral exercise" do
      expect(performance("Bulgarian split squat").add_set!.map { [it.number, it.side] }).to eq([[3, "left"], [3, "right"]])
    end

    it "starts with defaults when there are no sets" do
      empty = build_workout(performance_of(exercises.plank)).performances.first
      empty.add_set!

      expect(targets(empty)).to eq([[1, "both", nil, 30, nil]])
    end

    it "stops at the limit" do
      full = build_workout(performance_of(exercises.dip, *Array.new(30) { {reps: 1} })).performances.first

      expect { full.add_set! }.to raise_error(ActiveRecord::RecordInvalid)
    end
  end

  describe "#apply_to_all!" do
    it "copies the values to the other planned sets only" do
      bench_press = workout.start!.performances.first
      bench_press.add_set!
      bench_press.sets.first.log!
      bench_press.apply_to_all!(bench_press.sets.second.tap { it.update!(reps: 5, weight: 70) })

      expect(targets(bench_press).map { it.values_at(2, 4) }).to eq([[8, 60.0], [5, 70.0], [5, 70.0]])
    end
  end

  describe "#swap_exercise!" do
    it "keeps the targets for a similar exercise" do
      performance("Bench press").swap_exercise!(exercises.incline_bench_press)

      expect(targets(performance("Incline bench press"))).to eq([[1, "both", 8, nil, 60.0], [2, "both", 8, nil, 60.0]])
    end

    it "splits sets into sides for a unilateral exercise" do
      performance("Dip").swap_exercise!(exercises.reverse_lunge)

      expect(targets(performance("Reverse lunge"))).to eq([[1, "left", 8, nil, nil], [1, "right", 8, nil, nil]])
    end

    it "merges sides for a bilateral exercise" do
      performance("Bulgarian split squat").swap_exercise!(exercises.back_squat)

      expect(targets(performance("Back squat"))).to eq([[1, "both", 10, nil, 16.0], [2, "both", 10, nil, 16.0]])
    end

    it "keeps assistance only for an assistable exercise", :aggregate_failures do
      assisted = build_workout(performance_of(exercises.pull_up, {reps: 8, weight: -27})).performances.first

      assisted.swap_exercise!(exercises.chin_up)
      expect(targets(assisted)).to eq([[1, "both", 8, nil, -27.0]])
      assisted.swap_exercise!(exercises.lat_pulldown)
      expect(targets(assisted)).to eq([[1, "both", 8, nil, nil]])
    end

    it "uses default seconds and no weight for an unweighted timed exercise" do
      performance("Bench press").swap_exercise!(exercises.plank)

      expect(targets(workout.reload.performances.first)).to eq([[1, "both", nil, 30, nil], [2, "both", nil, 30, nil]])
    end

    it "uses default reps when coming from a timed exercise" do
      performance("Plank").swap_exercise!(exercises.dip)

      expect(targets(workout.reload.performances.last)).to eq([[1, "both", 10, nil, nil]])
    end

    it "changes laterality and measure together" do
      performance("Bench press").swap_exercise!(exercises.side_plank)

      expect(targets(performance("Side plank")).map { it.values_at(0, 1, 3) })
        .to eq([[1, "left", 30], [1, "right", 30], [2, "left", 30], [2, "right", 30]])
    end

    it "switches the last-time values" do
      dip = performance("Dip")
      expect { dip.swap_exercise!(exercises.bench_press) }.to change { dip.last_performance&.workout }.to(workouts.last_full_body_a)
    end

    it "isn't allowed once a set is done" do
      bench_press = workout.start!.performances.first
      bench_press.sets.first.log!

      expect { bench_press.swap_exercise!(exercises.dip) }.to raise_error(Workout::NotAllowed)
    end
  end

  describe "after the workout" do
    subject(:performance) { workouts.last_full_body_a.performances.first }

    it "still takes notes for next time" do
      performance.update!(next_time_notes: " Hold 60 kg. ")

      expect(performance.reload.next_time_notes).to eq("Hold 60 kg.")
    end

    it "refuses other changes" do
      expect { performance.update!(rest_between_sets: 10) }.to raise_error(Workout::NotAllowed)
    end
  end
end
