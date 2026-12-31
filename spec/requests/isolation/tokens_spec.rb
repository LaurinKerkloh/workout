# Every MCP tool, called by Laurin while Robin has more recent workouts with the same exercises
module ToolCases
  ARGUMENTS = {
    "list_exercises" => -> { {} },
    "create_exercise" => -> { {name: "Cable fly", primary_muscles: ["Chest"], laterality: "bilateral", measure: "reps", weighted: true} },
    "workout_history" => -> { {} },
    "get_workout" => -> { {id: workouts.robins_draft.id} },
    "create_workout" => -> { {name: "New", items: []} },
    "update_workout" => -> { {id: workouts.robins_draft.id, name: "Mine"} }
  }.freeze

  UNKNOWN = ->(result) { expect(result.dig("content", 0, "text")).to eq("id: there is no workout #{workouts.robins_draft.id}") }
  CHECKS = {
    "list_exercises" => ->(result) { expect(result["structuredContent"].to_json).not_to match(/Robin|user|workout/) },
    "create_exercise" => ->(result) { expect(result["structuredContent"].to_json).not_to match(/Robin|user|workout/) },
    "workout_history" => ->(result) { expect(result["structuredContent"]["workouts"].pluck("id")).to eq([workouts.last_full_body_a.id]) },
    "get_workout" => UNKNOWN,
    "create_workout" => ->(result) { expect(Workout.find(result["structuredContent"]["id"]).user).to eq(users.laurin) },
    "update_workout" => UNKNOWN
  }.freeze
end

RSpec.describe "Isolation between users: tokens" do
  describe "the API" do
    def listed(query = "") = get("/api/workouts#{query}", headers: token_headers).then { response.parsed_body["workouts"].pluck("id") }

    it "lists and finds only one's own workouts", :aggregate_failures do
      expect(listed).to match_array(users.laurin.workouts.ids)
      expect(listed("?status=completed&exercise_id=#{exercises.bench_press.id}")).to eq([workouts.last_full_body_a.id])
      expect(listed("?exercise_id=#{exercises.dip.id}&status=completed")).to be_empty
    end

    it "creates workouts for the token's user and never names a user", :aggregate_failures do
      post "/api/workouts", params: {name: "New"}, headers: token_headers(token_of(users.robin)), as: :json

      expect(Workout.find(response.parsed_body["id"]).user).to eq(users.robin)
      expect(response.body).not_to match(/user|robin@/)
    end

    it "refuses to set the user", :aggregate_failures do
      expect { post "/api/workouts", params: {name: "New", user_id: users.laurin.id}, headers: token_headers(token_of(users.robin)), as: :json }
        .not_to change(Workout, :count)
      expect(response.parsed_body).to eq("error" => "user_id: unknown key")
    end
  end

  describe "the MCP tools" do
    def call_as(user, name, **arguments)
      rpc("tools/call", {name:, arguments:}, headers: token_headers(token_of(user)))["result"]
    end

    it "have a case each" do
      expect(ToolCases::CHECKS.keys).to match_array(WorkoutServer::TOOLS.map(&:name_value))
    end

    ToolCases::CHECKS.each do |name, check|
      it "act as the token's user: #{name}", :aggregate_failures do
        result = nil
        expect { result = call_as(users.laurin, name, **instance_exec(&ToolCases::ARGUMENTS.fetch(name))) }
          .not_to(change { users.robin.workouts.map { WorkoutBuilder.serialize(it) } })

        instance_exec(result, &check)
      end
    end

    it "work on one's own draft" do
      expect(call_as(users.robin, "update_workout", id: workouts.robins_draft.id, name: "Mine")["structuredContent"]).to include("name" => "Mine")
    end

    it "find nothing of others by exercise" do
      expect(call_as(users.laurin, "workout_history", exercise_id: exercises.dip.id)["structuredContent"]).to eq("workouts" => [])
    end

    it "refuse to set the user, and take none from the request", :aggregate_failures do
      result = rpc("tools/call", {name: "create_workout", arguments: {name: "New", items: [], user_id: users.robin.id}, _meta: {user: users.robin.id}})["result"]
      expect(result.dig("content", 0, "text")).to eq("user_id: unknown key")

      result = rpc("tools/call", {name: "create_workout", arguments: {name: "New", items: []}, _meta: {user: users.robin.id}})["result"]
      expect(Workout.find(result["structuredContent"]["id"]).user).to eq(users.laurin)
    end
  end
end
