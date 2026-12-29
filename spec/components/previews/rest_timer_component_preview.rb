class RestTimerComponentPreview < ViewComponent::Preview
  # @param left number
  def default(left: 72, key: nil)
    render RestTimerComponent.new(label: "Rest between sets", seconds: 120, ends_at: left.to_i.seconds.from_now, key:)
  end
end
