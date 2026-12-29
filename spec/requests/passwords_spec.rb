RSpec.describe "Passwords" do
  include ActiveJob::TestHelper

  let(:user) { users.laurin }

  it "emails a reset link" do
    expect { post passwords_path, params: {email_address: user.email_address} }
      .to have_enqueued_mail(PasswordsMailer, :reset).with(user)
  end

  it "answers the same for an unknown address", :aggregate_failures do
    expect { post passwords_path, params: {email_address: "nobody@example.com"} }.not_to have_enqueued_mail

    expect(response).to redirect_to(new_session_path)
    expect(flash[:notice]).to eq("If that address has an account, a reset link is on its way.")
  end

  def reset_password(**params)
    put password_path(user.password_reset_token), params: params
  end

  it "changes the password" do
    reset_password password: "new password", password_confirmation: "new password"
    sign_in_as user, password: "new password"

    expect(user.sessions.count).to eq(1)
  end

  it "ends every session with the change", :aggregate_failures do
    sign_in_as user
    reset_password password: "new password", password_confirmation: "new password"

    expect(user.sessions).to be_empty
    get settings_path
    expect(response).to redirect_to(new_session_path)
  end

  {
    "differ" => [{password: "new password", password_confirmation: "other password"}, "Password confirmation doesn't match Password"],
    "are too short" => [{password: "short", password_confirmation: "short"}, "Password is too short (minimum is 8 characters)"],
    "are blank" => [{password: "", password_confirmation: ""}, "Enter a new password."],
    "are malformed" => [{password: ["new password"]}, "Enter a new password."]
  }.each do |problem, (params, message)|
    it "keeps the old password when the new ones #{problem}", :aggregate_failures do
      sign_in_as user
      reset_password(**params)

      expect(flash[:alert]).to eq(message)
      expect(user.reload.authenticate("password")).to be_truthy
      expect(user.sessions.count).to eq(1)
    end
  end

  it "rejects an invalid token" do
    get edit_password_path("nonsense")

    expect(response).to redirect_to(new_password_path)
  end

  it "shows the form for a valid token" do
    get edit_password_path(user.password_reset_token)

    expect(response.body).to have_field("New password").and have_field("Repeat new password")
  end
end
