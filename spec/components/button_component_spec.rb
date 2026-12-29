require "rails_helper"

RSpec.describe ButtonComponent, type: :component do
  it "is a plain button that doesn't submit by accident" do
    render_inline(described_class.new("Log set", icon: :check, variant: :primary))

    expect(page).to have_css("button[type=button].wk-btn--primary", text: "Log set")
  end

  it "is a link with href" do
    render_inline(described_class.new("Edit", href: "/edit"))

    expect(page).to have_link("Edit", href: "/edit")
  end

  it "is a one-button form with method", :aggregate_failures do
    render_inline(described_class.new("Undo", href: "/log", method: :delete, params: {side: "left"}))

    expect(page).to have_css("form[action='/log'] input[name=_method][value=delete]", visible: :all)
    expect(page).to have_css("form input[name=side][value=left]", visible: :all)
    expect(page).to have_button("Undo", type: "submit")
  end

  it "names icon-only buttons and refuses unnamed ones", :aggregate_failures do
    render_inline(described_class.new("More", icon: :more, icon_only: true))

    expect(page).to have_css("button[aria-label=More]", text: /\A\s*\z/)
    expect { described_class.new(icon: :more, icon_only: true) }.to raise_error(ArgumentError)
  end
end
