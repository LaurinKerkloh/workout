class SettingsController < ApplicationController
  # The theme is only a cookie of this browser
  skip_after_action :verify_authorized
  skip_after_action :verify_policy_scoped, only: :update

  def show
    @api_tokens = policy_scope(ApiToken).order(:name)
  end

  def update
    cookies.permanent[:theme] = {value: Theme.find(params[:theme]).name, httponly: true, same_site: :lax}
    redirect_to settings_path, status: :see_other
  end
end
