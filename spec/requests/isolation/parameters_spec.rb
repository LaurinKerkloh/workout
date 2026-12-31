RSpec.describe "Isolation between users: IDs of others in the parameters of an own workout" do
  let(:workout) { workouts.full_body_a }
  let(:bench) { workout.performances.first.item }
  let(:robins) { workouts.robins_push }
  let(:robins_item) { robins.performances.first.item }
  let(:section) { workout.top_level_items.first }

  before { sign_in_as users.robin }

  {
    "the parent of a new item" => -> { post workout_items_path(robins), params: {type: "exercise", exercise_ids: [exercises.dip.id], parent_id: section.id} },
    "the parent in the sheet for new items" => -> { get new_workout_item_path(robins, parent_id: section.id), headers: {"Turbo-Frame" => "sheet"} },
    "the parent to move to" => -> { patch item_position_path(robins_item), params: {parent_id: section.id, position: 1} },
    "the set to copy to all" => -> { patch item_sets_path(robins_item), params: {set_id: bench.sets.first.id} },
    "the performance of a note" => -> { robins.start! && post(workout_finish_path(robins), params: {next_time_notes: {bench.performance.id => "Mine"}}) }
  }.each do |what, request|
    it "is a 404 for #{what}", :aggregate_failures do
      [robins, robins_item, section, bench]

      expect { instance_exec(&request) }.not_to(change { WorkoutBuilder.serialize(Workout.find(workout.id)) })
      expect(response).to have_http_status(:not_found)
    end
  end

  it "ignores the set to edit" do
    get edit_item_path(robins_item, set: bench.sets.first.id), headers: {"Turbo-Frame" => "sheet"}

    expect(response.body).to have_field("Weight · kg", with: "102.5")
  end

  it "can't take over or give away a record", :aggregate_failures do
    patch workout_path(robins), params: {workout: {name: "Push", user_id: users.laurin.id}}
    expect(robins.reload).to have_attributes(name: "Push", user: users.robin)

    set = robins_item.sets.first
    patch exercise_set_path(set), params: {exercise_set: {reps: 1, performance_id: bench.performance.id}}
    expect(set.reload).to have_attributes(reps: 1, performance: robins_item.performance)
  end

  it "makes new workouts one's own" do
    post workouts_path, params: {user_id: users.laurin.id, workout: {user_id: users.laurin.id}}

    expect(Workout.last.user).to eq(users.robin)
  end
end
