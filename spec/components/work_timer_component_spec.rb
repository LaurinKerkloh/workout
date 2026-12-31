require "rails_helper"

RSpec.describe WorkTimerComponent, type: :component do
  it "starts with the time to get ready and sends the planned time by default", :aggregate_failures do
    render_inline(described_class.new(seconds: 45, url: "/log", cancel_url: "/run"))

    expect(page).to have_css("[role=timer]", text: "0:05")
    expect(page).to have_css("form[action='/log'] input[name=seconds][value='45']", visible: :all)
    expect(page).to have_link("Cancel", href: "/run").and have_button("Stop and log", disabled: true)
  end
end
