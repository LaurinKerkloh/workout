RSpec.describe "Workouts" do
  before { sign_in_as users.laurin }

  describe "the list" do
    it "groups the workouts and offers to start the next one", :aggregate_failures do
      get root_path

      expect(response.body).to have_css("section", text: /From Claude.*Full body B.*Created .* 1 exercise/m)
      expect(response.body).to have_css("section", text: /Up next.*Full body A.*Today · 5 exercises · 8 sets · ~\d+ min/m)
      expect(response.body).to have_css("section", text: /Done.*Full body A.*30 min · 4 of 5 sets/m)
      expect(response.body).to have_button("Start Full body A")
    end

    it "offers to continue a workout in progress instead", :aggregate_failures do
      workouts.full_body_a.start!
      get root_path

      expect(response.body).to have_css("section", text: /In progress.*0 of 8 sets/m)
      expect(response.body).to have_link("Continue Full body A", href: workout_run_path(workouts.full_body_a))
      expect(response.body).to have_no_button("Start Full body A")
    end

    it "skips empty workouts when it picks the next one" do
      Workout.create!(name: "Empty", status: :planned, scheduled_on: 1.week.ago)
      get root_path

      expect(response.body).to have_button("Start Full body A")
    end

    it "explains itself when there is nothing yet", :aggregate_failures do
      Workout.destroy_all
      get root_path

      expect(response.body).to have_text("No workouts yet").and have_button("Plan a workout")
    end

    it "pages the completed workouts", :aggregate_failures do
      stub_const("Workout::Overview::PER_PAGE", 1)
      complete_workout(workouts.full_body_a.copy!.tap { it.update!(name: "Older") }, started_at: 1.week.ago, minutes: 40)
      get root_path
      expect(response.body).to have_link("Show older", href: root_path(page: 2)).and have_no_text("Older")

      get root_path(page: 2)
      expect(response.body).to have_text("Older").and have_no_link("Show older")
    end

    it "needs the same number of queries for more workouts" do
      complete_workout(workouts.full_body_a.copy!, started_at: 4.weeks.ago, minutes: 40)
      get root_path
      before = count_queries { get root_path }
      3.times { workouts.full_body_a.copy! }
      2.times { |weeks| complete_workout(workouts.full_body_a.copy!, started_at: (weeks + 1).weeks.ago, minutes: 40) }

      expect(count_queries { get root_path }).to eq(before)
    end
  end

  describe "one workout" do
    it "shows a draft for review, or in the editor on request", :aggregate_failures do
      draft = workouts.full_body_b
      get workout_path(draft)
      expect(response.body).to have_text("Draft from Claude").and have_text("Squat goes up 2.5 kg.")
      expect(response.body).to have_button("Approve as planned").and have_link("Edit", href: workout_path(draft, edit: 1))
      expect(response.body).to have_no_css("#plan")

      get workout_path(draft, edit: 1)
      expect(response.body).to have_css("#plan").and have_button("Approve as planned")
    end

    it "shows last time's values and note in the editor", :aggregate_failures do
      get workout_path(workouts.full_body_a)

      expect(response.body).to have_css(".wk-set__meta", text: "8 × 57.5").and have_text("Go to 60 kg.")
      expect(response.body).to have_text("Superset A · 2 rounds").and have_text("A1 · Pull-up")
      expect(response.body).to have_button("Start workout")
    end

    it "shows a completed workout read-only, with skipped sets and notes for next time", :aggregate_failures do
      get workout_path(workouts.last_full_body_a)

      expect(response.body).to have_css(".wk-set--skipped", text: "skipped").and have_field("Next time", with: /Go to 60 kg./)
      expect(response.body).to have_button("Copy as new").and have_no_css("#plan")
    end

    it "needs the same number of queries for more exercises" do
      workout = workouts.full_body_a
      get workout_path(workout)
      before = count_queries { get workout_path(workout) }
      workout.add_superset!([exercises.back_squat, exercises.goblet_squat])
      workout.add_exercises!([exercises.romanian_deadlift, exercises.pallof_press])

      expect(count_queries { get workout_path(workout) }).to eq(before)
    end

    it "escapes what the AI wrote" do
      workouts.full_body_b.update!(name: "<script>alert(1)</script>", notes: "<img src=x>")
      get workout_path(workouts.full_body_b)

      expect(response.body).to have_no_css("main img").and have_no_css("h1 script", visible: :all)
    end
  end

  it "creates an empty planned workout and opens it", :aggregate_failures do
    expect { post workouts_path }.to change(Workout.planned, :count).by(1)

    follow_redirect!
    expect(response.body).to have_text("Nothing planned yet").and have_no_button("Start workout")
  end

  it "changes name, date and notes, but nothing else", :aggregate_failures do
    workout = workouts.full_body_a
    patch workout_path(workout), params: {workout: {name: "Push", scheduled_on: "2027-01-02", notes: "Slow", status: "completed"}}

    expect(workout.reload).to have_attributes(name: "Push", scheduled_on: Date.new(2027, 1, 2), notes: "Slow", status: "planned")
  end

  it "keeps the workout when the name is blank", :aggregate_failures do
    patch workout_path(workouts.full_body_a), params: {workout: {name: " "}}
    follow_redirect!

    expect(response.body).to have_text("Name can't be blank")
    expect(workouts.full_body_a.reload.name).to eq("Full body A")
  end

  it "deletes a workout" do
    expect { delete workout_path(workouts.full_body_b) }.to change(Workout, :count).by(-1)
  end

  it "approves a draft only once", :aggregate_failures do
    draft = workouts.full_body_b
    post workout_approval_path(draft)
    expect(response).to redirect_to(workout_path(draft))
    expect(draft.reload).to be_planned

    post workout_approval_path(draft)
    expect(flash[:alert]).to eq("Only a draft can be approved")
  end

  it "copies a completed workout into a new plan", :aggregate_failures do
    expect { post workout_copy_path(workouts.last_full_body_a) }.to change(Workout.planned, :count).by(1)

    expect(response).to redirect_to(workout_path(Workout.last))
  end

  it "is only for signed-in users" do
    reset!
    get root_path
    expect(response).to redirect_to(new_session_path)
  end
end
