class ApplicationController < ActionController::Base
  include Authentication
  include Authorization
  include DomainErrors
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern, block: :render_unsupported_browser

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  helper_method :current_theme, :timer_sound?

  private

  def current_theme
    @current_theme ||= Theme.find(cookies[:theme])
  end

  def timer_sound? = cookies[:timer_sound] != "off"

  def render_unsupported_browser
    # The static page has an inline stylesheet, which the policy would block
    request.content_security_policy = nil
    render file: Rails.public_path.join("406-unsupported-browser.html"), layout: false, status: :not_acceptable
  end
end
