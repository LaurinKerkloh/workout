RSpec.describe Workout::Doing do
  let(:workout) { workouts.full_body_a.tap(&:start!) }

  describe "#rest_after_round" do
    def rest_after_round(description)
      workout.rest_after_round(workout.sets.find { describe_set(it) == description })&.seconds
    end

    it "looks past the other exercises of the round and the other side", :aggregate_failures do
      expect(rest_after_round("Bench press 1")).to eq(120)
      expect(rest_after_round("Pull-up 1")).to eq(90)
      expect(rest_after_round("Pull-up 2")).to eq(100)
      expect(rest_after_round("Bulgarian split squat 1 left")).to eq(80)
      expect(rest_after_round("Plank 1")).to be_nil
    end
  end

  describe "#current_rest" do
    it "follows the set logged last, not the last one in order" do
      bench, second = workout.sets
      travel_to(2.minutes.ago) { second.log! }
      bench.log!

      expect(workout.current_rest).to have_attributes(started_at: bench.completed_at, over?: false)
    end

    it "is none before the first set" do
      expect(workout.current_rest).to be_nil
    end
  end

  describe "#previous_step" do
    it "is none at the start" do
      expect(workout.previous_step).to be_nil
    end

    it "is the set before the next one, done or skipped", :aggregate_failures do
      first, second = workout.sets

      expect { first.log! }.to change(workout, :previous_step).to(first)
      expect { second.skip! }.to change(workout, :previous_step).to(second)
    end
  end

  it "counts what is trained as one, without sections" do
    expect(workout.blocks.map(&:sets_count)).to eq([2, 3, 2, 1])
  end
end
