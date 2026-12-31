module ApiHelpers
  def token_of(user)
    (@tokens ||= {})[user.id] ||= user.api_tokens.create!(name: "Spec").token
  end

  def token_headers(token = token_of(users.laurin))
    {"Authorization" => "Bearer #{token}", "Accept" => "application/json, text/event-stream"}
  end

  def rpc(method, params = {}, headers: token_headers)
    post "/mcp", params: {jsonrpc: "2.0", id: 1, method:, params:}, headers:, as: :json
    response.parsed_body
  end

  def call_tool(name, **arguments) = rpc("tools/call", {name:, arguments:})["result"]

  def tool_error(...)
    result = call_tool(...)
    result.dig("content", 0, "text") if result["isError"]
  end
end

RSpec.configure do |config|
  config.include ApiHelpers, type: :request
end
