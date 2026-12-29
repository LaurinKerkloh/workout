RSpec.describe Exercise do
  subject(:exercise) { described_class.new(name: "Zercher squat", laterality: "bilateral", measure: "reps", weighted: true) }

  it "is valid without a group" do
    expect(exercise).to be_valid
  end

  it "requires a name that isn't taken, whatever the case" do
    exercise.name = "bench PRESS"

    expect(exercise).not_to be_valid
  end

  it "rejects unknown enum values as validation errors" do
    exercise.assign_attributes(laterality: "sideways", measure: "miles")

    expect(exercise.tap(&:validate).errors.attribute_names).to contain_exactly(:laterality, :measure)
  end

  it "splits its muscles by role" do
    bench_press = exercises.bench_press

    expect([bench_press.primary_muscles, bench_press.secondary_muscles].map { |muscles| muscles.map(&:name) })
      .to eq([["Chest"], ["Triceps", "Front delts"]])
  end

  it "keeps laterality and measure once it's used in a workout" do
    exercises.bench_press.tap do |used|
      expect(used.update(laterality: "unilateral", measure: "time")).to be(false)
    end
  end

  it "can change laterality while it's unused" do
    expect(exercises.leg_press.update(laterality: "unilateral")).to be(true)
  end

  it "can't be deleted while a workout uses it" do
    expect(exercises.bench_press.destroy).to be(false)
  end

  describe "muscles by role" do
    let(:chest) { muscle_groups.chest.id }
    let(:lats) { muscle_groups.lats.id }

    def roles(exercise) = [exercise.primary_muscles, exercise.secondary_muscles].map { |muscles| muscles.map(&:name) }

    it "replaces them, also when a muscle changes its role" do
      exercises.bench_press.update!(primary_muscle_ids: [muscle_groups.triceps.id, lats], secondary_muscle_ids: [chest])

      expect(roles(exercises.bench_press.reload)).to match([contain_exactly("Triceps", "Lats"), ["Chest"]])
    end

    it "keeps the role that isn't assigned" do
      exercises.bench_press.update!(primary_muscle_ids: [lats])

      expect(roles(exercises.bench_press)).to eq([["Lats"], ["Triceps", "Front delts"]])
    end

    it "ignores blanks and duplicates" do
      exercise.update!(primary_muscle_ids: ["", chest.to_s, chest])

      expect(roles(exercise)).to eq([["Chest"], []])
    end

    it "refuses a muscle in both roles", :aggregate_failures do
      bench_press = exercises.bench_press

      expect(bench_press.update(secondary_muscle_ids: [chest])).to be(false)
      expect(bench_press.errors[:secondary_muscle_ids]).to eq(["can't include Chest, already primary"])
      expect(roles(bench_press.reload)).to eq([["Chest"], ["Triceps", "Front delts"]])
    end

    it "refuses unknown muscles", :aggregate_failures do
      ["0", "chest", "1 OR 1=1", (2**80).to_s].each do |id|
        exercise.primary_muscle_ids = [id]

        expect(exercise).not_to be_valid
        expect(exercise.errors.attribute_names).to eq([:primary_muscle_ids])
      end
    end
  end

  describe "group by name" do
    it "finds an existing group, whatever the case" do
      exercise.update!(group_name: " leg  ISOLATION ")

      expect(exercise.exercise_group).to eq(ExerciseGroup.find_by!(name: "Leg isolation"))
    end

    it "makes a new group only when the exercise is saved", :aggregate_failures do
      exercise.assign_attributes(group_name: "Olympic lifts", name: "")
      expect { exercise.save }.not_to change(ExerciseGroup, :count)

      exercise.update!(name: "Snatch")
      expect(exercise.reload.group_name).to eq("Olympic lifts")
    end

    it "limits the length" do
      exercise.group_name = "x" * 101

      expect(exercise).not_to be_valid
    end

    it "leaves the group with a blank name" do
      exercises.leg_press.update!(group_name: " ")

      expect(exercises.leg_press.reload.exercise_group).to be_nil
    end
  end
end
