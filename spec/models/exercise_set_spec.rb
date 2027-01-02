RSpec.describe ExerciseSet do
  let(:workout) { workouts.full_body_a }
  let(:set) { workout.sets.first }

  describe "validations" do
    it "bounds the values" do
      set.assign_attributes(reps: -1, weight: 5000)

      expect(set.tap(&:validate).errors.attribute_names).to contain_exactly(:reps, :weight)
    end

    it "takes assistance only for an assistable exercise", :aggregate_failures do
      pull_up = workout.sets.find { it.exercise == exercises.pull_up }

      expect(pull_up.tap { it.weight = -27 }).to be_valid
      expect(pull_up.tap { it.weight = -2001 }).not_to be_valid
      expect(set.tap { it.weight = -27 }).not_to be_valid
    end

    it "takes only both sides for a bilateral exercise" do
      expect { set.side = "left" }.to change(set, :valid?).to(false)
    end

    it "takes only left or right for a unilateral exercise" do
      left = workout.sets.find(&:left_side?)

      expect { left.side = "both" }.to change(left, :valid?).to(false)
    end

    it "takes only the measure of the exercise" do
      set.assign_attributes(reps: nil, seconds: 30)

      expect(set.tap(&:validate).errors.attribute_names).to contain_exactly(:reps, :seconds)
    end

    it "is unique per number and side in the database" do
      expect { set.dup.save! }.to raise_error(ActiveRecord::RecordNotUnique)
    end
  end

  describe "#log!" do
    before { workout.start! }

    it "marks the target as done now" do
      freeze_time do
        set.log!

        expect(set.reload).to have_attributes(status: "done", completed_at: Time.current, reps: 8, weight: 60)
      end
    end

    it "changes only the given values" do
      set.log!(reps: 7, weight: "")

      expect(set.reload).to have_attributes(reps: 7, weight: 60)
    end

    it "keeps the time when logged again" do
      set.log!

      expect { travel(1.minute) { set.log!(reps: 6) } }.not_to change { set.reload.completed_at }
    end

    it "keeps the time of a set another request logged in the meantime" do
      stale = described_class.find(set.id)
      set.log!

      expect { travel(1.minute) { stale.log! } }.not_to change { set.reload.completed_at }
    end

    it "isn't allowed before the workout starts" do
      expect { workouts.full_body_b.sets.first.log! }.to raise_error(Workout::NotAllowed)
    end
  end

  describe "#undo!" do
    it "plans the set again and keeps the values" do
      workout.start!
      set.log!(reps: 7)
      set.undo!

      expect(set.reload).to have_attributes(status: "planned", completed_at: nil, reps: 7)
    end
  end

  describe "#skip!" do
    it "has no completed_at, even after logging" do
      workout.start!
      set.log!
      set.skip!

      expect(set.reload).to have_attributes(status: "skipped", completed_at: nil)
    end
  end

  describe "#destroy" do
    def numbers(name)
      workout.reload.performances.find { it.exercise.name == name }.sets.map { [it.number, it.side] }
    end

    it "moves later sets up" do
      set.destroy!

      expect(numbers("Bench press")).to eq([[1, "both"]])
    end

    it "takes the other side with it" do
      workout.sets.find(&:right_side?).destroy!

      expect(numbers("Bulgarian split squat")).to eq([[1, "left"], [1, "right"]])
    end
  end

  it "can't change in a completed workout" do
    done = workouts.last_full_body_a.sets.first

    [-> { done.update!(reps: 1) }, -> { done.undo! }, -> { done.destroy! }].each do |change|
      expect(&change).to raise_error(Workout::NotAllowed)
    end
  end

  it "takes 0 kg as bodyweight" do
    set = build_workout(performance_of(exercises.bench_press, {reps: 8, weight: 60})).sets.first
    set.update!(weight: "0")
    expect(set.reload.weight).to be_nil
  end
end
