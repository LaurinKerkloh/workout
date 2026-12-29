require "rails_helper"

RSpec.describe FieldComponent, type: :component do
  it "connects label, control, hint and error", :aggregate_failures do
    render_inline(described_class.new(label: "Name", name: "exercise[name]", hint: "Short", error: ["is too long"]))

    field = page.find_field("Name")
    expect(field["aria-invalid"]).to eq("true")
    expect(field["aria-describedby"].split.map { page.find("##{it}").text.strip }).to eq(["Short", "is too long"])
  end

  it "submits 0 for an unchecked checkbox", :aggregate_failures do
    render_inline(described_class.new(label: "Weighted", name: "exercise[weighted]", type: :checkbox, value: false))

    expect(page).to have_unchecked_field("Weighted")
    expect(page).to have_css("input[type=hidden][name='exercise[weighted]'][value='0']", visible: :all)
  end

  it "selects the value" do
    render_inline(described_class.new(label: "Group", name: "group", type: :select, options: [["Press", 1], ["Squat", 2]], value: 2))

    expect(page).to have_select("Group", selected: "Squat")
  end
end
