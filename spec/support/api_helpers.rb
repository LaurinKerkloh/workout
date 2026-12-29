module ApiHelpers
  TOKEN = "test-token-that-is-long-enough-0123456789"

  def with_token(token = TOKEN)
    previous = ENV["MCP_TOKEN"]
    ENV["MCP_TOKEN"] = token
    yield
  ensure
    ENV["MCP_TOKEN"] = previous
  end

  def token_headers(token = TOKEN)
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
  config.around(:each, :api_token) { |example| with_token { example.run } }
end
