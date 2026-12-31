class ApiTokensController < ApplicationController
  skip_after_action :verify_policy_scoped, only: %i[new create]

  def new
    @api_token = authorize(current_user.api_tokens.new)
  end

  # Shows the token right here instead of redirecting: it isn't stored, and must not end up in a flash cookie
  def create
    @api_token = authorize(current_user.api_tokens.new(params.expect(api_token: %i[name])))
    no_store
    render :new, status: :unprocessable_content unless @api_token.save
  end

  def destroy
    api_token = authorize(policy_scope(ApiToken).find(params[:id]))
    api_token.destroy!
    redirect_to settings_path, notice: "#{api_token.name} revoked", status: :see_other
  end
end
