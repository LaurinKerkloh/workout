class SettingsController < ApplicationController
  # Theme and sound are only cookies of this browser
  skip_after_action :verify_authorized
  skip_after_action :verify_policy_scoped, only: :update

  def show
    @api_tokens = policy_scope(ApiToken).order(:name)
  end

  def update
    remember(:theme, Theme.find(params[:theme]).name) if params.key?(:theme)
    remember(:timer_sound, (params[:timer_sound] == "off") ? "off" : "on") if params.key?(:timer_sound)
    redirect_to settings_path, status: :see_other
  end

  private

  def remember(name, value)
    cookies.permanent[name] = {value:, httponly: true, same_site: :lax}
  end
end
