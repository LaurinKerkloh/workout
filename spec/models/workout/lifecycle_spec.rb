RSpec.describe Workout::Lifecycle do
  let(:workout) { workouts.full_body_a }

  describe "#approve!" do
    it "plans a draft" do
      expect(workouts.full_body_b.approve!.reload).to be_planned
    end

    it "refuses anything else" do
      [workout, workouts.last_full_body_a].each do |other|
        expect { other.approve! }.to raise_error(Workout::NotAllowed)
      end
    end
  end

  describe "#start!" do
    it "starts a planned workout" do
      expect(workout.start!.reload).to be_in_progress
    end

    it "refuses drafts, completed workouts and starting twice" do
      workout.start!

      [workout, workouts.full_body_b, workouts.last_full_body_a].each do |other|
        expect { other.start! }.to raise_error(Workout::NotAllowed)
      end
    end

    it "refuses a second workout in progress" do
      other = workout.copy!
      workout.start!

      expect { other.start! }.to raise_error(Workout::NotAllowed, "Another workout is in progress")
    end

    it "is backed by the database" do
      other = workout.copy!
      workout.start!

      expect { other.update_columns(started_at: Time.current) }.to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "lets two users train at the same time" do
      [workout, workouts.robins_push].each(&:start!)

      expect(Workout.in_progress).to contain_exactly(workout, workouts.robins_push)
    end
  end

  describe "#finish!" do
    it "skips what is left and ends with the last set" do
      workout.start!
      set = travel(10.minutes) { workout.sets.first.tap(&:log!) }
      workout.finish!

      expect(workout.reload).to have_attributes(status: "completed", ended_at: set.reload.completed_at, skipped_sets_count: 7)
    end

    it "ends now without done sets" do
      workout.start!

      freeze_time { expect(workout.finish!.ended_at).to eq(Time.current) }
    end

    it "saves notes for next time, also with string ids" do
      performance = workout.start!.performances.first
      workout.finish!(notes: {performance.id.to_s => "Hold 60 kg."})

      expect(performance.reload.next_time_notes).to eq("Hold 60 kg.")
    end

    it "refuses notes for another workout and stays in progress", :aggregate_failures do
      workout.start!
      foreign = workouts.last_full_body_a.performances.first

      expect { workout.finish!(notes: {foreign.id => "?"}) }.to raise_error(ActiveRecord::RecordNotFound)
      expect(workout.reload).to be_in_progress
    end

    it "refuses workouts that aren't in progress" do
      [workout, workouts.last_full_body_a].each do |other|
        expect { other.finish! }.to raise_error(Workout::NotAllowed)
      end
    end
  end

  describe "#copy!" do
    def plan(workout)
      read_only = %w[id performance_id status completed_at started_at ended_at next_time_notes scheduled_on]
      strip = lambda do |value|
        case value
        when Hash then value.except(*read_only).transform_values(&strip)
        when Array then value.map(&strip)
        else value
        end
      end
      strip.call(WorkoutBuilder.serialize(workout))
    end

    it "belongs to the owner of the original" do
      expect(workouts.robins_push.copy!.user).to eq(users.robin)
    end

    it "copies the whole tree" do
      expect(plan(workout.copy!)).to eq(plan(workout))
    end

    it "plans all sets of a completed workout again, with the values as done" do
      copy = workouts.last_full_body_a.copy!

      expect(copy.sets.map { [it.status, it.completed_at, it.reps || it.seconds] })
        .to eq([8, 8, 7, 40, 45].map { ["planned", nil, it] })
    end

    it "starts as a planned workout without a date" do
      expect(workout.copy!).to have_attributes(status: "planned", scheduled_on: nil, started_at: nil, ended_at: nil)
    end

    it "leaves the notes of the performances behind" do
      workout.performances.each { it.update!(notes: "Slow", next_time_notes: "Faster") }

      expect(workout.copy!.performances.flat_map { [it.notes, it.next_time_notes] }).to all(be_nil)
    end
  end
end
