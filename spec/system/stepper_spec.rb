require "rails_helper"

RSpec.describe "Stepper", type: :system do
  before { visit "/rails/view_components/stepper_component/default" }

  def submitted(name)
    page.evaluate_script("document.querySelector('input[name=#{name}]').value")
  end

  it "steps within its limits", :aggregate_failures do
    click_button "More reps"
    expect(page).to have_field("Reps · set 2", with: "9")

    fill_in "Reps · set 2", with: "1\t"
    click_button "Fewer reps"
    expect(page).to have_field("Reps · set 2", with: "1")
  end

  it "accepts typed values with a decimal comma and restores the last value for nonsense", :aggregate_failures do
    fill_in "Weight · kg", with: "61,5\t"
    expect(page).to have_field("Weight · kg", with: "61.5")

    fill_in "Weight · kg", with: "heavy\t"
    expect(page).to have_field("Weight · kg", with: "61.5")

    fill_in "Weight · kg", with: "9999\t"
    expect(page).to have_field("Weight · kg", with: "500")
  end

  it "shows times as a clock and submits seconds", :aggregate_failures do
    3.times { click_button "Increase time" }
    expect(page).to have_field("Time", with: "1:00")
    expect(submitted("seconds")).to eq("60")

    fill_in "Time", with: "130\t"
    expect(page).to have_field("Time", with: "1:30")
    expect(submitted("seconds")).to eq("90")
  end

  it "starts empty and counts from zero" do
    click_button "Increase added weight"

    expect(page).to have_field("Added weight · kg", with: "2.5")
  end

  it "types negative numbers with the toggle and steps through zero", :aggregate_failures do
    click_button "Assisted"
    fill_in "Load · kg", with: "2.5\t"
    expect(submitted("load")).to eq("-2.5")

    2.times { click_button "Increase load" }
    expect(page).to have_field("Load · kg", with: "2.5").and have_css("button[aria-pressed=false]", text: "Assisted")

    click_button "Assisted"
    expect(page).to have_field("Load · kg", with: "-2.5").and have_css("button[aria-pressed=true]", text: "Assisted")
  end

  it "fires one change per change, typed or stepped" do
    page.execute_script("window.changes = []; document.addEventListener('change', e => changes.push(e.target.name + '=' + e.target.value))")
    click_button "More reps"
    fill_in "Reps · set 2", with: "12\t"
    fill_in "Time", with: "50\t"

    expect(page.evaluate_script("window.changes")).to eq(["reps=9", "reps=12", "seconds=50"])
  end
end
