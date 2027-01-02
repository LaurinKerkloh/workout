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

  def count_beeps
    prepare_pages(<<~JS)
      window.beeps = 0
      const start = OscillatorNode.prototype.start
      OscillatorNode.prototype.start = function(...args) { window.beeps++; return start.apply(this, args) }
    JS
  end

  after do
    prepared.each { page.driver.browser.execute_cdp("Page.removeScriptToEvaluateOnNewDocument", **it) }
  end

  def now = find(".wk-now")

  it "logs an assisted set", :aggregate_failures do
    workout = build_workout(performance_of(exercises.pull_up, {reps: 8}, {reps: 8}))
    start(workout)

    click_button "Assisted"
    fill_in "Weight · kg", with: "27\t"
    check "Use for the remaining sets"
    click_button "Log set"

    expect(page).to have_text("Logged · Pull-up set 1 · 8 × −27 kg")
    expect(workout.reload.sets.map(&:weight)).to eq([-27, -27])
  end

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
    click_button "Decrease reps"
    click_button "Log set"

    expect(page).to have_css("[role=timer][aria-label=Rest]")
    expect(page).to have_text("Logged · Dip set 1 · 7 reps")
    click_button "Undo"
    expect(now).to have_text("Dip").and have_field("Reps", with: "7")
    click_button "Log set"
    click_link "Skip rest"

    # Correcting a logged set
    expect(now).to have_text(/round 2 of 2/i)
    click_link "7 done"
    wait_for_sheet
    within("dialog") do
      fill_in "Reps", with: "9\t"
      click_button "Save"
    end
    expect(page).to have_link("9 done")

    click_button "Log set"
    click_link "Skip rest"
    click_button "Log left side"
    click_button "Log right side"

    expect(now).to have_text("Plank")
    click_button "Log set without timer"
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

  it "goes back step by step, also over a skipped set", :aggregate_failures do
    start(build_workout(performance_of(exercises.dip, {reps: 8}, {reps: 8}, {reps: 8}, rest_between_sets: 0)))
    expect(page).to have_no_button("Go back")
    click_button "Log set"
    expect(now).to have_text("Set 2 of 3")
    click_button "Workout menu"
    click_button "Skip Dip set 2"
    expect(page).to have_text("Skipped · Dip set 2")

    click_button "Go back"
    expect(now).to have_text("Set 2 of 3")
    click_button "Go back"
    expect(now).to have_text("Set 1 of 3")
    expect(page).to have_no_button("Go back")
  end

  it "keeps typed notes when the session ended before saving", :aggregate_failures do
    workout = build_workout(performance_of(exercises.dip, {reps: 8}))
    start(workout)
    click_button "Log set"
    fill_in "Next time: Dip", with: "Add 2.5 kg"
    Session.delete_all
    click_button "Finish workout"

    expect(page).to have_button("Sign in")
    expect(page.evaluate_script("localStorage.getItem('finish:#{workout.id}')")).to include("Add 2.5 kg")
  end

  describe "without a connection" do
    def offline(value)
      page.driver.browser.execute_cdp("Network.enable")
      page.driver.browser.execute_cdp("Network.emulateNetworkConditions", offline: value, latency: 0, downloadThroughput: -1, uploadThroughput: -1)
    end

    after { offline(false) }

    it "says so, also in a sheet, and works again later", :aggregate_failures do
      start(build_workout(performance_of(exercises.plank, {seconds: 45}, {seconds: 45}, rest_between_sets: 0)))
      offline(true)
      click_button "Log set without timer"
      expect(page).to have_css("#flash [role=alert]", text: "No connection")

      offline(false)
      click_link "Adjust time"
      expect(page).to have_css("dialog").and have_no_css("[role=alert]")
      offline(true)
      within("dialog") { click_button "Log set" }
      expect(page).to have_css("dialog [role=alert]", text: "No connection")

      offline(false)
      within("dialog") { click_button "Log set" }
      expect(now).to have_text("Set 2 of 2")
    end

    it "stays on the rest until it is back", :aggregate_failures do
      start(build_workout(performance_of(exercises.dip, {reps: 8}, {reps: 8}, rest_between_sets: 2)))
      click_button "Log set"
      expect(page).to have_css("[role=timer]")
      offline(true)
      expect(page).to have_text("Rest is over", normalize_ws: true, wait: 6).or have_css("[role=timer]", text: "0:00")
      sleep 0.5
      expect(page).to have_css("[role=timer]", text: "0:00")
      offline(false)
      expect(now).to have_text("Set 2 of 2")
    end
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

    context "with a counter for beeps" do
      before { count_beeps }

      it "beeps at the end", :aggregate_failures do
        start(workout)
        click_button "Log set"
        expect(page).to have_css("[role=timer]")
        expect(page.evaluate_script("window.beeps")).to eq(0)
        expect(page).to have_css(".wk-now", text: "Set 2 of 2", wait: 6)
        expect(page.evaluate_script("window.beeps")).to eq(2)
      end

      it "stays quiet when it is skipped", :aggregate_failures do
        start(workout)
        click_button "Log set"
        click_link "Skip rest"
        expect(page).to have_css(".wk-now", text: "Set 2 of 2")
        sleep 3.5 # longer than the rest
        expect(page.evaluate_script("window.beeps")).to eq(0)
      end
    end

    it "moves on right away when it was over before the page opened" do
      start(workout)
      workout.sets.first.log!
      workout.sets.first.update!(completed_at: 1.hour.ago)
      visit workout_rest_path(workout)

      expect(now).to have_text("Set 2 of 2")
    end

    it "takes notes and waits for the sheet to close before going on", :aggregate_failures do
      start(workout)
      click_button "Log set"
      click_button "Add note"
      fill_in "Dip", with: "Add 2.5 kg"
      expect(page).to have_css("[role=timer]", text: "0:00", wait: 6)
      sleep 0.5 # it would have moved on by now
      expect(page).to have_field("Dip", with: "Add 2.5 kg")

      find("dialog").send_keys(:escape)
      expect(now).to have_text("Set 2 of 2")
      visit workout_finish_path(workout)
      expect(page).to have_field("Next time: Dip", with: "Add 2.5 kg")
    end

    context "with more time" do
      let(:rest) { 100 }

      it "wins over an older draft on the finish screen", :aggregate_failures do
        start(workout)
        click_button "Log set"
        visit workout_finish_path(workout)
        fill_in "Next time: Dip", with: "Older"
        visit workout_rest_path(workout)
        click_button "Add note"
        fill_in "Dip", with: "Newer"
        find("dialog").send_keys(:escape)
        click_link "Skip rest"
        expect(now).to have_text("Set 2 of 2")

        visit workout_finish_path(workout)
        expect(page).to have_field("Next time: Dip", with: "Newer")
      end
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

  describe "when it was harder than planned" do
    let(:workout) { build_workout(performance_of(exercises.bench_press, *[{reps: 8, weight: 60}] * 3, rest_between_sets: 100)) }

    def values = workout.reload.sets.map { [it.status, it.reps] }

    before { start(workout) }

    it "logs fewer reps and plans the remaining sets like that", :aggregate_failures do
      expect(page).to have_no_field("Use for the remaining sets")
      2.times { click_button "Decrease reps" }
      check "Use for the remaining sets"
      click_button "Log set"

      expect(page).to have_css(".wk-nextup", text: "6 × 60")
      expect(values).to eq([["done", 6], ["planned", 6], ["planned", 6]])
    end

    it "corrects the reps from the rest, which goes on", :aggregate_failures do
      click_button "Log set"
      click_link "Logged"
      within("dialog") do
        click_button "Decrease reps"
        click_button "Save"
      end

      expect(page).to have_css("[role=timer]").and have_text("Logged · Bench press set 1 · 7 × 60 kg")
      expect(values).to eq([["done", 7], ["planned", 8], ["planned", 8]])
    end
  end

  describe "timing a set" do
    let(:workout) { build_workout(performance_of(exercises.plank, {seconds:}, {seconds: 45}, rest_between_sets: 60)) }
    let(:seconds) { 60 }
    let(:set) { workout.sets.first }

    context "when it is held to the end" do
      let(:seconds) { 2 }

      it "counts down to the start, then the set, and logs it", :aggregate_failures do
        count_beeps
        start(workout)
        click_link "Start timer"
        expect(page).to have_css(".wk-timer", text: /get ready/i).and have_button("Stop and log", disabled: true)
        expect(page).to have_css(".wk-timer", text: /work/i, wait: 7)

        expect(page).to have_css("[role=timer][aria-label=Rest]", wait: 5)
        expect(page).to have_text("Logged · Plank set 1 · 0:02")
        expect(page.evaluate_script("window.beeps")).to eq(3)
      end
    end

    it "logs the time held when it is stopped", :aggregate_failures do
      start(workout)
      click_link "Start timer"
      expect(page).to have_css("[role=timer]", text: "0:58", wait: 10)
      click_button "Stop and log"

      expect(page).to have_text("Logged · Plank set 1")
      expect(set.reload.seconds).to be_between(1, 4)
    end

    it "logs nothing when it is cancelled", :aggregate_failures do
      start(workout)
      click_link "Start timer"
      click_link "Cancel"

      expect(now).to have_text("Set 1 of 2")
      expect(set.reload).to be_planned
    end
  end
end
