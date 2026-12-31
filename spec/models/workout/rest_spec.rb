RSpec.describe Workout::Rest do
  let(:workout) { workouts.full_body_a.start! }

  def rest_after(description)
    workout.rest_after(log_until(workout, description))
  end

  it "rests between sets" do
    expect(rest_after("Bench press 1")).to have_attributes(seconds: 120, kind: :sets, label: "Rest between sets")
  end

  it "rests after the exercise, named after the next one" do
    expect(rest_after("Bench press 2")).to have_attributes(seconds: 150, kind: :item, label: "Rest between exercises")
  end

  it "takes the exercise's own rest within a superset round" do
    expect(rest_after("Pull-up 1")).to have_attributes(seconds: 15, kind: :item, label: "Rest between exercises")
  end

  it "rests between rounds" do
    expect(rest_after("Dip 1")).to have_attributes(seconds: 90, kind: :rounds, label: "Rest between rounds")
  end

  it "rests between rounds when only one exercise is left" do
    long = build_workout({type: "superset", rest_between_rounds: 90, items: [
      performance_of(exercises.dip, {reps: 1}, {reps: 1}, {reps: 1}, rest_between_sets: 5), performance_of(exercises.pull_up, {reps: 1})
    ]})

    expect(long.start!.rest_after(log_until(long, "Dip 2"))).to have_attributes(kind: :rounds, seconds: 90)
  end

  it "takes the superset's rest after its last round" do
    expect(rest_after("Pull-up 2")).to have_attributes(seconds: 100, kind: :item, label: "Rest between exercises")
  end

  it "doesn't rest between sides" do
    expect(rest_after("Bulgarian split squat 1 left")).to be_nil
  end

  it "rests between unilateral sets after the second side" do
    expect(rest_after("Bulgarian split squat 1 right")).to have_attributes(seconds: 80, kind: :sets)
  end

  it "takes the exercise's rest when the section has none" do
    expect(rest_after("Bulgarian split squat 2 right")).to have_attributes(seconds: 70, label: "Rest between exercises")
  end

  it "prefers the section's rest when that is finished, too" do
    workout.top_level_items.first.update!(rest_after_seconds: 200)

    expect(rest_after("Bulgarian split squat 2 right").seconds).to eq(200)
  end

  it "ignores the section's rest within the section" do
    workout.top_level_items.first.update!(rest_after_seconds: 200)

    expect([rest_after("Bench press 2"), rest_after("Pull-up 2")].map(&:seconds)).to eq([150, 100])
  end

  it "is nil when the rest is 0" do
    workout.performances.first.update!(rest_between_sets: 0)

    expect(rest_after("Bench press 1")).to be_nil
  end

  it "is nil after the last set" do
    expect(rest_after("Plank 1")).to be_nil
  end

  it "is nil after a skipped set" do
    set = workout.sets.first.tap(&:skip!)

    expect(workout.rest_after(set)).to be_nil
  end

  it "leaves out skipped sets when looking for the next one" do
    workout.sets.second.skip!

    expect(rest_after("Bench press 1")).to have_attributes(seconds: 150, next_set: workout.sets.third)
  end

  it "runs from the time the set was logged" do
    freeze_time do
      expect(rest_after("Bench press 1")).to have_attributes(started_at: Time.current, ends_at: 2.minutes.from_now)
    end
  end

  it "can be asked before the set is logged" do
    expect(workout.rest_after(workout.sets.first)).to have_attributes(seconds: 120, started_at: nil, ends_at: nil)
  end

  it "works with a set that was loaded on its own" do
    set = ExerciseSet.find(workout.sets.first.id)
    set.log!

    expect(Workout.find(workout.id).rest_after(set).seconds).to eq(120)
  end
end
