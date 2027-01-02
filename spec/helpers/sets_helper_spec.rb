RSpec.describe SetsHelper do
  before { helper.extend(FormattingHelper) }

  def sets(*values, status: :done, **shared)
    values.map.with_index(1) { |reps, number| ExerciseSet.new(number:, reps:, status:, **shared) }
  end

  it "lists what was done with one weight" do
    expect(helper.sets_log(sets(8, 8, 7, weight: 57.5))).to eq("8, 8, 7 × 57.5 kg")
  end

  it "lists mixed weights per set" do
    mixed = [ExerciseSet.new(number: 1, reps: 8, weight: 60, status: :done), ExerciseSet.new(number: 2, reps: 6, weight: 62.5, status: :done)]
    expect(helper.sets_log(mixed)).to eq("8 × 60, 6 × 62.5 kg")
  end

  it "lists assisted, bodyweight and weighted sets", :aggregate_failures do
    assisted = sets(8, 8, weight: -27)
    expect(helper.sets_log(assisted)).to eq("8, 8 × −27 kg")
    expect(helper.sets_log([assisted.first, ExerciseSet.new(number: 2, reps: 5, status: :done)])).to eq("8 × −27 kg, 5 reps")
    expect(helper.sets_weight(assisted + sets(8, weight: -18))).to eq("−27 to −18 kg")
  end

  it "lists bodyweight sets as reps and leaves out skipped sets" do
    expect(helper.sets_log(sets(8, 6) + sets(5, status: :skipped))).to eq("8, 6 reps")
  end

  it "takes the weaker side of unilateral sets" do
    pair = [ExerciseSet.new(number: 1, side: :left, reps: 9, weight: 16, status: :done), ExerciseSet.new(number: 1, side: :right, reps: 10, weight: 16, status: :done)]
    expect(helper.sets_log(pair)).to eq("9 L/R × 16 kg")
  end

  it "shortens the plan", :aggregate_failures do
    expect(helper.sets_target(sets(6, 8, 8))).to eq("3 × 6–8")
    expect(helper.sets_target([ExerciseSet.new(number: 1, seconds: 45)])).to eq("1 × 0:45")
    expect(helper.sets_weight(sets(5, 5, weight: 80))).to eq("80 kg")
    expect(helper.sets_weight(sets(5))).to be_nil
  end
end
