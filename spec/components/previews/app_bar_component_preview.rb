class AppBarComponentPreview < ViewComponent::Preview
  def default
    render_with_template
  end

  def without_actions
    render_with_template
  end
end
