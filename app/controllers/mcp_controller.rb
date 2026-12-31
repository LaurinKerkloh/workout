# Hands requests to the MCP gem's Rack transport. In a controller for the same authentication as the API.
class McpController < ActionController::API
  include TokenAuthentication

  wrap_parameters false

  def handle
    self.status, headers, self.response_body = WorkoutServer.transport(host: request.host, user: current_user).call(request.env)
    response.headers.merge!(headers)
  end
end
