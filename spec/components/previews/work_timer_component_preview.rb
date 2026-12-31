class WorkTimerComponentPreview < ViewComponent::Preview
  # @param seconds number
  def default(seconds: 45)
    render WorkTimerComponent.new(seconds: seconds.to_i, url: "#", cancel_url: "#")
  end
end
