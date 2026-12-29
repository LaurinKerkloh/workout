RSpec.describe "Exercise library" do # rubocop:disable RSpec/DescribeClass
  def seed_library = load(Rails.root.join("db/library.rb"))

  it "can be seeded again without duplicates" do
    expect { seed_library }.not_to change { [MuscleGroup.count, ExerciseGroup.count, Exercise.count, ExerciseMuscle.count] }
  end

  it "keeps what was edited" do
    exercises.bench_press.update!(about: "Mine")
    seed_library

    expect(exercises.bench_press.about).to eq("Mine")
  end
end
