RSpec.describe "Workouts API", :api_token do
  let(:plan) { {name: "Push", items: [performance_of(exercises.dip, {reps: 8})]} }

  def request_json(verb, path, params = nil)
    public_send(verb, path, params:, headers: token_headers, as: :json)
    response.parsed_body
  end

  describe "GET /api/workouts" do
    def names(query = "") = request_json(:get, "/api/workouts#{query}")["workouts"].pluck("name")

    it "lists summaries" do
      expect(request_json(:get, "/api/workouts?status=completed")["workouts"]).to contain_exactly(
        include("id" => workouts.last_full_body_a.id, "status" => "completed", "exercises_count" => 2, "sets_count" => 5, "done_sets_count" => 4)
      )
    end

    it "filters and limits", :aggregate_failures do
      expect(names).to eq(["Full body B", "Full body A", "Full body A"])
      expect(names("?limit=1")).to eq(["Full body B"])
      expect(names("?exercise_id=#{exercises.back_squat.id}")).to eq(["Full body B"])
    end

    it "refuses bad filters", :aggregate_failures do
      %w[limit=1000 limit=x status=deleted from=today exercise_id=1%20OR%201].each do |query|
        expect(request_json(:get, "/api/workouts?#{query}")["error"]).to start_with(query[/\w+/])
        expect(response).to have_http_status(:bad_request)
      end
    end

    it "needs the same queries for more workouts" do
      names
      few = count_queries { names }
      3.times { workouts.full_body_a.copy! }

      expect(count_queries { names }).to eq(few)
    end
  end

  describe "GET /api/workouts/:id" do
    it "returns the tree" do
      expect(request_json(:get, "/api/workouts/#{workouts.full_body_a.id}")).to eq(WorkoutBuilder.serialize(workouts.full_body_a).as_json)
    end

    it "answers 404 in JSON", :aggregate_failures do
      expect(request_json(:get, "/api/workouts/0")).to eq("error" => "Not found")
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "POST /api/workouts" do
    it "creates a draft, whatever status is sent", :aggregate_failures do
      body = request_json(:post, "/api/workouts", {**plan, status: "planned"})

      expect(response).to have_http_status(:created)
      expect(response.location).to end_with("/api/workouts/#{body["id"]}")
      expect(Workout.find(body["id"])).to be_draft.and have_attributes(name: "Push", sets_count: 1)
    end

    it "names the path of what's wrong", :aggregate_failures do
      body = request_json(:post, "/api/workouts", {name: "Push", items: [{type: "circuit"}]})

      expect(response).to have_http_status(:unprocessable_content)
      expect(body["error"]).to start_with("items[0].type")
    end

    it "refuses malformed JSON", :aggregate_failures do
      post "/api/workouts", params: "{", headers: token_headers.merge("Content-Type" => "application/json")

      expect(response).to have_http_status(:bad_request)
      expect(response.parsed_body).to eq("error" => "The body is not valid JSON")
    end
  end

  describe "PATCH /api/workouts/:id" do
    it "changes a draft", :aggregate_failures do
      expect(request_json(:patch, "/api/workouts/#{workouts.full_body_b.id}", {name: "Legs"})).to include("name" => "Legs", "status" => "draft")
      expect(workouts.full_body_b.reload.sets_count).to eq(1)
    end

    it "refuses everything but drafts", :aggregate_failures do
      expect(request_json(:patch, "/api/workouts/#{workouts.full_body_a.id}", {name: "Legs"})["error"]).to start_with("Only a draft")
      expect(response).to have_http_status(:conflict)
    end
  end
end
