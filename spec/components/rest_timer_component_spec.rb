require "rails_helper"

RSpec.describe RestTimerComponent, type: :component do
  include ActiveSupport::Testing::TimeHelpers

  it "renders the time left before JavaScript runs", :aggregate_failures do
    freeze_time { render_inline(described_class.new(label: "Rest between sets", seconds: 120, ends_at: 72.seconds.from_now)) }

    expect(page).to have_css("[role=timer]", text: "1:12")
    expect(page).to have_css("circle[style='stroke-dashoffset: 0.4']")
    expect(page).to have_text("of 2:00")
  end

  it "shows zero for a rest that is over" do
    render_inline(described_class.new(label: "Rest", seconds: 60, ends_at: 1.minute.ago))

    expect(page).to have_css("[role=timer]", text: "0:00")
  end
end
