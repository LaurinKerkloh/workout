RSpec.describe "Editing a plan" do
  let(:workout) { workouts.full_body_a }
  let(:main) { workout.top_level_items.first }
  let(:superset) { workout.superset_items.first }
  let(:bench) { item_of(exercises.bench_press) }

  before { sign_in_as users.laurin }

  def item_of(exercise, within: workout) = within.performances.find { it.exercise == exercise }.item

  def tree(items = workout.reload.top_level_items)
    items.map { it.performance? ? it.performance.exercise.name : [it.section&.name || "Superset", tree(it.children)] }
  end

  def frame(path) = get(path, headers: {"Turbo-Frame" => "sheet"})

  def turbo = {"Accept" => "text/vnd.turbo-stream.html, text/html"}

  it "keeps the reason for the page when a sheet is refused", :aggregate_failures do
    complete_workout(workout, started_at: 1.hour.ago, minutes: 50)
    frame edit_item_path(bench)
    follow_redirect!(headers: {"Turbo-Frame" => "sheet"}) while response.redirect?
    get workout_path(workout)

    expect(response.body).to include("wk-flash--alert")
  end

  it "answers a conflict between two tabs with a message", :aggregate_failures do
    allow_any_instance_of(Performance).to receive(:add_set!).and_raise(ActiveRecord::RecordNotUnique) # rubocop:disable RSpec/AnyInstance
    post item_sets_path(bench)

    expect(response).to have_http_status(:see_other)
    expect(flash[:alert]).to include("Try again")
  end

  describe "adding" do
    it "adds exercises in the order they were picked" do
      post workout_items_path(workout), params: {type: "exercise", exercise_ids: [exercises.goblet_squat.id, exercises.back_squat.id]}

      expect(tree.last(2)).to eq(["Goblet squat", "Back squat"])
    end

    it "adds to a section, or a new superset in it", :aggregate_failures do
      finisher = workout.top_level_items.last
      post workout_items_path(workout), params: {type: "exercise", exercise_ids: [exercises.dip.id], parent_id: finisher.id}
      post workout_items_path(workout), params: {type: "superset", exercise_ids: [exercises.pull_up.id, exercises.goblet_squat.id], parent_id: finisher.id}

      expect(tree.last).to eq(["Finisher", ["Plank", "Dip", ["Superset", ["Pull-up", "Goblet squat"]]]])
    end

    it "adds a section" do
      post workout_items_path(workout), params: {type: "section", name: "Cool-down"}

      expect(tree.last).to eq(["Cool-down", []])
    end

    def rejection(**params)
      expect { post workout_items_path(workout), params: }.not_to change(Item, :count)
      response.not_found? ? :not_found : flash[:alert]
    end

    it "rejects missing input", :aggregate_failures do
      expect(rejection(type: "section", name: "")).to eq("Name can't be blank")
      expect(rejection(type: "exercise")).to eq("Pick at least 1 exercise")
      expect(rejection(type: "superset", exercise_ids: [exercises.dip.id])).to eq("Pick at least 2 exercises")
      expect(rejection(type: "exercise", exercise_ids: [0])).to eq(:not_found)
    end

    it "rejects wrong nesting and foreign parents", :aggregate_failures do
      ids = [exercises.dip.id, exercises.pull_up.id]
      expect(rejection(type: "superset", exercise_ids: ids, parent_id: superset.id)).to match(/can't be a superset/)
      expect(rejection(type: "exercise", exercise_ids: ids, parent_id: bench.id)).to match(/can't be a performance/)
      expect(rejection(type: "exercise", exercise_ids: ids, parent_id: workouts.last_full_body_a.items.first.id)).to eq(:not_found)
    end
  end

  describe "moving" do
    it "moves within and across parents", :aggregate_failures do
      patch item_position_path(bench), params: {parent_id: superset.id, position: 2}
      expect(tree.first).to eq(["Main", [["Superset", ["Pull-up", "Bench press", "Dip"]], "Bulgarian split squat"]])

      patch item_position_path(bench), params: {parent_id: "", position: 1}
      expect(tree.first).to eq("Bench press")
    end

    it "rejects wrong nesting and foreign parents", :aggregate_failures do
      expect { patch item_position_path(main), params: {parent_id: superset.id, position: 1} }.not_to(change { tree })
      expect(flash[:alert]).to match(/can't be a superset for a section/)

      expect { patch item_position_path(bench), params: {parent_id: workouts.full_body_b.items.first.id} }.not_to(change { tree })
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "sections and supersets" do
    it "dissolves a superset in place and keeps its rests", :aggregate_failures do
      post item_dissolution_path(superset)

      expect(tree.first).to eq(["Main", ["Bench press", "Pull-up", "Dip", "Bulgarian split squat"]])
      expect(item_of(exercises.dip).rest_after_seconds).to eq(100)
      expect(item_of(exercises.pull_up).performance.rest_between_sets).to eq(90)
    end

    it "dissolves a section" do
      post item_dissolution_path(main)

      expect(tree).to eq(["Bench press", ["Superset", ["Pull-up", "Dip"]], "Bulgarian split squat", ["Finisher", ["Plank"]]])
    end

    it "deletes one with its content" do
      expect { delete item_path(main) }.to change { tree }.to([["Finisher", ["Plank"]]])
    end

    it "renames a section" do
      patch item_path(main), params: {item: {name: "Strength"}}

      expect(main.section.reload.name).to eq("Strength")
    end
  end

  describe "sets" do
    let(:set) { bench.sets.first }

    it "changes, adds, and copies to all sets" do
      patch exercise_set_path(set), params: {exercise_set: {reps: 5, weight: 70}}
      patch item_sets_path(bench), params: {set_id: set.id}
      post item_sets_path(bench)
      expect(bench.performance.exercise_sets.reload.map(&:targets)).to eq([{reps: 5, seconds: nil, weight: 70}] * 3)
    end

    it "deletes a set and closes the gap" do
      delete exercise_set_path(set)
      expect(bench.performance.exercise_sets.reload.map(&:number)).to eq([1])
    end

    it "rejects values that don't fit and other attributes", :aggregate_failures do
      expect { patch exercise_set_path(set), params: {exercise_set: {reps: -1}} }.not_to(change { set.reload.attributes })
      expect(flash[:alert]).to match(/Reps/)

      patch exercise_set_path(set), params: {exercise_set: {reps: 6, status: "done", performance_id: 1}}
      expect(set.reload).to have_attributes(reps: 6, status: "planned", performance: bench.performance)
    end

    it "copies only sets of the same exercise" do
      patch item_sets_path(bench), params: {set_id: workout.performances.last.sets.first.id}

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "swapping" do
    it "offers the variants, most recently done first", :aggregate_failures do
      frame item_swap_path(bench)

      expect(response.body).to have_text("Horizontal press")
      expect(response.body).to have_css("label:first-of-type", text: /Bench press\s+Current · last 8 × 57.5 kg, 3 days ago/)
      expect(response.body).to have_css("label", text: /Dumbbell bench press\s+Never done/)
    end

    it "swaps within the group only", :aggregate_failures do
      patch item_swap_path(bench), params: {exercise_id: exercises.dumbbell_bench_press.id}
      expect(bench.performance.reload.exercise).to eq(exercises.dumbbell_bench_press)

      patch item_swap_path(bench), params: {exercise_id: exercises.plank.id}
      expect(response).to have_http_status(:not_found)
    end
  end

  it "changes the rests an item has", :aggregate_failures do
    patch item_rest_path(bench), params: {item: {rest_between_sets: 75, rest_after_seconds: 45, rest_between_rounds: 10, position: 9}}
    expect(bench.reload).to have_attributes(rest_after_seconds: 45, position: 1)
    expect(bench.performance.reload.rest_between_sets).to eq(75)

    patch item_rest_path(superset), params: {item: {rest_between_rounds: 60}}
    expect(superset.superset.reload.rest_between_rounds).to eq(60)
  end

  it "rejects a rest that is too long" do
    patch item_rest_path(bench), params: {item: {rest_after_seconds: 45, rest_between_sets: 100_000}}
    expect(flash[:alert]).to match(/Rest between sets/)
  end

  it "answers a change in a sheet with the new plan and keeps the sheet open", :aggregate_failures do
    patch exercise_set_path(bench.sets.first), params: {exercise_set: {reps: 5}}, headers: turbo

    expect(response.media_type).to eq("text/vnd.turbo-stream.html")
    expect(response.body).to have_css("turbo-stream[target='plan'][method='morph']")
    expect(response.body).to have_no_css("turbo-stream[target='sheet']")
  end

  it "leads to the editor when a sheet is opened by its URL", :aggregate_failures do
    draft_item = workouts.full_body_b.items.first
    get edit_item_path(draft_item)
    expect(response).to redirect_to(workout_path(workouts.full_body_b, edit: 1))

    get new_workout_item_path(workout)
    expect(response).to redirect_to(workout_path(workout))
  end

  describe "the sheets" do
    def expect_sheet(path)
      frame path
      expect(response.body).to have_css("turbo-frame#sheet dialog"), path
    end

    it "open for every kind of item", :aggregate_failures do
      workout.top_level_items.flat_map(&:subtree).each do |item|
        paths = [item_path(item), edit_item_rest_path(item)]
        paths += [edit_item_path(item), item_swap_path(item)] if item.performance?
        paths.each { expect_sheet(it) }
      end
    end

    it "open for the workout", :aggregate_failures do
      [new_workout_item_path(workout), new_workout_item_path(workout, type: "section"), edit_workout_path(workout)].each { expect_sheet(it) }
    end
  end

  describe "a completed workout" do
    let(:workout) { workouts.last_full_body_a }

    {
      "sets" => -> { patch exercise_set_path(bench.sets.first), params: {exercise_set: {reps: 1}} },
      "removed sets" => -> { delete exercise_set_path(bench.sets.first) },
      "added sets" => -> { post item_sets_path(bench) },
      "the order" => -> { patch item_position_path(bench), params: {position: 2} },
      "rests" => -> { patch item_rest_path(bench), params: {item: {rest_after_seconds: 5}} },
      "exercises" => -> { patch item_swap_path(bench), params: {exercise_id: exercises.dumbbell_bench_press.id} },
      "notes" => -> { patch item_path(bench), params: {item: {notes: "New"}} },
      "removed items" => -> { delete item_path(bench) },
      "added items" => -> { post workout_items_path(workout), params: {type: "section", name: "New"} }
    }.each do |what, request|
      it "refuses changes: #{what}", :aggregate_failures do
        expect { instance_exec(&request) }.not_to(change { WorkoutBuilder.serialize(Workout.find(workout.id)) })
        expect(flash[:alert]).to be_present
      end
    end

    it "still takes notes for next time" do
      patch item_path(bench), params: {item: {next_time_notes: "Try 62.5"}}

      expect(bench.performance.reload.next_time_notes).to eq("Try 62.5")
    end
  end
end
