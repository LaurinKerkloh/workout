# Bearer token instead of the session cookie, so there is nothing for a browser to send along (no CSRF)
module TokenAuthentication
  extend ActiveSupport::Concern

  MAX_BODY_SIZE = 1.megabyte

  included do
    # Counts only failed attempts, so nobody can lock out the client that has the token
    rate_limit to: 10, within: 1.minute, scope: "api-token", with: :too_many_attempts, unless: :valid_token?
    before_action :require_token, :limit_body_size
  end

  private

  def valid_token? = ApiToken.valid?(bearer_token)

  def bearer_token = request.authorization.to_s[/\ABearer +(\S+)\z/i, 1]

  def require_token
    return if valid_token?

    logger.error "MCP_TOKEN is missing or shorter than #{ApiToken::MIN_LENGTH} characters" unless ApiToken.configured?
    response.headers["WWW-Authenticate"] = %(Bearer realm="Workout"#{', error="invalid_token"' if bearer_token})
    render json: {error: "A valid bearer token is required"}, status: :unauthorized
  end

  def too_many_attempts
    response.headers["Retry-After"] = "60"
    render json: {error: "Too many failed attempts, try again in a minute"}, status: :too_many_requests
  end

  def limit_body_size
    render json: {error: "The request is too large"}, status: :content_too_large if request.content_length.to_i > MAX_BODY_SIZE
  end
end
