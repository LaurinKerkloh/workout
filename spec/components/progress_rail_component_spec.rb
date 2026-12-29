require "rails_helper"

RSpec.describe ProgressRailComponent, type: :component do
  it "sizes a segment per item and has a text alternative", :aggregate_failures do
    render_inline(described_class.new(label: "4 of 7 sets done", segments: [{sets: 4, state: :done}, {sets: 3, state: :active}]))

    expect(page).to have_css("[role=img][aria-label='4 of 7 sets done']")
    expect(page).to have_css("i.is-done[style='--n:4'] + i.is-active[style='--n:3']")
  end
end
