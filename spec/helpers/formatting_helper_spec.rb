require "rails_helper"

RSpec.describe FormattingHelper, type: :helper do
  include ActiveSupport::Testing::TimeHelpers

  it "formats seconds as a clock" do
    expect([0, 45, 90, 3130, 3725].map { helper.clock(it) }).to eq(%w[0:00 0:45 1:30 52:10 1:02:05])
  end

  it "drops insignificant zeros from weights" do
    expect([BigDecimal("57.50"), BigDecimal(60), 1.25, -27].map { helper.weight(it) }).to eq(%w[57.5 60 1.25 −27])
  end

  it "names days relative to today" do
    travel_to Time.zone.local(2026, 12, 13, 12) do
      days = [Date.new(2026, 12, 13), Date.new(2026, 12, 14), Date.new(2026, 12, 16), Date.new(2027, 1, 2), Date.new(2025, 12, 10)]

      expect(days.map { helper.day(it) }).to eq(["Today", "Tomorrow", "Wed 16 Dec", "Sat 2 Jan", "Wed 10 Dec 2025"])
    end
  end

  it "formats targets with and without units", :aggregate_failures do
    expect(helper.target(reps: 8, weight: 57.5)).to eq("8 × 57.5 kg")
    expect(helper.target(reps: 8, weight: 57.5, units: false)).to eq("8 × 57.5")
    expect(helper.target(reps: 1)).to eq("1 rep")
    expect(helper.target(seconds: 45)).to eq("0:45")
  end

  it "returns nothing for missing values" do
    expect([helper.clock(nil), helper.weight(nil), helper.day(nil), helper.target]).to all(be_nil)
  end
end
