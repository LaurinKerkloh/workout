class SettingsController < ApplicationController
  def show
    @api_tokens = current_user.api_tokens.order(:name)
  end

  def update
    cookies.permanent[:theme] = {value: Theme.find(params[:theme]).name, httponly: true, same_site: :lax}
    redirect_to settings_path, status: :see_other
  end
end
