require "rails_helper"

RSpec.describe "Rest timer", type: :system do
  # Previews render relative to the server's clock, so the examples pick the time left
  def visit_timer(left:, key: "set-1")
    visit "/rails/view_components/rest_timer_component/default?left=#{left}&key=#{key}"
    page.execute_script("window.finished = 0; document.addEventListener('rest-timer:finished', () => window.finished++)")
  end

  def seconds_left
    minutes, seconds = find("[role=timer]").text.split(":").map(&:to_i)
    minutes * 60 + seconds
  end

  it "counts down and adjusts by 15 seconds", :aggregate_failures do
    visit_timer(left: 60)
    expect(seconds_left).to be_between(55, 60)

    click_button "15 seconds more"
    expect(seconds_left).to be_between(68, 75)
    expect(page).to have_text("of 2:15")
  end

  it "keeps an adjusted end across a reload, per rest", :aggregate_failures do
    visit_timer(left: 60)
    2.times { click_button "15 seconds more" }
    visit_timer(left: 60)
    expect(page).to have_text("of 2:30")

    visit_timer(left: 60, key: "set-2")
    expect(page).to have_text("of 2:00")
  end

  it "finishes once at zero and never goes below", :aggregate_failures do
    visit_timer(left: 10)
    2.times { click_button "15 seconds less" }

    expect(page).to have_css("[role=timer]", text: "0:00", exact_text: true)
    expect(page).to have_css("[role=status]", text: "Rest is over", visible: :all)
    sleep 0.6 # two more ticks
    expect(page.evaluate_script("window.finished")).to eq(1)
  end
end
