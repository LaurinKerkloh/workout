# Every route that takes an ID, asked for Laurin's records by Robin. The list comes from the routes, so a new one needs
# a case here.
module OwnedRoutes
  # controller#action => Laurin's record in a state that allows the action, and parameters
  CASES = {
    "api_tokens#destroy" => -> { [token_of(users.laurin) && users.laurin.api_tokens.last] },
    "workouts#show" => -> { [workout] },
    "workouts#edit" => -> { [workout] },
    "workouts#update" => -> { [workout, {workout: {name: "Mine"}}] },
    "workouts#destroy" => -> { [workout] },
    "workouts/approvals#create" => -> { [workouts.full_body_b] },
    "workouts/copies#create" => -> { [workouts.last_full_body_a] },
    "workouts/runs#show" => -> { [training] },
    "workouts/runs#create" => -> { [workout] },
    "workouts/rests#show" => -> { [training] },
    "workouts/finishes#show" => -> { [training] },
    "workouts/finishes#create" => -> { [training, {next_time_notes: {bench.performance.id => "Mine"}}] },
    "workouts/items#new" => -> { [workout] },
    "workouts/items#create" => -> { [workout, {type: "section", name: "Mine"}] },
    "items#show" => -> { [bench] },
    "items#edit" => -> { [bench] },
    "items#update" => -> { [bench, {item: {notes: "Mine"}}] },
    "items#destroy" => -> { [bench] },
    "items/swaps#show" => -> { [bench] },
    "items/swaps#update" => -> { [bench, {exercise_id: exercises.incline_bench_press.id}] },
    "items/positions#update" => -> { [bench, {position: 2}] },
    "items/rests#edit" => -> { [bench] },
    "items/rests#update" => -> { [bench, {item: {rest_after_seconds: 5}}] },
    "items/dissolutions#create" => -> { [workout.superset_items.first] },
    "items/sets#create" => -> { [bench] },
    "items/sets#update" => -> { bench.sets.first.update!(reps: 3) && [bench, {set_id: bench.sets.first.id}] },
    "items/skips#create" => -> { [training.performances.first.item] },
    "exercise_sets#update" => -> { [bench.sets.first, {exercise_set: {reps: 1}}] },
    "exercise_sets#destroy" => -> { [bench.sets.first] },
    "exercise_sets/logs#new" => -> { [training.sets.first] },
    "exercise_sets/logs#create" => -> { [training.sets.second] },
    "exercise_sets/logs#update" => -> { [training.sets.first, {reps: 1}] },
    "exercise_sets/logs#destroy" => -> { [training.sets.first] },
    "exercise_sets/timers#show" => -> { [training.sets.find(&:timed?)] },
    "exercise_sets/skips#create" => -> { [training.sets.second] },
    "api/workouts#show" => -> { [workouts.full_body_b] },
    "api/workouts#update" => -> { [workouts.full_body_b, {name: "Mine"}] }
  }.freeze

  # Not anybody's: the shared library, and pages that check a signed token instead of a user
  NOT_OWNED = %w[exercises#edit exercises#update exercises#destroy passwords#edit passwords#update].freeze

  FRAMEWORK = %r{\A(rails/|turbo/|view_component)}
  WITH_ID = Rails.application.routes.routes.select do |route|
    route.required_parts.any? && !route.requirements[:controller].to_s.match?(FRAMEWORK)
  end

  # What the browser sends for pages, sheets and changes from the editor
  HEADERS = {
    "a page" => {}, "a sheet" => {"Turbo-Frame" => "sheet"}, "a stream" => {"Accept" => "text/vnd.turbo-stream.html, text/html"}
  }.freeze

  def self.action(route) = route.requirements.values_at(:controller, :action).join("#")

  def self.owned = WITH_ID.reject { NOT_OWNED.include?(action(it)) }
end

RSpec.describe "Isolation between users: routes" do
  let(:workout) { workouts.full_body_a }
  let(:bench) { workout.performances.first.item }
  # In progress with one set done and a rest running
  let(:training) { workout.tap { it.start!.sets.first.log! } }

  # Everything that belongs to users
  def owned_records
    [Workout, Item, Section, Superset, Performance, ExerciseSet].map { |model| model.order(:id).map(&:attributes) }
      .push(ApiToken.order(:id).pluck(:id, :user_id, :name))
  end

  it "has a case for every route that takes an ID" do
    expect(OwnedRoutes::CASES.keys + OwnedRoutes::NOT_OWNED)
      .to match_array(OwnedRoutes::WITH_ID.map { OwnedRoutes.action(it) }.uniq)
  end

  OwnedRoutes.owned.each do |route|
    describe "#{route.verb} #{route.path.spec.to_s.delete_suffix("(.:format)")}" do
      let(:prepared) { instance_exec(&OwnedRoutes::CASES.fetch(OwnedRoutes.action(route))) }
      let(:api) { route.requirements[:controller].start_with?("api/") }

      before { [prepared, token_of(users.laurin), token_of(users.robin)] }

      define_method(:attempt) do |user, headers|
        sign_in_as user unless api
        record, params = prepared
        options = api ? {headers: token_headers(token_of(user)), as: :json} : {headers:}
        public_send(route.verb.downcase, route.format(route.required_parts.sole => record.id), params:, **options)
      end

      OwnedRoutes::HEADERS.each do |kind, headers|
        it "is a 404 for another user who asks for #{kind}, and changes nothing", :aggregate_failures do
          expect { attempt(users.robin, headers) }.not_to(change { owned_records })
          expect(response).to have_http_status(:not_found)
        end
      end

      # So that the 404 is about the user and not about a broken request
      it "works for the owner", :aggregate_failures do
        before = owned_records
        attempt(users.laurin, (route.verb == "GET") ? {"Turbo-Frame" => "sheet"} : {})

        expect(response).not_to have_http_status(:not_found)
        expect(owned_records == before).to be(route.verb == "GET")
      end
    end
  end
end
