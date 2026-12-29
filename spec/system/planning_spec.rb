RSpec.describe "Planning" do
  before do
    page.current_window.resize_to(390, 844) # drag makes it taller
    # Clicks miss buttons in a sheet that is still sliding in
    page.driver.browser.execute_cdp("Emulation.setEmulatedMedia", features: [{name: "prefers-reduced-motion", value: "reduce"}])
    sign_in_as users.laurin
  end

  def names = all(".plan-item[data-type='Performance'] :is(h3, .label)", visible: :all).map { it.text(:all) }

  def pick(*exercises)
    exercises.each { |exercise| find("label.wk-option", text: exercise.name).click }
  end

  # Turbo moves the focus to the title one frame after the sheet shows up
  def wait_for_sheet = expect(page).to(have_css("dialog h2:focus"))

  def scroll_position = page.evaluate_script("window.scrollY")

  # Drags the handle of one item in steps, like a finger would. In a tall window, so that the page doesn't scroll. `to` is an element, `at` where in it.
  def drag(name, to:, at: :top)
    page.current_window.resize_to(500, 1800)
    handle = find_button("Move #{name}")
    page.execute_script("window.scrollTo(0, arguments[0])", handle.rect.y - 100)
    rect = to.rect
    y = (at == :top) ? rect.y - 6 : rect.y + rect.height + 1
    y -= scroll_position
    page.driver.browser.action.move_to(handle.native).pointer_down(:left).move_by(0, 10)
      .move_to_location(100, y.to_i - 5).move_to_location(100, y.to_i).pointer_up(:left).perform
  end

  it "builds a workout: exercises, a superset, sets, a swap and a new order", :aggregate_failures do
    click_button "New"
    click_link "Add exercises"
    wait_for_sheet
    fill_in "Search exercises", with: "chest"
    expect(page).to have_no_css("label.wk-option", text: "Back squat")
    pick exercises.bench_press
    click_button "Add exercise"
    expect(page).to have_no_css("dialog")
    expect(page).to have_css("h3", text: "Bench press").and have_css("#plan_header", text: "3 sets")

    click_link "Add exercise or section"
    pick exercises.pull_up, exercises.dip
    click_button "As superset"
    expect(page).to have_text("A1 · Pull-up").and have_text("A2 · Dip")

    click_link "Bench press"
    click_button "Increase reps"
    click_button "Increase weight"
    expect(page).to have_css("dialog .wk-set--active", text: /9\s*reps\s*×\s*60/)
    click_button "Apply to all sets"
    expect(page).to have_css("dialog .wk-set", text: /9\s*reps\s*×\s*60/, count: 3)
    click_button "Add set"
    expect(page).to have_field("Reps · set 4")
    accept_confirm { click_button "Delete set 4" }
    expect(page).to have_no_button("Delete set 4")
    expect(page).to have_css("#plan .wk-set", text: /9\s*reps\s*×\s*60/, count: 3)

    click_link "Swap"
    choose "Dumbbell bench press", allow_label_click: true
    click_button "Swap to Dumbbell bench press"
    expect(page).to have_css("dialog h2", text: "Dumbbell bench press")
    click_button "Done"
    expect(page).to have_no_css("dialog")

    drag "Dumbbell bench press", to: find(".plan-item[data-type='Superset']"), at: :bottom
    expect(page).to have_css(".plan-item[data-type='Superset'] + .plan-item", text: "Dumbbell bench press")
    expect(page).to have_no_css(".plan-item--dragged")
    visit current_path
    expect(names).to eq(["A1 · Pull-up", "A2 · Dip", "Dumbbell bench press"])
  end

  it "reviews a draft, edits it and approves it", :aggregate_failures do
    click_link "Full body B"
    click_link "Edit"
    click_link "Back squat"
    click_button "Decrease weight"
    click_button "Done"
    expect(page).to have_css("#plan .wk-set", text: /5\s*reps\s*×\s*77.5/)

    click_link "Back"
    expect(page).to have_text("77.5 kg")
    click_button "Approve as planned"
    expect(page).to have_button("Start workout")
    expect(workouts.full_body_b.reload).to be_planned
  end

  describe "in the editor" do
    before { visit workout_path(workouts.full_body_a) }

    it "drags an exercise into a superset, but not a superset into another", :aggregate_failures do
      drag "Bench press", to: find(".plan-item[data-name='Dip']")
      expect(page).to have_text("A2 · Bench press").and have_text("A3 · Dip")

      expect {
        drag "Superset A", to: find(".plan-item[data-name='Dip']")
        sleep 0.3
      }.not_to(change { names })
    end

    it "scrolls while dragging to the edge", :aggregate_failures do
      handle = find_button("Move Bench press")
      page.driver.browser.action.move_to(handle.native).pointer_down(:left).move_to_location(100, 700).perform
      expect(page).to have_css(".plan-dropline")
      expect { page.has_no_css?("html", wait: 1) }.to change { scroll_position }.by_at_least(200)

      page.driver.browser.action.send_keys(:escape).perform
      expect(page).to have_no_css(".plan-dropline")
      page.driver.browser.action.pointer_up(:left).perform
      expect(names.first).to eq("Bench press")
    end

    it "moves with the arrow keys and keeps the focus on the handle", :aggregate_failures do
      find_button("Move Bench press").send_keys(:down)
      expect(page).to have_css(".plan-item[data-type='Superset'] + .plan-item", text: "Bench press")
      expect(page.evaluate_script("document.activeElement.getAttribute('aria-label')")).to eq("Move Bench press")
    end

    it "keeps the scroll position and folded sections after a change", :aggregate_failures do
      find("summary", text: "FINISHER").click
      page.execute_script("window.scrollTo(0, 300)")
      click_link "Bulgarian split squat"
      click_button "Increase reps"
      expect(page).to have_css("#plan .wk-set__line", text: /11\s*reps/)
      click_button "Done"

      expect(scroll_position).to be_within(2).of(300)
      expect(page).to have_css("summary", text: "tap to expand")
    end

    it "saves the last of many quick taps and doesn't jump back", :aggregate_failures do
      click_link "Bench press"
      8.times { click_button "Increase reps" }
      expect(page).to have_field("Reps · set 1", with: "16")
      click_button "Done"
      expect(page).to have_css("#plan .wk-set", text: /16\s*reps/)

      expect(workouts.full_body_a.performances.first.exercise_sets.reload.first.reps).to eq(16)
    end

    it "saves notes when the sheet closes right after typing" do
      click_link "Bench press"
      wait_for_sheet
      fill_in "Notes for this workout", with: "Narrow grip"
      find("dialog").send_keys(:escape)

      expect(page).to have_css("#plan .wk-note", text: "Narrow grip")
    end

    it "changes rests in steps of 15 seconds" do
      click_link "2:00 between sets"
      click_button "Increase between sets"

      expect(page).to have_css("#plan .wk-restchip", text: "2:15 between sets")
    end

    it "moves and removes through the menus", :aggregate_failures do
      click_link "Dip menu"
      click_button "Out of Superset A"
      expect(page).to have_css("h3", text: "Dip")

      click_link "Dip menu"
      accept_confirm { click_button "Remove exercise" }
      expect(page).to have_no_text("Dip")

      click_link "Main menu"
      wait_for_sheet
      fill_in "Name", with: "Strength"
      click_button "Rename"
      expect(page).to have_css("h2", text: "STRENGTH")
    end

    it "shows why a change was refused", :aggregate_failures do
      click_link "Bench press"
      expect(page).to have_button("Increase reps")
      complete_workout(workouts.full_body_a, started_at: 1.hour.ago, minutes: 30)
      click_button "Increase reps"

      expect(page).to have_text("A completed workout can't be changed").and have_button("Copy as new")
    end
  end

  it "edits the notes for next time in the log", :aggregate_failures do
    visit workout_path(workouts.last_full_body_a)
    first(:field, "Next time").set("Try 62.5 kg")
    click_link "Workout menu"
    expect(page).to have_css("dialog")

    expect(workouts.last_full_body_a.performances.first.reload.next_time_notes).to eq("Try 62.5 kg")
  end

  it "explains why a sheet doesn't open when the workout was completed elsewhere", :aggregate_failures do
    visit workout_path(workouts.full_body_a)
    expect(page).to have_css(".plan-item")
    complete_workout(workouts.full_body_a, started_at: 1.hour.ago, minutes: 50)
    find("a[href='#{edit_item_path(workouts.full_body_a.performances.first.item)}']", match: :first).click

    expect(page).to have_css("[role=alert]", text: "completed")
    expect(page).to have_no_text("Content missing")
  end
end
