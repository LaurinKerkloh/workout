class PasswordsController < ApplicationController
  allow_unauthenticated_access
  skip_after_action :verify_authorized, :verify_policy_scoped
  before_action :set_user_by_token, only: %i[edit update]
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_password_path, alert: "Try again later." }

  def new
  end

  def create
    if (user = User.find_by(email_address: params[:email_address].to_s))
      PasswordsMailer.reset(user).deliver_later
    end

    redirect_to new_session_path, notice: "If that address has an account, a reset link is on its way."
  end

  def edit
  end

  def update
    # has_secure_password ignores a blank password, which would look like a successful reset
    if password_params[:password].present? && @user.update(password_params)
      @user.sessions.destroy_all
      redirect_to new_session_path, notice: "Password has been reset."
    else
      redirect_to edit_password_path(params[:token]), alert: @user.errors.full_messages.to_sentence.presence || "Enter a new password."
    end
  end

  private

  def password_params
    params.permit(:password, :password_confirmation)
  end

  def set_user_by_token
    @user = User.find_by_password_reset_token!(params[:token])
  rescue ActiveSupport::MessageVerifier::InvalidSignature
    redirect_to new_password_path, alert: "Password reset link is invalid or has expired."
  end
end
