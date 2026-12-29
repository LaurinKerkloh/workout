require "rails_helper"

RSpec.describe PerformanceCardComponent, type: :component do
  it "covers the card with one link and labels the handle", :aggregate_failures do
    render_inline(described_class.new(name: "Bench press", href: "/items/1/edit")) { |card| card.with_handle && nil }

    expect(page).to have_css("h3 a.wk-cover-link[href='/items/1/edit']", text: "Bench press")
    expect(page).to have_button("Move Bench press")
  end
end
