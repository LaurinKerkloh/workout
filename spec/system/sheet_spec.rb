require "rails_helper"

RSpec.describe "Sheet", type: :system do
  def modal?
    page.evaluate_script("document.querySelector('dialog').matches(':modal')")
  end

  it "opens from its trigger, closes with Escape and gives the focus back", :aggregate_failures do
    visit "/rails/view_components/sheet_component/with_trigger"
    expect(page).to have_no_button("Copy as new")

    click_button "Workout menu"
    expect(page).to have_button("Copy as new")
    expect(modal?).to be(true)
    expect(page.evaluate_script("document.activeElement.textContent")).to eq("Workout")

    page.driver.browser.action.send_keys(:escape).perform
    expect(page).to have_no_button("Copy as new")
    expect(page.evaluate_script("document.activeElement.getAttribute('aria-label')")).to eq("Workout menu")
  end

  it "closes on the backdrop but not inside the sheet", :aggregate_failures do
    visit "/rails/view_components/sheet_component/with_trigger"
    click_button "Workout menu"
    find("dialog h2").click
    expect(page).to have_button("Copy as new")

    page.driver.browser.action.move_to_location(100, 50).click.perform
    expect(page).to have_no_button("Copy as new")
  end

  it "is modal right away when rendered open, and goes to its close URL", :aggregate_failures do
    visit "/rails/view_components/sheet_component/swap"
    expect(page).to have_css("dialog:modal")

    click_link "Close"
    expect(page).to have_text("Workout approved")
  end

  it "empties its Turbo frame" do
    visit "/rails/view_components/sheet_component/in_frame"
    click_button "Close"

    expect(page).to have_no_css("turbo-frame *", visible: :all)
  end
end
