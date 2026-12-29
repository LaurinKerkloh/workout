require "rails_helper"

RSpec.describe SetPairComponent, type: :component do
  def pair(left, right, **)
    render_inline(described_class.new(number: 2, left: {reps: 10, state: left}, right: {reps: 10, state: right}, **))
  end

  it "highlights the first side that is still planned", :aggregate_failures do
    pair(:done, :planned, state: :active)

    expect(page).to have_css(".wk-set--active[aria-current=step] .wk-tick--active", count: 1, text: "R")
    expect(page).to have_css(".wk-hidden", text: "Left, done")
    expect(page).to have_css(".wk-hidden", text: "Right, now")
  end

  it "is done or skipped as a whole once no side is planned", :aggregate_failures do
    pair(:done, :skipped)
    expect(page).to have_css(".wk-set--done")

    pair(:skipped, :skipped)
    expect(page).to have_css(".wk-set--skipped")
  end

  it "stays open while a side is planned" do
    pair(:done, :planned)

    expect(page).to have_no_css(".wk-set--done")
  end

  it "links each side to its own set" do
    render_inline(described_class.new(number: 1, left: {reps: 10, href: "/l"}, right: {reps: 10, href: "/r"}))

    expect(page).to have_css("a[href='/l']").and have_css("a[href='/r']")
  end
end
