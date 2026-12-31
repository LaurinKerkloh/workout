class TimerRingComponentPreview < ViewComponent::Preview
  # @param color select { choices: [rest, work] }
  def default(color: :rest)
    render TimerRingComponent.new(controller: "preview", label: "Rest", left: 72, total: 120, color: color.to_sym)
  end
end
