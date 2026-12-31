RSpec.describe "Isolation between users: pages" do
  # Names, notes and values that only exist in Robin's workouts
  let(:robins_traces) { /Robin|(?<!\d)(100|102\.5|105|140) ?kg|5 × 100/ }
  let(:workout) { workouts.full_body_a }
  let(:bench) { workout.performances.first.item }

  before { sign_in_as users.laurin }

  it "lists only one's own workouts", :aggregate_failures do
    get root_path

    expect(response.body).to have_text("Full body A").and have_text("Full body B")
    expect(Capybara.string(response.body).text).not_to match(robins_traces)
    expect(response.body).to have_css("a[href^='/workouts/']", count: users.laurin.workouts.count)
  end

  it "doesn't page into the history of others" do
    stub_const("Workout::Overview::PER_PAGE", 1)
    get root_path

    expect(response.body).to have_no_link("Show older")
  end

  it "shows last time's values of one's own only", :aggregate_failures do
    [workout_path(workout), edit_item_path(bench), item_swap_path(bench)].each do |path|
      get path, headers: {"Turbo-Frame" => "sheet"}
      expect(response.body).to include("57.5"), path
      expect(Capybara.string(response.body).text).not_to match(robins_traces)
    end
  end

  it "starts for someone new without any workouts" do
    User.create!(email_address: "new@example.com", password: "password").then { sign_in_as it }
    get root_path

    expect(response.body).to have_text("No workouts yet")
  end

  it "lists only one's own tokens", :aggregate_failures do
    users.robin.api_tokens.create!(name: "Robin's laptop")
    users.laurin.api_tokens.create!(name: "Desk")
    get settings_path

    expect(response.body).to have_button("Revoke Desk").and have_no_text("Robin")
  end

  it "says that an exercise is used, but not by whom" do
    used = build_workout(performance_of(exercises.leg_press, {reps: 5}), name: "Secret", user: users.robin).performances.first.exercise
    get edit_exercise_path(used)

    expect(response.body).to have_text("Used in a workout, so it can't be deleted.").and have_no_text("Robin").and have_no_text("Secret")
  end
end
