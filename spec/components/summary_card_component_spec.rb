require "rails_helper"

RSpec.describe SummaryCardComponent, type: :component do
  it "is a card without a block and a disclosure with one", :aggregate_failures do
    render_inline(described_class.new(title: "Cat-cow", target: "2 × 8"))
    expect(page).to have_no_css("details")

    render_inline(described_class.new(title: "Warm-up", open: true)) { "Exercises" }
    expect(page).to have_css("details[open]", text: "Exercises")
  end

  it "stays a card when the block only fills a slot", :aggregate_failures do
    render_inline(described_class.new(title: "Plank")) { |card| card.with_trailing { "skipped" } && nil }

    expect(page).to have_no_css("details")
    expect(page).to have_text("skipped")
  end
end
