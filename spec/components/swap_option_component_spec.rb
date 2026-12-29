require "rails_helper"

RSpec.describe SwapOptionComponent, type: :component do
  it "is a labelled radio input", :aggregate_failures do
    render_inline(described_class.new(title: "Dip", value: 3, caption: "Never done", checked: true))

    expect(page).to have_field("exercise_id", type: "radio", with: "3", checked: true)
    expect(page).to have_css("label.wk-option input[type=radio]")
  end
end
