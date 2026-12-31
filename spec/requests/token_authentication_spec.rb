RSpec.describe "Token authentication" do
  # The test environment has a null store, which counts nothing
  let(:counter) { ActiveSupport::Cache::MemoryStore.new }
  let(:token) { token_of(users.laurin) }

  {"/mcp" => :post, "/api/workouts" => :get}.each do |path, verb|
    describe path do
      define_method(:status_for) do |headers|
        public_send(verb, path, headers:, as: :json)
        response.status
      end

      it "asks for a token", :aggregate_failures do
        expect(status_for({})).to eq(401)
        expect(response.headers["WWW-Authenticate"]).to eq('Bearer realm="Workout"')
        expect(response.parsed_body).to eq("error" => "A valid bearer token is required")
      end

      it "refuses unknown and malformed tokens", :aggregate_failures do
        [token.chop, "#{token}x", token.upcase, "ä", ApiToken.last.token_digest].each do |wrong|
          expect(status_for(token_headers(wrong))).to eq(401)
          expect(response.headers["WWW-Authenticate"]).to include("invalid_token")
        end
      end

      it "refuses other headers and schemes", :aggregate_failures do
        ["Basic #{token}", "Bearer", "Bearer ", "Bearer #{token} #{token}", token].each do |header|
          expect(status_for("Authorization" => header)).to eq(401)
        end
      end

      it "refuses a revoked token", :aggregate_failures do
        expect(status_for(token_headers(token))).not_to eq(401)

        users.laurin.api_tokens.destroy_all
        expect(status_for(token_headers(token))).to eq(401)
      end

      it "doesn't accept the session of the app" do
        sign_in_as users.laurin

        expect(status_for({})).to eq(401)
      end

      it "sets no cookies" do
        status_for(token_headers)

        expect(response.headers["Set-Cookie"]).to be_blank
      end

      it "limits failed attempts, but not the client with a token", :aggregate_failures do
        allow(ActionController::API.cache_store).to receive(:increment) { |*args, **options| counter.increment(*args, **options) }

        expect(Array.new(11) { status_for(token_headers("wrong")) }).to eq([401] * 10 + [429])
        expect(status_for(token_headers)).not_to be_in([401, 429])
      end

      it "limits the size of the body" do
        post path, params: {name: "x" * 1.megabyte}, headers: token_headers, as: :json

        expect(response).to have_http_status(:content_too_large)
      end
    end
  end

  it "remembers when a token was used, without a write for every request", :aggregate_failures do
    get "/api/workouts", headers: token_headers
    record = users.laurin.api_tokens.last
    expect(record.last_used_at).to be_within(1.minute).of(Time.current)

    expect { travel(30.minutes) { get "/api/workouts", headers: token_headers } }.not_to change { record.reload.last_used_at }
    expect { travel(61.minutes) { get "/api/workouts", headers: token_headers } }.to change { record.reload.last_used_at }
  end
end
