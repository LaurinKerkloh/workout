require "rails_helper"

RSpec.describe ApplicationComponent, type: :component do
  it "adds the caller's classes, controllers and actions to its own and lets other attributes win" do
    render_inline(StepperComponent.new(name: "reps", label: "Reps", id: "r", class: "mine",
      data: {controller: "autosave", action: "stepper:change->autosave#save", stepper_max_value: 5}))

    expect(page.find(".mine").native.to_h).to include("data-controller" => "stepper autosave",
      "data-action" => "stepper:change->autosave#save", "data-stepper-max-value" => "5")
  end
end
