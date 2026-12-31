class Api::BaseController < ActionController::API
  include TokenAuthentication
  include Authorization

  wrap_parameters false

  rescue_from WorkoutBuilder::Invalid, ActiveRecord::RecordInvalid, with: -> { render_error it.message, :unprocessable_content }
  rescue_from WorkoutSearch::Invalid, with: -> { render_error it.message, :bad_request }
  rescue_from ActionDispatch::Http::Parameters::ParseError, with: -> { render_error "The body is not valid JSON", :bad_request }
  rescue_from Workout::NotAllowed, with: -> { render_error it.message, :conflict }
  rescue_from ActiveRecord::RecordNotFound, Pundit::NotAuthorizedError, with: -> { render_error "Not found", :not_found }

  private

  def render_error(message, status)
    render json: {error: message}, status:
  end
end
