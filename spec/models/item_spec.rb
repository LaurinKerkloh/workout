RSpec.describe Item do
  let(:workout) { workouts.full_body_a }
  let(:main) { workout.top_level_items.first }
  let(:superset) { main.children.second }

  def item_for(name)
    workout.performances.find { it.exercise.name == name }.item
  end

  describe "nesting" do
    def new_item(itemable, parent)
      described_class.new(workout:, itemable:, parent_item: parent)
    end

    let(:performance) { Performance.new(exercise: exercises.dip) }

    it "allows everything at the top level" do
      expect([Section.new(name: "Core"), Superset.new, performance].map { new_item(it, nil) }).to all(be_valid)
    end

    it "allows supersets and performances in a section" do
      expect([Superset.new, performance].map { new_item(it, main) }).to all(be_valid)
    end

    it "allows performances in a superset" do
      expect(new_item(performance, superset)).to be_valid
    end

    it "rejects a section in a section or superset" do
      expect([main, superset].map { new_item(Section.new(name: "Core"), it).valid? }).to eq([false, false])
    end

    it "rejects a superset in a superset" do
      expect(new_item(Superset.new, superset)).not_to be_valid
    end

    it "rejects anything in a performance" do
      expect(new_item(performance, item_for("Dip"))).not_to be_valid
    end

    it "rejects a parent from another workout" do
      other = workouts.full_body_b.add_section!("Main")

      expect(new_item(performance, other)).not_to be_valid
    end
  end

  it "rejects rests that are negative or endless" do
    expect([-1, 3601].map { main.update(rest_after_seconds: it) }).to eq([false, false])
  end

  describe "#superset_letter" do
    it "counts the supersets in workout order" do
      workout.add_superset!([exercises.dip])
      workout.add_superset!([exercises.pull_up], parent: main)

      expect(workout.superset_items.map(&:superset_letter)).to eq(%w[A B C])
    end

    it "is nil for other items" do
      expect(main.superset_letter).to be_nil
    end
  end

  describe "#move_to!" do
    def names(items) = items.map { it.performance&.exercise&.name || it.itemable_type }

    it "reorders within the parent" do
      item_for("Bulgarian split squat").move_to!(parent: main, position: 1)

      expect(names(workout.top_level_items.first.children)).to eq(["Bulgarian split squat", "Bench press", "Superset"])
    end

    it "moves into another parent and closes the gap" do
      item_for("Bench press").move_to!(parent: superset, position: 2)

      expect([main, superset].map { |item| item.children.map(&:position) }).to eq([[1, 2], [1, 2, 3]])
    end

    it "moves to the end of the top level without a position" do
      item_for("Bench press").move_to!(parent: nil)

      expect(names(workout.top_level_items)).to eq(["Section", "Section", "Bench press"])
    end

    it "clamps the position" do
      item_for("Bench press").move_to!(parent: main, position: "99")

      expect(names(main.children).last).to eq("Bench press")
    end

    it "refuses places the nesting rules forbid" do
      expect { superset.move_to!(parent: item_for("Plank"), position: 1) }.to raise_error(ActiveRecord::RecordInvalid)
    end

    it "refuses to move an item into itself" do
      expect { main.move_to!(parent: main, position: 1) }.to raise_error(ActiveRecord::RecordInvalid)
    end
  end

  describe "#destroy" do
    it "deletes the subtree with its itemables and sets" do
      expect { main.destroy! }.to change(described_class, :count).by(-6)
        .and change(Section, :count).by(-1)
        .and change(Superset, :count).by(-1)
        .and change(Performance, :count).by(-4)
        .and change(ExerciseSet, :count).by(-9)
    end

    it "closes the gap" do
      item_for("Bench press").destroy!

      expect(main.children.map(&:position)).to eq([1, 2])
    end
  end
end
