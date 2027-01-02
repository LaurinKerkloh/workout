require "rails_helper"

RSpec.describe StepperComponent, type: :component do
  it "submits a number through the visible input", :aggregate_failures do
    render_inline(described_class.new(name: "exercise_set[weight]", label: "Weight · kg", value: BigDecimal("62.50"), step: 2.5))

    expect(page).to have_field("Weight · kg", with: "62.5")
    expect(page).to have_css("input[name='exercise_set[weight]'][inputmode=decimal]")
    expect(page).to have_button("Decrease weight", type: "button").and have_button("Increase weight", type: "button")
  end

  it "submits a negative number with a plain hyphen and shows its sign as a toggle", :aggregate_failures do
    render_inline(described_class.new(name: "weight", label: "Weight · kg", value: BigDecimal(-27), min: -100, negative_label: "Assisted"))

    expect(page).to have_field("Weight · kg", with: "-27")
    expect(page).to have_css("button[aria-pressed=true]", text: "Assisted")
  end

  it "shows a time as a clock and submits seconds", :aggregate_failures do
    render_inline(described_class.new(name: "seconds", label: "Time", value: 45, format: :time))

    expect(page.find_field("Time").value).to eq("0:45")
    expect(page.find_field("Time")[:name]).to be_nil
    expect(page).to have_css("input[type=hidden][name=seconds][value='45']", visible: :all)
  end
end
