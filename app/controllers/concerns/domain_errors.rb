# Forms can only trigger these with stale pages or tampered values, so a flash is enough
module DomainErrors
  extend ActiveSupport::Concern

  included do
    rescue_from Workout::NotAllowed, with: :redirect_with_error
    rescue_from ActiveRecord::RecordInvalid, with: :redirect_with_error
  end

  private

  def redirect_with_error(error)
    message = error.try(:record) ? error.record.errors.full_messages.to_sentence : error.message
    redirect_back_or_to root_path, alert: message, status: :see_other
  end
end
