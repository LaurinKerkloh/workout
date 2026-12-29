class PerformanceCardComponentPreview < ViewComponent::Preview
  def default
    render_with_template
  end

  def read_only
    render_with_template
  end
end
