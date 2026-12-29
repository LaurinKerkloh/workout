# Forms can only trigger these with stale pages or tampered values, so a flash is enough
module DomainErrors
  extend ActiveSupport::Concern

  included do
    rescue_from Workout::NotAllowed, with: :redirect_with_error
    rescue_from ActiveRecord::RecordInvalid, with: :redirect_with_error
    rescue_from ActiveRecord::RecordNotUnique, with: :redirect_with_conflict
    # A sheet can't show a flash: keep it for the page that replaces the sheet, see lib/missing_frame.js
    before_action -> { flash.keep }, if: :turbo_frame_request?
  end

  private

  def redirect_with_error(error)
    message = error.try(:record) ? error.record.errors.full_messages.to_sentence : error.message
    redirect_back_or_to root_path, alert: message, status: :see_other
  end

  # Two requests at the same moment, for example the same set added in two tabs
  def redirect_with_conflict
    redirect_back_or_to root_path, alert: "This changed in the meantime. Try again.", status: :see_other
  end
end
