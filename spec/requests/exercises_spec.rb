RSpec.describe "Exercises" do
  before { sign_in_as users.laurin }

  let(:valid) do
    {name: "Cable fly", group_name: "Flys", laterality: "bilateral", measure: "reps", weighted: "1",
     primary_muscle_ids: ["", muscle_groups.chest.id], secondary_muscle_ids: ["", muscle_groups.front_delts.id]}
  end

  it "is closed to signed-out visitors" do
    delete session_path
    get exercises_path

    expect(response).to redirect_to(new_session_path)
  end

  describe "GET /exercises" do
    def names = Capybara.string(response.body).all(".wk-row__name").map(&:text)

    it "groups the exercises with their muscles", :aggregate_failures do
      get exercises_path

      expect(names).to match_array(Exercise.pluck(:name))
      expect(response.body).to have_css("section", text: /Horizontal press.*Bench press.*Chest · Triceps, Front delts/m)
    end

    it "puts exercises without a group last" do
      exercises.leg_curl.update!(group_name: nil)
      get exercises_path

      expect(response.body).to have_css("section:last-of-type", text: /Without group.*Leg curl/m)
    end

    it "searches by name", :aggregate_failures do
      get exercises_path(name: "SQUAT")
      expect(names).to contain_exactly("Back squat", "Goblet squat", "Bulgarian split squat")
      expect(response.body).to have_field("Search by name", with: "SQUAT")

      get exercises_path(name: "%")
      expect(response.body).to have_text("No exercises found")
    end

    it "survives a malformed search" do
      get exercises_path, params: {name: {x: ["y"]}}

      expect(response).to have_http_status(:ok)
    end

    it "needs the same queries for more exercises" do
      get exercises_path(name: "bench press")
      few = count_queries { get exercises_path(name: "bench press") }

      expect(count_queries { get exercises_path }).to eq(few)
    end
  end

  describe "POST /exercises" do
    it "creates an exercise with its group and muscles", :aggregate_failures do
      post exercises_path, params: {exercise: valid}

      expect(response).to redirect_to(exercises_path)
      expect(Exercise.find_by!(name: "Cable fly")).to have_attributes(
        group_name: "Flys", weighted: true, primary_muscles: [muscle_groups.chest], secondary_muscles: [muscle_groups.front_delts]
      )
    end

    context "with a taken name and a muscle in both roles" do
      before do
        post exercises_path, params: {exercise: {**valid, name: "bench press", about: "Slowly", secondary_muscle_ids: [muscle_groups.chest.id]}}
      end

      it "shows the errors at the fields", :aggregate_failures do
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to have_css("#exercise_name[aria-invalid]").and have_css("#exercise_name_error", text: "taken")
        expect(response.body).to have_css("fieldset", text: "can't include Chest, already primary")
      end

      it "keeps the input", :aggregate_failures do
        expect(response.body).to have_field("Name", with: "bench press").and have_field("Exercise group", with: "Flys")
          .and have_field("About", with: /Slowly/)
        expect(response.body).to have_css("fieldset input[value='#{muscle_groups.chest.id}'][checked]", count: 2, visible: :all)
      end
    end

    {
      "an unknown enum value" => {laterality: "sideways"},
      "an unknown muscle" => {primary_muscle_ids: ["99999"]},
      "assistance without weight" => {weighted: "0", assistable: "1"},
      "a missing name" => {name: " "},
      "a name that is too long" => {name: "x" * 101}
    }.each do |problem, attributes|
      it "refuses #{problem} and saves nothing", :aggregate_failures do
        expect { post exercises_path, params: {exercise: {**valid, **attributes}} }
          .to not_change(Exercise, :count).and not_change(ExerciseGroup, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to have_css(".wk-field__error", count: 1)
      end
    end

    it "ignores attributes the form doesn't have" do
      post exercises_path, params: {exercise: {**valid, id: 4711, muscle_group_ids: [muscle_groups.lats.id]}}

      expect(Exercise.find_by!(name: "Cable fly")).to have_attributes(id: be < 4711, muscle_groups: contain_exactly(muscle_groups.chest, muscle_groups.front_delts))
    end

    it "refuses a request without an exercise" do
      post exercises_path, params: {exercise: "Cable fly"}

      expect(response).to have_http_status(:bad_request)
    end
  end

  describe "an unused exercise" do
    let(:leg_press) { exercises.leg_press }

    it "can be changed in every field", :aggregate_failures do
      get edit_exercise_path(leg_press)
      expect(response.body).to have_select("Sides", disabled: false).and have_button("Delete exercise")

      patch exercise_path(leg_press), params: {exercise: {laterality: "unilateral", primary_muscle_ids: [""]}}
      expect(leg_press.reload).to have_attributes(laterality: "unilateral", primary_muscles: [])
    end

    it "can be deleted", :aggregate_failures do
      delete exercise_path(leg_press)

      expect(response).to redirect_to(exercises_path)
      expect(Exercise.exists?(leg_press.id)).to be(false)
    end
  end

  describe "a used exercise" do
    let(:bench_press) { exercises.bench_press }

    it "says what can't be changed instead of offering it", :aggregate_failures do
      get edit_exercise_path(bench_press)

      expect(response.body).to have_select("Sides", disabled: true).and have_select("Counted in", disabled: true)
      expect(response.body).to have_no_button("Delete exercise").and have_text("it can't be deleted")
    end

    it "can still be renamed" do
      patch exercise_path(bench_press), params: {exercise: {name: "Barbell bench press"}}

      expect(bench_press.reload.name).to eq("Barbell bench press")
    end

    it "refuses to change how it's counted", :aggregate_failures do
      patch exercise_path(bench_press), params: {exercise: {measure: "time"}}
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to have_css(".wk-field__error", text: "can't change once")
    end

    it "stays assistable while it has assisted sets", :aggregate_failures do
      build_workout(performance_of(exercises.pull_up, {reps: 8, weight: -27}))

      patch exercise_path(exercises.pull_up), params: {exercise: {assistable: "0"}}
      expect(response.body).to have_css("#exercise_assistable_error", text: "can't be turned off")
      patch exercise_path(exercises.dip), params: {exercise: {assistable: "0"}}
      expect(exercises.dip.reload).not_to be_assistable
    end

    it "refuses to be deleted" do
      delete exercise_path(bench_press)
      follow_redirect!
      expect(response.body).to have_css("[role='alert']", text: "Bench press is used in a workout, so it can't be deleted")
    end
  end
end
