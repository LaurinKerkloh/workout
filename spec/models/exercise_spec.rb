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
end
