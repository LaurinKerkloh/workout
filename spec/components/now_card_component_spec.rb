require "rails_helper"

RSpec.describe NowCardComponent, type: :component do
  it "shows the side switch with the done side in words of the design", :aggregate_failures do
    render_inline(described_class.new(name: "Split squat", reps: 10, weight: 16, side: :right, done_sides: [:left]))

    expect(page).to have_css("[role=group][aria-label=Side] [aria-current=true]", text: "RIGHT")
    expect(page).to have_css(".wk-now__side", text: "LEFT ✓")
    expect(page).to have_text("Reps · right")
  end

  it "shows bodyweight when there is no weight", :aggregate_failures do
    render_inline(described_class.new(name: "Plank", seconds: 45))

    expect(page).to have_text("0:45").and have_css("abbr[title=Bodyweight]", text: "BW")
    expect(page).to have_no_css(".wk-now__side")
  end
end
