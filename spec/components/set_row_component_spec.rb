require "rails_helper"

RSpec.describe SetRowComponent, type: :component do
  it "says done and skipped in words", :aggregate_failures do
    render_inline(described_class.new(number: 1, reps: 8, weight: 60, state: :done))
    expect(page).to have_css(".wk-set--done .wk-hidden", text: "1, done")

    render_inline(described_class.new(number: 4, reps: 8, state: :skipped))
    expect(page).to have_css(".wk-set--skipped .wk-hidden", text: "skipped")
  end

  it "marks the active and the current set as the current step" do
    %i[active current].each do |state|
      render_inline(described_class.new(number: 2, reps: 8, state:))

      expect(page).to have_css(".wk-set--#{state}[aria-current=step]")
    end
  end

  it "is a link over the whole row with href", :aggregate_failures do
    render_inline(described_class.new(number: 1, seconds: 45, meta: "last 0:40", href: "/sets/1"))

    expect(page).to have_css("a.wk-set[href='/sets/1']", text: "0:45")
    expect(page).to have_css("a .wk-set__meta", text: "last 0:40")
  end

  it "rejects unknown states" do
    expect { described_class.new(number: 1, state: :now) }.to raise_error(ArgumentError)
  end
end
