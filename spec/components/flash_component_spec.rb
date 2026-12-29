require "rails_helper"

RSpec.describe FlashComponent, type: :component do
  it "interrupts only for alerts and escapes the message", :aggregate_failures do
    render_inline(described_class.new("<b>Saved</b>"))
    expect(page).to have_css("[role=status]", text: "<b>Saved</b>")

    render_inline(described_class.new("Not allowed", type: :alert))
    expect(page).to have_css("[role=alert]", text: "Not allowed")
  end

  it "renders nothing without a message" do
    render_inline(described_class.new(nil))

    expect(page).to have_no_css("div")
  end
end
