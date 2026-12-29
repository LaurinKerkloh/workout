RSpec.describe Workout::Editing do
  let(:workout) { workouts.full_body_a }

  def sets(item) = item.sets.map { [it.number, it.side, it.reps, it.seconds, it.weight&.to_f, it.status] }

  describe "#add_exercise!" do
    it "takes over the sets done last time" do
      expect(sets(workout.add_exercise!(exercises.plank))).to eq([[1, "both", nil, 40, nil, "planned"]])
    end

    it "uses three default sets for a new exercise", :aggregate_failures do
      item = workout.add_exercise!(exercises.dip)

      expect(sets(item)).to eq([1, 2, 3].map { [it, "both", 8, nil, nil, "planned"] })
      expect(item.performance.rest_between_sets).to eq(120)
    end

    it "uses seconds and both sides where needed" do
      expect(sets(workout.add_exercise!(exercises.side_plank)).first(2))
        .to eq([[1, "left", nil, 30, nil, "planned"], [1, "right", nil, 30, nil, "planned"]])
    end

    it "goes to the end of the parent" do
      section = workout.top_level_items.last
      item = workout.add_exercise!(exercises.dip, parent: section)

      expect(section.children.last).to eq(item)
    end

    it "stops at the item limit" do
      stub_const("Workout::Editing::MAX_ITEMS", 8)

      expect { workout.add_exercise!(exercises.dip) }.to raise_error(Workout::NotAllowed)
    end
  end

  it "adds a section at the end" do
    expect(workout.add_section!("Core")).to have_attributes(position: 3, section: have_attributes(name: "Core"))
  end

  it "adds a superset with its exercises" do
    item = workout.add_superset!([exercises.dip, exercises.pull_up], parent: workout.top_level_items.last)

    expect(item.performances.map(&:superset_slot)).to eq(%w[B1 B2])
  end

  it "stays possible while in progress" do
    expect { workout.start!.add_exercise!(exercises.dip) }.to change(workout, :exercises_count).by(1)
  end

  it "isn't possible once completed" do
    completed = workouts.last_full_body_a
    item = completed.top_level_items.first
    changes = [-> { completed.add_section!("Core") }, -> { item.performance.add_set! }, -> { item.destroy! },
      -> { item.move_to!(parent: nil, position: 2) }]

    changes.each { |change| expect(&change).to raise_error(Workout::NotAllowed) }
  end
end
