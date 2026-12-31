RSpec.describe Workout do
  let(:workout) { workouts.full_body_a }

  describe "validations" do
    it "requires a user" do
      expect(described_class.new(name: "Legs").tap(&:validate).errors.attribute_names).to eq([:user])
    end

    it "requires a name" do
      expect(users.laurin.workouts.new(name: " ")).not_to be_valid
    end

    it "rejects an unknown status" do
      expect(users.laurin.workouts.new(name: "Legs", status: "archived")).not_to be_valid
    end
  end

  describe ".for_list" do
    it "shows in progress, drafts, planned by date and completed newest first" do
      {"Someday" => nil, "Tomorrow" => Date.tomorrow}.each { |name, date| build_workout(name:, scheduled_on: date) }
      build_workout(name: "Now").start!
      complete_workout(build_workout(performance_of(exercises.dip, {reps: 1}), name: "Long ago"), started_at: 1.year.ago, minutes: 5)

      expect(users.laurin.workouts.for_list.map(&:name))
        .to eq(["Now", "Full body B", "Full body A", "Tomorrow", "Someday", "Full body A", "Long ago"])
    end

    it "loads everything a row shows, however many there are" do
      show = -> { described_class.for_list.each { [it.sets_count, it.done_sets_count, it.exercises_count, it.supersets_count, it.estimated_duration] } }
      before = count_queries(&show)
      3.times { workout.copy! }

      expect(count_queries(&show)).to eq(before)
    end
  end

  describe "tree" do
    def walk(workout)
      Performance.preload_last(workout.performances)
      workout.performances.each do |performance|
        performance.superset_slot
        [performance.exercise.primary_muscles, performance.exercise.exercise_group.name, performance.last_performance&.workout]
        performance.sets.each { performance.last_set_for(it) }
      end
      workout.sets.each { workout.rest_after(it)&.next_set&.exercise }
      workout.superset_items.each { [it.superset_letter, it.superset.rounds, it.sets_count] }
    end

    it "takes the same number of queries for a workout twice the size" do
      big = build_workout(*2.times.flat_map { WorkoutBuilder.serialize(workout)["items"] })
      queries = [workout, big].map { |record| count_queries { walk(described_class.with_tree.find(record.id)) } }

      expect(queries.uniq).to contain_exactly(be <= 16)
    end

    it "is preloaded on first use without with_tree, too" do
      record = described_class.find(workout.id)

      expect(count_queries { walk(record) }).to be <= 16
    end

    it "lists performances in tree order" do
      expect(workout.performances.map { it.exercise.name })
        .to eq(["Bench press", "Pull-up", "Dip", "Bulgarian split squat", "Plank"])
    end
  end

  describe "#sets" do
    it "goes through supersets round by round and left before right" do
      expect(workout.sets.map { describe_set(it) }).to eq([
        "Bench press 1", "Bench press 2", "Pull-up 1", "Dip 1", "Pull-up 2",
        "Bulgarian split squat 1 left", "Bulgarian split squat 1 right",
        "Bulgarian split squat 2 left", "Bulgarian split squat 2 right", "Plank 1"
      ])
    end

    it "does both sides before the next exercise of a superset" do
      pallof_press = performance_of(exercises.pallof_press, {reps: 10}, {reps: 10})
      dip = performance_of(exercises.dip, {reps: 8}, {reps: 8}, {reps: 8})

      expect(build_workout({type: "superset", items: [pallof_press, dip]}).sets.map { describe_set(it) }).to eq([
        "Pallof press 1 left", "Pallof press 1 right", "Dip 1", "Pallof press 2 left", "Pallof press 2 right", "Dip 2", "Dip 3"
      ])
    end
  end

  describe "counts" do
    it "counts exercises and supersets" do
      expect(workout).to have_attributes(exercises_count: 5, supersets_count: 1)
    end

    it "counts left and right as one set, done when both are" do
      workout.start!
      log_until(workout, "Bulgarian split squat 1 left")

      expect { workout.sets[6].log! }.to change(workout, :done_sets_count).from(5).to(6)
    end

    it "counts skipped sets apart from done ones" do
      expect(workouts.last_full_body_a).to have_attributes(sets_count: 5, done_sets_count: 4, skipped_sets_count: 1)
    end
  end

  describe "#next_step and #step_after" do
    it "skips what is done or skipped" do
      workout.start!
      workout.sets.first.log!
      workout.sets.second.skip!

      expect(describe_set(workout.next_step)).to eq("Pull-up 1")
    end

    it "is nil at the end" do
      expect([workouts.last_full_body_a.next_step, workout.step_after(workout.sets.last)]).to eq([nil, nil])
    end

    it "finds the next planned set after a given one" do
      expect(describe_set(workout.step_after(workout.sets[3]))).to eq("Pull-up 2")
    end
  end

  describe "#estimated_duration" do
    it "adds up work and rests" do
      estimate = build_workout(performance_of(exercises.dip, {reps: 8}, {reps: 8}, rest_between_sets: 60, rest_after_seconds: 90),
        performance_of(exercises.plank, {seconds: 45}))

      expect(estimate.estimated_duration).to eq(40 + 60 + 40 + 90 + 45)
    end

    it "is 0 without sets" do
      expect(build_workout.estimated_duration).to eq(0)
    end
  end

  describe "#duration" do
    it "is the total once completed" do
      expect(workouts.last_full_body_a.duration).to eq(30.minutes)
    end

    it "runs while in progress" do
      workout.start!

      travel(5.minutes) { expect(workout.duration).to be_within(1).of(300) }
    end

    it "is nil before the start" do
      expect(workout.duration).to be_nil
    end
  end

  it "deletes everything with it, even when completed" do
    deleted = [workout, workouts.last_full_body_a].each(&:destroy!).map(&:id)

    expect([Item.where(workout_id: deleted).count, Performance.count, ExerciseSet.count])
      .to eq([0, Item.performances.count, described_class.all.sum { it.sets.size }])
  end
end
