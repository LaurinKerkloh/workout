require "rails_helper"

RSpec.describe RoundGridComponent, type: :component do
  it "is a table with the state of each cell in words and a dash for missing sets", :aggregate_failures do
    render_inline(described_class.new(columns: ["A1 Pull", "A2 Dip"], rounds: [
      [{value: 6, state: :done}, {value: 8, state: :active}], [{value: 6}, nil]
    ]))

    expect(page).to have_css("[role=table] [role=columnheader]", text: "A2 Dip")
    expect(page.all("[role=cell]").map(&:text)).to eq(["6 done", "8 now", "6 planned", "–"])
  end
end
