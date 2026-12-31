RSpec.describe "API tokens" do
  before { sign_in_as users.laurin }

  def create_token(name = "Laptop")
    post api_tokens_path, params: {api_token: {name:}}
    Capybara.string(response.body).first("code.app-token").text
  end

  it "shows a new token, which then works", :aggregate_failures do
    token = create_token

    expect(response).to have_http_status(:ok)
    expect(token).to match(/\Aworkout_\w{40}\z/)
    get "/api/workouts", headers: token_headers(token)
    expect(response).to have_http_status(:ok)
  end

  it "keeps the new token out of caches and cookies", :aggregate_failures do
    token = create_token

    expect(response.headers["Cache-Control"]).to eq("no-store")
    expect(response.body).to have_css("meta[name='turbo-cache-control'][content='no-cache']", visible: :all)
    expect(session.to_h.to_s + response.headers["Set-Cookie"].to_s).not_to include(token)
  end

  it "shows it only once", :aggregate_failures do
    token = create_token
    get settings_path

    expect(response.body).to have_text("Laptop").and have_text("never used")
    expect(response.body).not_to include(token)
  end

  it "stores only a digest" do
    token = create_token

    expect(ApiToken.last.attributes.values.map(&:to_s)).to include(Digest::SHA256.hexdigest(token)).and(not_include(token))
  end

  def logged
    log = StringIO.new
    logger = ActiveSupport::Logger.new(log)
    Rails.logger.broadcast_to(logger)
    yield
    log.string
  ensure
    Rails.logger.stop_broadcasting_to(logger)
  end

  it "logs neither the token nor its digest", :aggregate_failures do
    token = nil
    log = logged { %w[/api/workouts /mcp].each { |path| get path, headers: token_headers(token ||= create_token) } }

    expect(log).to include("/api_tokens", "/api/workouts", "/mcp", "INSERT INTO \"api_tokens\"")
    [token, ApiToken.digest(token)].each { expect(log).not_to include(it) }
  end

  it "needs a name of its own", :aggregate_failures do
    create_token
    ["", "laptop", "x" * 101].each do |name|
      expect { post api_tokens_path, params: {api_token: {name:}} }.not_to change(ApiToken, :count)
      expect(response.body).to have_css("#api_token_name_error")
    end
  end

  it "takes nothing but the name" do
    post api_tokens_path, params: {api_token: {name: "Laptop", token_digest: ApiToken.digest("known"), user_id: 0}}

    expect(ApiToken.last).to have_attributes(user: users.laurin, token_digest: satisfy { it != ApiToken.digest("known") })
  end

  it "revokes a token", :aggregate_failures do
    create_token
    delete api_token_path(ApiToken.last)
    follow_redirect!

    expect(response.body).to have_css("[role='status']", text: "Laptop revoked").and have_no_button("Revoke Laptop")
    expect(ApiToken.count).to eq(0)
  end
end
