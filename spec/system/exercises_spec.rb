RSpec.describe "Exercise library" do
  it "creates an exercise and finds it while typing", :aggregate_failures do
    visit exercises_path
    fill_in "Email address", with: users.laurin.email_address
    fill_in "Password", with: "password"
    click_button "Sign in"

    click_link "New exercise"
    fill_in "Name", with: "Cable fly"
    fill_in "Exercise group", with: "Flys"
    within("fieldset", text: "Primary muscles") { find("label", text: "Chest").click }
    # A muscle has one role, so this takes it away from the primary ones
    within("fieldset", text: "Secondary muscles") { find("label", text: "Chest").click }
    within("fieldset", text: "Primary muscles") { find("label", text: "Side delts").click }
    click_button "Save exercise"
    expect(page).to have_text("Cable fly saved")

    fill_in "Search by name", with: "fly"
    expect(page).to have_css(".wk-row", count: 1, text: "Side delts · Chest")
    expect(page).to have_current_path(exercises_path(name: "fly"))

    # Not from the page as it is: a click in the millisecond in which Turbo updates the URL gets lost
    visit current_path + "?name=fly"
    click_link "Cable fly"
    expect(page).to have_field("Exercise group", with: "Flys")
    accept_confirm { click_button "Delete exercise" }
    expect(page).to have_text("Cable fly deleted")
  end
end
