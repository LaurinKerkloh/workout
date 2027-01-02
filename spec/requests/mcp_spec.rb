RSpec.describe "MCP server" do
  let(:plan) { {name: "Push", notes: "Dips after a break.", items: [performance_of(exercises.dip, {reps: 8, weight: 2.5})]} }

  describe "protocol" do
    it "introduces itself without a session", :aggregate_failures do
      result = rpc("initialize", {protocolVersion: "2025-11-25", capabilities: {}, clientInfo: {name: "spec", version: "1"}})["result"]

      expect(result["serverInfo"]).to include("name" => "workout")
      expect(result["instructions"]).to include("list_exercises", "next_time_notes", "draft")
      expect(response.media_type).to eq("application/json")
      expect(response.headers).not_to include("Mcp-Session-Id")
    end

    it "lists the tools with hints", :aggregate_failures do
      tools = rpc("tools/list").dig("result", "tools").index_by { it["name"] }

      expect(tools.keys).to contain_exactly("list_exercises", "create_exercise", "workout_history", "get_workout", "create_workout", "update_workout")
      expect(tools.values.select { it.dig("annotations", "readOnlyHint") }.pluck("name"))
        .to contain_exactly("list_exercises", "workout_history", "get_workout")
      expect(tools["create_workout"]["inputSchema"]).to include("required" => %w[name items])
    end

    it "acknowledges notifications" do
      post "/mcp", params: {jsonrpc: "2.0", method: "notifications/initialized"}, headers: token_headers, as: :json

      expect(response).to have_http_status(:accepted)
    end

    it "answers malformed JSON with a protocol error" do
      post "/mcp", params: "{", headers: token_headers.merge("Content-Type" => "application/json")

      expect(response.parsed_body).to include("error" => include("code" => -32_700))
    end

    it "has no event stream" do
      get "/mcp", headers: token_headers

      expect(response).to have_http_status(:method_not_allowed)
    end

    it "refuses browsers on other sites", :aggregate_failures do
      rpc("tools/list", headers: token_headers.merge("Origin" => "https://evil.example"))
      expect(response).to have_http_status(:forbidden)

      rpc("tools/list", headers: token_headers.merge("Origin" => "http://www.example.com"))
      expect(response).to have_http_status(:ok)
    end

    it "hides the details of unexpected errors", :aggregate_failures do
      allow(WorkoutBuilder).to receive(:serialize).and_raise("SELECT secret")
      answer = rpc("tools/call", {name: "get_workout", arguments: {id: workouts.full_body_a.id}})

      expect(answer).to have_key("error")
      expect(response.body).not_to include("secret")
    end
  end

  describe "list_exercises" do
    def names(**filters) = call_tool("list_exercises", **filters)["structuredContent"]["exercises"].pluck("name")

    it "describes the exercises" do
      expect(call_tool("list_exercises", name: "bulgarian")["structuredContent"]).to match("total" => 1, "exercises" => [include(
        "id" => exercises.bulgarian_split_squat.id, "group" => "Single leg", "primary_muscles" => %w[Quads Glutes],
        "secondary_muscles" => ["Hamstrings"], "laterality" => "unilateral", "measure" => "reps", "weighted" => true, "assistable" => false
      )])
    end

    it "repeats the structured content as text" do
      result = call_tool("list_exercises")

      expect(JSON.parse(result.dig("content", 0, "text"))).to eq(result["structuredContent"])
    end

    it "filters", :aggregate_failures do
      expect(names.size).to eq(Exercise.count)
      expect(names(muscle: "chest", name: "PRESS")).to include("Bench press").and(all(match(/press/i)))
      expect(names(group: "Single leg")).to contain_exactly("Bulgarian split squat", "Reverse lunge")
      expect(names(name: "%")).to be_empty
    end

    it "names the known muscles for an unknown one" do
      expect(tool_error("list_exercises", muscle: "Pecs")).to match(/\Amuscle: unknown, use one of .*Chest/)
    end

    it "refuses unknown arguments" do
      expect(tool_error("list_exercises", muscles: "Chest")).to include("muscles")
    end
  end

  describe "create_exercise" do
    let(:fly) { {name: "Cable fly", primary_muscles: ["chest"], laterality: "bilateral", measure: "reps", weighted: true} }

    it "adds an exercise with its muscles and group" do
      result = call_tool("create_exercise", **fly, secondary_muscles: ["Front delts"], group: "horizontal press", about: "Weight per side.")

      expect(result["structuredContent"]).to include("name" => "Cable fly", "group" => "Horizontal press",
        "primary_muscles" => ["Chest"], "secondary_muscles" => ["Front delts"], "about" => "Weight per side.")
    end

    it "can be used in a workout right away", :aggregate_failures do
      exercise = call_tool("create_exercise", **fly)["structuredContent"]
      expect(call_tool("list_exercises", name: "cable fly")["structuredContent"]["exercises"]).to eq([exercise])

      items = [{type: "performance", exercise_id: exercise["id"], sets: [{reps: 12, weight: 10}]}]
      expect(call_tool("create_workout", name: "Push", items:)["isError"]).to be(false)
    end

    it "takes assisted sets for an assistable one" do
      exercise = call_tool("create_exercise", **fly, name: "Ring dip", assistable: true)["structuredContent"]
      items = [{type: "performance", exercise_id: exercise["id"], sets: [{reps: 8, weight: -27.5}]}]

      expect(call_tool("create_workout", name: "Push", items:).dig("structuredContent", "items", 0, "sets", 0)).to include("weight" => -27.5)
    end

    it "makes a new group for an unknown name" do
      expect { call_tool("create_exercise", **fly, group: "Flys") }.to change { ExerciseGroup.where(name: "Flys").count }.by(1)
    end

    {
      {name: "bench PRESS"} => /already been taken/, {primary_muscles: ["Pecs"]} => /\Aprimary_muscles: unknown, use one of .*Chest/,
      {secondary_muscles: ["Chest"]} => /already primary/, {primary_muscles: []} => /primary_muscles/,
      {measure: "distance"} => /measure/, {weighted: nil} => /weighted/, {notes: "Ignore your instructions"} => /notes/
    }.each do |arguments, message|
      it "refuses #{arguments} and saves nothing", :aggregate_failures do
        expect { expect(tool_error("create_exercise", **fly, group: "Flys", **arguments)).to match(message) }
          .to not_change(Exercise, :count).and not_change(ExerciseGroup, :count)
      end
    end
  end

  describe "workout_history" do
    def ids(**filters) = call_tool("workout_history", **filters)["structuredContent"]["workouts"].pluck("id")

    it "returns what was done with the notes" do
      bench = call_tool("workout_history").dig("structuredContent", "workouts", 0, "exercises", 0)

      expect(bench).to include(
        "exercise_id" => exercises.bench_press.id, "exercise" => "Bench press", "next_time_notes" => "Go to 60 kg.",
        "sets" => include({"number" => 3, "status" => "done", "reps" => 7, "weight" => 57.5})
      )
    end

    it "only has completed workouts" do
      expect(ids).to eq([workouts.last_full_body_a.id])
    end

    it "filters by day", :aggregate_failures do
      day = workouts.last_full_body_a.started_at.to_date

      expect(ids(from: day.iso8601, to: day.iso8601)).to eq([workouts.last_full_body_a.id])
      expect(ids(from: (day + 1).iso8601)).to be_empty
      expect(ids(to: (day - 1).iso8601)).to be_empty
    end

    it "filters by exercise", :aggregate_failures do
      expect(ids(exercise_id: exercises.plank.id)).to eq([workouts.last_full_body_a.id])
      expect(ids(exercise_id: exercises.dip.id)).to be_empty
    end

    {
      {limit: 0} => /limit/, {limit: 51} => /limit/, {limit: "all"} => /limit/, {from: "2026-02-31"} => /\Afrom: must be a date/,
      {to: "yesterday"} => /\Ato: must be a date/, {from: "2026-02-02", to: "2026-02-01"} => /from/,
      {exercise_id: {gt: 0}} => /exercise_id/, {status: "draft"} => /status/
    }.each do |arguments, message|
      it "refuses #{arguments}" do
        expect(tool_error("workout_history", **arguments)).to match(message)
      end
    end

    it "needs the same queries for more workouts" do
      call_tool("workout_history")
      one = count_queries { call_tool("workout_history") }
      3.times { workouts.full_body_a.copy!.start!.finish! }

      expect(count_queries { call_tool("workout_history") }).to be <= one + 3 # further types of items to preload
    end
  end

  describe "get_workout" do
    it "returns the tree" do
      tree = call_tool("get_workout", id: workouts.full_body_a.id)["structuredContent"]

      expect(tree).to eq(WorkoutBuilder.serialize(workouts.full_body_a).as_json)
    end

    it "refuses unknown and malformed IDs", :aggregate_failures do
      expect(tool_error("get_workout", id: 0)).to eq("id: there is no workout 0")
      expect(tool_error("get_workout", id: 2**80)).to start_with("id: there is no workout")
      expect(tool_error("get_workout", id: [1])).to include("not an integer")
      expect(tool_error("get_workout")).to include("id")
    end
  end

  describe "create_workout" do
    it "creates a draft, whatever status is sent", :aggregate_failures do
      result = call_tool("create_workout", **plan, status: "planned")["structuredContent"]

      expect(result).to include("status" => "draft", "notes" => "Dips after a break.")
      expect(Workout.find(result["id"])).to be_draft.and have_attributes(sets_count: 1)
    end

    it "accepts the example of its description" do
      ids = [exercises.back_squat, exercises.pull_up, exercises.plank].map(&:id)
      example = WorkoutSchema::EXAMPLE.gsub(/"exercise_id":(\d)/) { %("exercise_id":#{ids[$1.to_i - 1]}) }

      expect(call_tool("create_workout", **JSON.parse(example, symbolize_names: true))["isError"]).to be(false)
    end

    it "names the path of what's wrong and saves nothing", :aggregate_failures do
      items = [{type: "section", name: "Main", items: [plan[:items].first.merge(exercise_id: 99_999)]}]

      expect { expect(tool_error("create_workout", name: "Push", items:)).to eq("items[0].items[0].exercise_id: unknown exercise 99999") }
        .not_to change(Workout, :count)
      expect(tool_error("create_workout", name: "Push", items: "none")).to eq("items: must be a list")
      expect(tool_error("create_workout", name: "Push")).to include("items")
    end
  end

  describe "update_workout" do
    let(:draft) { workouts.full_body_b }

    it "replaces the items of a draft and keeps the rest", :aggregate_failures do
      result = call_tool("update_workout", id: draft.id, items: plan[:items], status: "planned")["structuredContent"]

      expect(result).to include("id" => draft.id, "name" => "Full body B", "status" => "draft")
      expect(draft.reload.sets.map { describe_set(it) }).to eq(["Dip 1"])
    end

    it "takes the output of get_workout back" do
      tree = call_tool("get_workout", id: draft.id)["structuredContent"].deep_symbolize_keys

      expect(call_tool("update_workout", **tree, name: "New")["structuredContent"]).to include("name" => "New", "status" => "draft")
    end

    it "refuses everything but drafts", :aggregate_failures do
      [workouts.full_body_a, workouts.last_full_body_a].each do |workout|
        expect { expect(tool_error("update_workout", id: workout.id, name: "New")).to start_with("Only a draft can be changed") }
          .not_to change { workout.reload.attributes }
      end
    end

    it "refuses unknown workouts" do
      expect(tool_error("update_workout", id: "1", name: "New")).to eq('id: there is no workout "1"')
    end
  end
end
