# The one bearer token for /mcp and /api. Without a usable token both stay closed.
module ApiToken
  MIN_LENGTH = 32

  def self.configured? = value.present?

  def self.valid?(token)
    configured? && ActiveSupport::SecurityUtils.secure_compare(token.to_s, value)
  end

  def self.value
    token = (ENV["MCP_TOKEN"].presence || Rails.application.credentials.mcp_token).to_s
    token if token.length >= MIN_LENGTH
  end
  private_class_method :value
end
