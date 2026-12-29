RSpec.describe Superset do
  subject(:superset) { workouts.full_body_a.superset_items.first.superset }

  it "has as many rounds as its longest exercise has sets" do
    expect(superset.rounds_count).to eq(2)
  end

  it "aligns the rounds with the performances" do
    expect(superset.rounds.map { |round| round.map { |sets| sets.map { describe_set(it) } } })
      .to eq([[["Pull-up 1"], ["Dip 1"]], [["Pull-up 2"], []]])
  end

  it "has no rounds without exercises" do
    empty = workouts.full_body_a.add_superset!([])

    expect([empty.superset.rounds_count, empty.superset.rounds]).to eq([0, []])
  end
end
