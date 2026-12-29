require "rails_helper"

RSpec.describe RestChipComponent, type: :component do
  it "shows the time and what it is for" do
    render_inline(described_class.new(seconds: 90, text: "between sets", href: "/rest"))

    expect(page).to have_link("1:30 between sets", href: "/rest")
  end

  it "says no rest for zero", :aggregate_failures do
    render_inline(described_class.new(seconds: 0, text: "between sets"))

    expect(page).to have_css(".wk-restchip--zero", text: "No rest")
    expect(page).to have_no_text("between sets")
  end
end
