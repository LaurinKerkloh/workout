RSpec.describe WorkoutBuilder do
  def create(items, **attributes)
    described_class.create!({name: "Test", items:, **attributes}, user: users.laurin, status: :draft)
  end

  let(:dip) { performance_of(exercises.dip, {reps: 8}) }

  describe ".create!" do
    let(:json) do
      <<~JSON
        {"name": "Legs", "scheduled_on": "2026-12-16", "items": [{"type": "section", "name": "Main", "rest_after_seconds": 30, "items": [
          {"type": "superset", "rest_between_rounds": 90, "items": [
            {"type": "performance", "exercise_id": #{exercises.dip.id}, "rest_between_sets": 60, "notes": "Slow", "sets": [{"reps": 5, "weight": 2.5}]}]}]}]}
      JSON
    end

    it "builds the tree from JSON", :aggregate_failures do
      workout = described_class.create!(JSON.parse(json), user: users.laurin, status: "draft")

      expect(workout).to have_attributes(name: "Legs", status: "draft", scheduled_on: Date.new(2026, 12, 16))
      expect(workout.performances.first).to have_attributes(superset_slot: "A1", rest_between_sets: 60, notes: "Slow")
    end

    it "numbers the sets of a unilateral exercise by pairs" do
      sets = [{side: "left", reps: 1}, {side: "right", reps: 2}, {reps: 3}, {side: "right", reps: 4}, {side: "left", reps: 5}]
      workout = create([performance_of(exercises.pallof_press, *sets)])

      expect(workout.sets.map { [it.number, it.side, it.reps] })
        .to eq([[1, "left", 1], [1, "right", 2], [2, "left", 3], [2, "right", 3], [3, "left", 5], [3, "right", 4]])
    end

    it "round-trips through serialize and JSON" do
      original = described_class.serialize(workouts.full_body_a)
      copy = described_class.create!(JSON.parse(original.to_json), user: users.laurin, status: :planned)

      expect(copy.sets.map { [describe_set(it), it.targets] })
        .to eq(workouts.full_body_a.sets.map { [describe_set(it), it.targets] })
    end

    it "saves nothing when something is wrong" do
      expect { create([dip, {type: "section", name: ""}]) }.to raise_error(described_class::Invalid)
        .and not_change { [Workout.count, Item.count, Performance.count] }
    end

    it "only creates drafts and planned workouts" do
      expect { described_class.create!({name: "Test"}, user: users.laurin, status: "completed") }.to raise_error(described_class::Invalid, /status/)
    end
  end

  describe "errors" do
    def section(*items) = {type: "section", name: "Main", items:}

    def one_sided(*sets) = performance_of(exercises.pallof_press, *sets)

    def bench(set) = performance_of(exercises.bench_press, {reps: 5}, set)

    {
      "an unknown exercise" => [-> { [dip, section(dip.merge(exercise_id: 99_999))] }, "items[1].items[0].exercise_id: unknown exercise 99999"],
      "an exercise id of the wrong type" => [-> { [dip.merge(exercise_id: {gt: 0})] }, /\Aitems\[0\]\.exercise_id: unknown exercise/],
      "a huge exercise id" => [-> { [dip.merge(exercise_id: 2**80)] }, /\Aitems\[0\]\.exercise_id: unknown exercise/],
      "a missing exercise id" => [-> { [dip.except(:exercise_id)] }, "items[0].exercise_id: is required"],
      "missing sets" => [-> { [dip.except(:sets)] }, "items[0].sets: is required"],
      "an unknown type" => [-> { [{type: "circuit"}] }, "items[0].type: must be section, superset or performance here"],
      "a section in a section" => [-> { [section(section)] }, "items[0].items[0].type: must be superset or performance here"],
      "a superset in a superset" => [-> { [{type: "superset", items: [{type: "superset"}]}] }, "items[0].items[0].type: must be performance here"],
      "items in a performance" => [-> { [dip.merge(items: [])] }, "items[0].items: unknown key"],
      "an unknown item key" => [-> { [section.merge(workout_id: 1)] }, "items[0].workout_id: unknown key"],
      "an unknown set key" => [-> { [bench({kg: 5})] }, "items[0].sets[1].kg: unknown key"],
      "an invalid rest" => [-> { [dip.merge(rest_after_seconds: -5)] }, /\Aitems\[0\]\.rest_after_seconds: must be in/],
      "a rest of the wrong type" => [-> { [dip.merge(rest_between_sets: "90")] }, "items[0].rest_between_sets: must be a whole number"],
      "a weight of the wrong type" => [-> { [bench({reps: 5, weight: "heavy"})] }, "items[0].sets[1].weight: must be a number"],
      "a negative weight" => [-> { [bench({reps: 5, weight: -1})] }, /\Aitems\[0\]\.sets\[1\]\.weight: can't be negative/],
      "a set without reps" => [-> { [bench({weight: 5})] }, "items[0].sets[1].reps: can't be blank"],
      "a side for a bilateral exercise" => [-> { [bench({side: "left", reps: 5})] }, "items[0].sets[1].side: must be both for Bench press"],
      "a missing last side" => [-> { [one_sided({reps: 5}, {side: "left", reps: 5})] }, "items[0].sets[1]: needs a set for the right side too"],
      "a missing side in between" => [-> { [one_sided({side: "right", reps: 5}, {reps: 5})] }, "items[0].sets[0]: needs a set for the left side too"],
      "an item that isn't an object" => [-> { ["Bench press"] }, "items[0]: must be an object"],
      "items that aren't a list" => [-> { {type: "section"} }, "items: must be a list"],
      "too many sets" => [-> { [performance_of(exercises.dip, *Array.new(31) { {reps: 1} })] }, "items[0].sets: an exercise can have at most 30 sets"]
    }.each do |description, (items, message)|
      it "names the path for #{description}" do
        expect { create(instance_exec(&items)) }.to raise_error(described_class::Invalid, message)
      end
    end

    it "limits the number of items, nested ones included" do
      sections = Array.new(51) { section({type: "superset"}) }

      expect { create(sections) }.to raise_error(described_class::Invalid, "items[50]: a workout can have at most 100 items")
    end

    it "names workout attributes" do
      [[{name: nil}, /\Aname: /], [{scheduled_on: "2026-02-31"}, /\Ascheduled_on: /], [{user_id: 1}, "user_id: unknown key"], [{notes: 5}, /\Anotes: /]]
        .each do |attributes, message|
          expect { create([], **attributes) }.to raise_error(described_class::Invalid, message)
        end
    end

    it "rejects something other than an object" do
      expect { described_class.create!([], user: users.laurin, status: :draft) }.to raise_error(described_class::Invalid)
    end
  end

  describe ".replace!" do
    let(:workout) { workouts.full_body_a }

    it "changes only what is given", :aggregate_failures do
      expect { described_class.replace!(workout, {name: "New", scheduled_on: nil}) }.not_to change { workout.reload.sets.size }
      expect(workout).to have_attributes(name: "New", scheduled_on: nil)
    end

    it "replaces the items", :aggregate_failures do
      described_class.replace!(workout, {items: [dip]})

      expect(workout.sets.map { describe_set(it) }).to eq(["Dip 1"])
      expect(Item.where(workout:).pluck(:position)).to eq([1])
    end

    it "keeps the old items when the new ones are invalid" do
      expect { described_class.replace!(workout, {items: [{type: "circuit"}]}) }.to raise_error(described_class::Invalid)
        .and not_change { workout.reload.sets.size }
    end

    it "refuses completed workouts" do
      expect { described_class.replace!(workouts.last_full_body_a, {name: "New"}) }.to raise_error(Workout::NotAllowed)
    end

    it "refuses to throw away logged sets" do
      workout.start!.sets.first.log!

      expect { described_class.replace!(workout, {items: [dip]}) }.to raise_error(Workout::NotAllowed)
    end
  end

  describe ".serialize" do
    it "adds ids, names and what was done", :aggregate_failures do
      performance = described_class.serialize(workouts.last_full_body_a)["items"].first

      expect(performance).to include("exercise" => "Bench press", "next_time_notes" => "Go to 60 kg.")
      expect(performance["sets"].last).to include("number" => 3, "status" => "done", "reps" => 7, "weight" => 57.5, "completed_at" => be_a(String))
    end
  end
end
