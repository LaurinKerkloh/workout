class SettingsController < ApplicationController
  def show
  end

  def update
    cookies.permanent[:theme] = {value: Theme.find(params[:theme]).name, httponly: true, same_site: :lax}
    redirect_to settings_path, status: :see_other
  end
end
