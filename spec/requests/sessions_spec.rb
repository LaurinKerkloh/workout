RSpec.describe "Sessions" do
  it "shows the sign-in page without a way to sign up", :aggregate_failures do
    get new_session_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to have_field("Email address").and have_field("Password").and have_button("Sign in")
    expect(response.body).to have_no_link(text: /sign up/i)
  end

  it "keeps signed-out visitors out" do
    get settings_path

    expect(response).to redirect_to(new_session_path)
  end

  it "signs in and returns to the requested page" do
    get settings_path
    sign_in_as users.laurin

    expect(response).to redirect_to(settings_url)
  end

  it "does not return to a form submission after signing in" do
    patch settings_path, params: {theme: "latte"}
    sign_in_as users.laurin

    expect(response).to redirect_to(root_url)
  end

  it "leaves the frame when a signed-out request comes from inside one", :aggregate_failures do
    get settings_path, headers: {"Turbo-Frame" => "sheet"}
    get new_session_path, headers: {"Turbo-Frame" => "sheet"}
    expect(response.body).to have_css("meta[name='turbo-visit-control'][content='reload']", visible: :all)

    sign_in_as users.laurin
    expect(response).to redirect_to(root_url)
  end

  it "sends signed-in visitors on from the sign-in page" do
    sign_in_as users.laurin
    get new_session_path

    expect(response).to redirect_to(root_path)
  end

  it "rejects a wrong password with an alert", :aggregate_failures do
    sign_in_as users.laurin, password: "wrong"
    follow_redirect!

    expect(response.body).to have_css("[role='alert']", text: "Try another email address or password.")
    get settings_path
    expect(response).to redirect_to(new_session_path)
  end

  it "treats malformed credentials as wrong ones" do
    post session_path, params: {email_address: {x: 1}, password: ["password"]}

    expect(response).to redirect_to(new_session_path)
  end

  it "limits sign-in attempts", :aggregate_failures do
    # The test environment's null store doesn't count
    allow(SessionsController.cache_store).to receive(:increment).and_return(11)
    sign_in_as users.laurin

    expect(response).to redirect_to(new_session_path)
    expect(flash[:alert]).to eq("Try again later.")
    expect(users.laurin.sessions).to be_empty
  end

  it "signs out", :aggregate_failures do
    sign_in_as users.laurin
    delete session_path

    expect(users.laurin.sessions).to be_empty
    get settings_path
    expect(response).to redirect_to(new_session_path)
  end
end
