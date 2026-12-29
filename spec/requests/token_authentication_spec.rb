RSpec.describe "Token authentication" do
  # The test environment has a null store, which counts nothing
  let(:counter) { ActiveSupport::Cache::MemoryStore.new }

  {"/mcp" => :post, "/api/workouts" => :get}.each do |path, verb|
    describe path do
      def status_for(verb, path, headers)
        public_send(verb, path, headers:, as: :json)
        response.status
      end

      it "asks for a token", :aggregate_failures, :api_token do
        expect(status_for(verb, path, {})).to eq(401)
        expect(response.headers["WWW-Authenticate"]).to eq('Bearer realm="Workout"')
      end

      it "refuses other tokens and schemes", :aggregate_failures, :api_token do
        [ApiHelpers::TOKEN.chop, "#{ApiHelpers::TOKEN}x", "ä"].each do |token|
          expect(status_for(verb, path, token_headers(token))).to eq(401)
          expect(response.headers["WWW-Authenticate"]).to include("invalid_token")
        end
        expect(status_for(verb, path, "Authorization" => "Basic #{ApiHelpers::TOKEN}")).to eq(401)
      end

      it "doesn't accept the session of the app", :api_token do
        sign_in_as users.laurin

        expect(status_for(verb, path, {})).to eq(401)
      end

      [nil, "", "too-short"].each do |token|
        it "stays closed with #{token.inspect} as the configured token" do
          allow(Rails.application.credentials).to receive(:mcp_token).and_return(nil)

          expect(with_token(token) { status_for(verb, path, token_headers(token.to_s)) }).to eq(401)
        end
      end

      it "limits failed attempts, but not the client with the token", :aggregate_failures, :api_token do
        allow(ActionController::API.cache_store).to receive(:increment) { |*args, **options| counter.increment(*args, **options) }

        expect(Array.new(11) { status_for(verb, path, token_headers("wrong")) }).to eq([401] * 10 + [429])
        expect(status_for(verb, path, token_headers)).not_to be_in([401, 429])
      end

      it "limits the size of the body", :api_token do
        post path, params: {name: "x" * 1.megabyte}, headers: token_headers, as: :json

        expect(response).to have_http_status(:content_too_large)
      end
    end
  end

  it "accepts a token from the credentials" do
    with_token(nil) do
      allow(Rails.application.credentials).to receive(:mcp_token).and_return(ApiHelpers::TOKEN)
      get "/api/workouts", headers: token_headers
    end

    expect(response).to have_http_status(:ok)
  end
end
