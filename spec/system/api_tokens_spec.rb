RSpec.describe "API tokens" do
  it "shows a new token once, also not on the way back, and revokes it", :aggregate_failures do
    sign_in_as users.laurin
    visit settings_path
    click_link "New token"
    fill_in "Name", with: "Laptop"
    click_button "Create token"
    token = find("code", text: /\Aworkout_/).text
    click_link "Done"
    expect(page).to have_text("Laptop")
    page.go_back
    expect(page).to have_css("h1", text: "Settings").and have_no_text(token)

    accept_confirm { click_button "Revoke Laptop" }
    expect(page).to have_text("Laptop revoked").and have_no_button("Revoke Laptop")
  end
end
