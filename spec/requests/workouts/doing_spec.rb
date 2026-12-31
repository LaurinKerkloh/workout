RSpec.describe "Doing a workout" do
  let(:workout) { workouts.full_body_a }

  before { sign_in_as users.laurin }

  def set(description) = workout.reload.sets.find { describe_set(it) == description }

  def log(description, **) = post(exercise_set_log_path(set(description)), params: {**})

  describe "starting" do
    it "starts the workout once", :aggregate_failures do
      post workout_run_path(workout)
      expect(response).to redirect_to(workout_run_path(workout))

      expect { travel(1.minute) { post workout_run_path(workout) } }.not_to change { workout.reload.started_at }
      expect(response).to redirect_to(workout_run_path(workout))
    end

    it "explains why a draft can't be started", :aggregate_failures do
      post workout_run_path(workouts.full_body_b)

      expect(flash[:alert]).to eq("Only a planned workout can be started")
      expect(workouts.full_body_b.reload.started_at).to be_nil
    end
  end

  describe "a workout that isn't in progress" do
    it "leads to the workout from every screen", :aggregate_failures do
      [workout, workouts.last_full_body_a].each do |other|
        screens = [workout_run_path(other), workout_rest_path(other), workout_finish_path(other), new_exercise_set_log_path(other.sets.first)]
        expect(screens.map { |path| get(path) && response.location }).to all(eq(workout_url(other)))
      end
    end

    it "keeps what was logged" do
      done = workouts.last_full_body_a.sets.first

      expect { delete exercise_set_log_path(done) }.not_to change { done.reload.status }
    end

    it "logs and skips nothing before the start" do
      planned = workout.sets.first

      [exercise_set_skip_path(planned), item_skip_path(planned.item), exercise_set_log_path(planned)].each do |path|
        expect { post path }.not_to change { planned.reload.status }
      end
    end
  end

  describe "after logging" do
    before { workout.start! }

    {
      "Bench press 1" => :rest, # between sets
      "Pull-up 1" => :rest, # between exercises of a round
      "Dip 1" => :rest, # between rounds
      "Bulgarian split squat 1 left" => :run, # the other side
      "Bulgarian split squat 1 right" => :rest,
      "Plank 1" => :run # the last set
    }.each do |description, screen|
      it "goes to the #{screen} screen after #{description}" do
        log_until(workout, description).undo!
        log(description)

        expect(response).to redirect_to(public_send(:"workout_#{screen}_path", workout))
      end
    end

    it "goes on without a rest where the plan has none" do
      workout.sets.first.performance.update!(rest_between_sets: 0)
      log "Bench press 1"

      expect(response).to redirect_to(workout_run_path(workout))
    end

    it "finishes when no set is left" do
      log_until(workout, "Plank 1")
      get workout_run_path(workout)

      expect(response).to redirect_to(workout_finish_path(workout))
    end
  end

  describe "logging" do
    before { workout.start! }

    it "takes the shown values, or adjusted ones", :aggregate_failures do
      log "Bench press 1"
      log "Bench press 2", reps: "7", weight: "62.5"

      expect(set("Bench press 1")).to have_attributes(status: "done", reps: 8, weight: 60)
      expect(set("Bench press 2")).to have_attributes(status: "done", reps: 7, weight: 62.5)
    end

    it "changes nothing the second time and doesn't touch the next set", :aggregate_failures do
      log "Bench press 1", reps: "7"

      expect { travel(20.seconds) { log "Bench press 1" } }
        .not_to change { workout.reload.sets.map { [it.status, it.reps, it.completed_at] } }
      expect(response).to redirect_to(workout_rest_path(workout))
    end

    it "doesn't change a logged set from a stale page" do
      log "Bench press 1", reps: "7"

      expect { log "Bench press 1", reps: "8", remaining: "1" }.not_to change { workout.reload.sets.map(&:reps) }
    end

    it "corrects a logged set without moving the rest", :aggregate_failures do
      log "Bench press 1"
      logged = set("Bench press 1")

      travel(20.seconds) { patch exercise_set_log_path(logged), params: {reps: "5"} }

      expect(set("Bench press 1")).to have_attributes(reps: 5, completed_at: logged.completed_at)
      expect(response).to redirect_to(workout_run_path(workout))
    end

    it "reports impossible values and logs nothing", :aggregate_failures do
      log "Bench press 1", reps: "-3"

      expect(flash[:alert]).to include("Reps")
      expect(set("Bench press 1")).to be_planned
    end

    it "ignores anything but the values", :aggregate_failures do
      log "Bench press 1", number: "9", performance_id: "1", completed_at: "2000-01-01"

      expect(set("Bench press 1").completed_at).to be_within(1.minute).of(Time.current)
    end
  end

  it "undoes a set, also twice", :aggregate_failures do
    workout.start!
    log "Bench press 1"
    2.times { delete exercise_set_log_path(set("Bench press 1")) }

    expect(response).to redirect_to(workout_run_path(workout))
    expect(set("Bench press 1")).to have_attributes(status: "planned", completed_at: nil)
  end

  describe "skipping" do
    before { workout.start! }

    it "skips a set without a rest", :aggregate_failures do
      post exercise_set_skip_path(set("Bench press 1"))

      expect(response).to redirect_to(workout_run_path(workout))
      expect(set("Bench press 1")).to be_skipped
    end

    it "keeps a set that was logged in the meantime" do
      log "Bench press 1"
      post exercise_set_skip_path(set("Bench press 1"))

      expect(set("Bench press 1")).to be_done
    end

    it "skips what is left of an exercise" do
      log "Bench press 1"
      post item_skip_path(set("Bench press 2").item)

      expect(workout.reload.sets.first(3).map(&:status)).to eq(%w[done skipped planned])
    end
  end

  describe "the run screen" do
    before { workout.start! }

    it "shows the set to do and the note from last time", :aggregate_failures do
      log "Bench press 1"
      get workout_run_path(workout)

      expect(response.body).to have_css(".wk-now h2", text: "Bench press").and have_css(".wk-now", text: "Go to 60 kg.")
      expect(response.body).to have_css(".wk-appbar", text: "1 of 8 sets").and have_button("Log set")
      expect(response.body).to have_css(".wk-set--done[href]").and have_css(".wk-set--current", text: "now")
    end

    it "shows what follows", :aggregate_failures do
      get workout_run_path(workout)

      expect(response.body).to have_css(".wk-nextup", text: /After this · Superset A1\s+6 reps\s+Pull-up · round 1 of 2/)
      expect(response.body).to have_css(".wk-restchip", text: "2:00 rest after this set")
    end

    it "shows the rounds of a superset", :aggregate_failures do
      log_until(workout, "Bench press 2")
      get workout_run_path(workout)

      expect(response.body).to have_css(".wk-rounds__cell--active", text: "6").and have_css(".wk-now", text: "Superset A · round 1 of 2")
      expect(response.body).to have_css(".wk-nextup", text: "Then A2 · 0:15 rest")
      expect(response.body).to have_css(".wk-restchip", text: "1:30 rest after the round")
    end

    it "switches sides", :aggregate_failures do
      log_until(workout, "Bulgarian split squat 1 left")
      get workout_run_path(workout)

      expect(response.body).to have_button("Log right side").and have_css(".wk-now__side [aria-current]", text: "RIGHT")
      expect(response.body).to have_css("a.wk-set__line[data-turbo-frame='sheet']", text: "Left, done", count: 1)
      expect(response.body).to have_css(".wk-restchip", text: "1:20 rest after both sides")
    end

    it "is never stored, so going back shows the current set" do
      get workout_run_path(workout)

      expect(response.headers["Cache-Control"]).to eq("no-store")
    end

    it "takes the same number of queries for a bigger workout" do
      get workout_run_path(workout)
      queries = count_queries { get workout_run_path(workout) }
      items = [exercises.dip, exercises.back_squat, exercises.pull_up].map { performance_of(it, *[{reps: 8}] * 5) }
      WorkoutBuilder.replace!(workout, items: [*WorkoutBuilder.serialize(workout)["items"], *items, {type: "superset", items:}])

      expect(count_queries { get workout_run_path(workout) }).to eq(queries)
    end
  end

  describe "the timer" do
    before { workout.start! }

    it "is there for a timed set" do
      get exercise_set_timer_path(set("Plank 1"))

      expect(response.body).to have_css("[data-work-timer-seconds-value='#{set("Plank 1").seconds}']")
    end

    it "goes back to the run for a set without a time or that is done", :aggregate_failures do
      set("Plank 1").log!

      ["Bench press 1", "Plank 1"].each do |description|
        get exercise_set_timer_path(set(description))
        expect(response).to redirect_to(workout_run_path(workout))
      end
    end
  end

  describe "the rest screen" do
    before { workout.start! }

    it "counts from the logged set" do
      log "Bench press 1"
      travel(30.seconds) { get workout_rest_path(workout) }

      ends_at = ((set("Bench press 1").completed_at + 120.seconds).to_f * 1000).round
      expect(response.body).to have_css("[data-rest-timer-ends-at-value='#{ends_at}']", text: "Rest between sets")
    end

    it "shows what was logged and what is next", :aggregate_failures do
      log "Bench press 1"
      get workout_rest_path(workout)

      expect(response.body).to have_text("Logged · Bench press set 1 · 8 × 60 kg").and have_button("Undo")
      expect(response.body).to have_css(".wk-nextup", text: "Next up · set 2 of 2").and have_link("Skip rest", href: workout_run_path(workout))
    end

    it "offers notes for all exercises of the round" do
      workout.sets.take_while { !it.performance.superset_slot }.each(&:log!)
      workout.sets.select { it.performance.superset_slot && it.number == 1 }.each(&:log!)
      get workout_rest_path(workout)

      expect(Capybara.string(response.body).all(".plan-text label", visible: :all).map(&:text)).to eq(["Pull-up", "Dip"])
    end

    it "goes to the run screen with nothing to rest from" do
      get workout_rest_path(workout)

      expect(response).to redirect_to(workout_run_path(workout))
    end
  end

  describe "the sheet of a set" do
    before { workout.start! }

    def sheet(description)
      get new_exercise_set_log_path(set(description)), headers: {"Turbo-Frame" => "sheet"}
      response.body
    end

    it "offers the values the exercise has", :aggregate_failures do
      expect(sheet("Bench press 1")).to have_field("Reps", with: "8").and have_field("Weight · kg", with: "60").and have_text("Last time 8 × 57.5 kg")
      expect(sheet("Plank 1")).to have_field("Time", with: "0:45").and have_no_field("Weight · kg")
      expect(sheet("Bulgarian split squat 1 left")).to have_button("Log left side")
    end

    it "saves or undoes a logged set" do
      log "Bench press 1"

      expect(sheet("Bench press 1")).to have_button("Save").and have_button("Not done yet")
    end

    it "is a page of its own when opened directly" do
      get new_exercise_set_log_path(set("Bench press 1"))

      expect(response.body).to have_css("turbo-frame#sheet", count: 1).and have_link("Close", href: workout_run_path(workout))
    end
  end

  describe "finishing" do
    before { workout.start! }

    it "says what happens to the sets that are left", :aggregate_failures do
      log "Bench press 1"
      get workout_finish_path(workout)

      expect(response.body).to have_text("7 sets are not done yet. Finishing marks them as skipped.")
      expect(response.body).to have_link("Back to the workout", href: workout_run_path(workout))
      expect(response.body).to have_field("Next time: Bench press").and have_no_field("Next time: Plank")
    end

    it "saves the notes and skips the rest", :aggregate_failures do
      performance = log_until(workout, "Bench press 1").performance
      post workout_finish_path(workout), params: {next_time_notes: {performance.id => "Hold 60 kg."}}

      expect(response).to redirect_to(root_path)
      expect(workout.reload).to have_attributes(status: "completed", done_sets_count: 1, skipped_sets_count: 7)
      expect(performance.reload.next_time_notes).to eq("Hold 60 kg.")
    end

    it "copies on request, once", :aggregate_failures do
      expect { 2.times { post workout_finish_path(workout), params: {copy: "1"} } }.to change(Workout, :count).by(1)

      expect(Workout.last).to have_attributes(name: "Full body A", status: "planned")
      expect(response).to redirect_to(workout_path(workout))
    end

    it "refuses notes for another workout" do
      foreign = workouts.last_full_body_a.performances.first
      post workout_finish_path(workout), params: {next_time_notes: {foreign.id => "?"}}

      expect(response).to have_http_status(:not_found)
    end
  end
end
