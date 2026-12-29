RSpec.describe "Doing a workout" do
  let(:prepared) { [] }

  # Straight to the run: the pages before it, and signing in, have their own specs
  def start(workout)
    cookies = ActionDispatch::TestRequest.create.cookie_jar
    cookies.signed[:session_id] = users.laurin.sessions.create!.id
    visit rails_health_check_path
    page.driver.browser.manage.add_cookie(name: "session_id", value: CGI.escape(cookies[:session_id]))

    workout.start!
    visit workout_run_path(workout)
  end

  # Runs before the scripts of every page of this example
  def prepare_pages(source)
    prepared << page.driver.browser.execute_cdp("Page.addScriptToEvaluateOnNewDocument", source:)
  end

  after do
    prepared.each { page.driver.browser.execute_cdp("Page.removeScriptToEvaluateOnNewDocument", **it) }
  end

  def now = find(".wk-now")

  it "goes through a superset, both sides and a timed set to the end", :aggregate_failures do
    workout = build_workout(
      {type: "superset", rest_between_rounds: 60, rest_after_seconds: 60, items: [
        performance_of(exercises.pull_up, {reps: 6}, {reps: 6}), performance_of(exercises.dip, {reps: 8})
      ]},
      performance_of(exercises.bulgarian_split_squat, {reps: 10, weight: 16}),
      performance_of(exercises.plank, {seconds: 45}, {seconds: 45})
    )
    start(workout)

    expect(now).to have_text("Pull-up")
    click_button "Log set"

    # No rest inside the round
    expect(now).to have_text("Dip")
    click_link "Adjust reps or weight"
    click_button "Decrease reps"
    within("dialog") { click_button "Log set" }

    expect(page).to have_text(/rest between rounds/i)
    expect(page).to have_text("Logged · Dip set 1 · 7 reps")
    click_button "Undo"
    expect(now).to have_text("Dip").and have_text("7")
    click_button "Log set"
    click_link "Skip rest"

    # Correcting a logged set
    expect(now).to have_text(/round 2 of 2/i)
    click_link "7 done"
    fill_in "Reps", with: "9\t"
    click_button "Save"
    expect(page).to have_link("9 done")

    click_button "Log set"
    click_link "Skip rest"
    click_button "Log left side"
    click_button "Log right side"

    expect(now).to have_text("Plank")
    click_button "Log set"
    expect(now).to have_text("Set 2 of 2")
    click_button "Workout menu"
    click_button "Skip Plank set 2"

    expect(page).to have_css("h1", text: "Workout done")
    fill_in "Next time: Dip", with: "Add 2.5 kg"
    visit settings_path
    visit workout_finish_path(workout)
    expect(page).to have_field("Next time: Dip", with: "Add 2.5 kg")

    # The next page is another screen's, so only what was saved counts here
    allow_any_instance_of(Workouts::FinishesController).to receive(:root_path).and_return(settings_path) # rubocop:disable RSpec/AnyInstance
    click_button "Finish workout"
    expect(page).to have_css("h1", text: "Settings")
    expect(workout.reload).to have_attributes(status: "completed", done_sets_count: 5, skipped_sets_count: 1)
    dip = workout.performances.find { it.exercise == exercises.dip }
    expect([dip.next_time_notes, dip.sets.first.reps]).to eq(["Add 2.5 kg", 9])
    expect(page.evaluate_script("localStorage.length")).to eq(0)
  end

  describe "the rest" do
    let(:workout) { build_workout(performance_of(exercises.dip, {reps: 8}, {reps: 8}, rest_between_sets: rest)) }
    let(:rest) { 3 }

    it "ends by itself and goes on to the next set", :aggregate_failures do
      start(workout)
      click_button "Log set"

      expect(page).to have_css("[role=timer]")
      expect(page).to have_css(".wk-now", text: "Set 2 of 2", wait: 6)
    end

    it "moves on right away when it was over before the page opened" do
      start(workout)
      workout.sets.first.log!
      workout.sets.first.update!(completed_at: 1.hour.ago)
      visit workout_rest_path(workout)

      expect(now).to have_text("Set 2 of 2")
    end

    context "with a phone whose clock is off" do
      let(:rest) { 100 }

      it "counts by the server's clock", :aggregate_failures do
        prepare_pages("const now = Date.now; Date.now = () => now() + 600_000")
        start(workout)
        click_button "Log set"

        expect(page).to have_css("[role=timer]", text: /\A1:3\d\z/)
        sleep 0.5 # a wrong clock would end the rest with the first ticks
        expect(page).to have_css("[role=timer]", text: /\A1:3\d\z/)
        expect(page).to have_css("[data-controller=elapsed]", text: /\A0:0\d\z/)
      end
    end
  end

  it "keeps the screen on, also after coming back to the app", :aggregate_failures do
    prepare_pages(<<~JS)
      window.locks = 0
      Object.defineProperty(navigator, "wakeLock", {value: {request: async () => { window.locks++; return {release() {}} }}})
    JS
    start(workouts.full_body_a)
    expect(page.evaluate_script("window.locks")).to eq(1)

    page.execute_script("document.dispatchEvent(new Event('visibilitychange'))")
    expect(page.evaluate_script("window.locks")).to eq(2)
  end

  it "counts a timed set down" do
    start(build_workout(performance_of(exercises.plank, {seconds: 45})))
    click_button "Start timer"

    expect(now).to have_text("0:44").and have_button("Stop timer")
  end
end
