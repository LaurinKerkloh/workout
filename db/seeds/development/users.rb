laurin = users.create :laurin, email_address: "laurin@example.com", password: "password"
users.create :robin, email_address: "robin@example.com", password: "password"

# Known, so that a local MCP client keeps working after seeding again. These seeds only exist in development.
api_tokens.create :local, user: laurin, name: "Local development",
  token_digest: ApiToken.digest("development-only-token-for-mcp-and-api")
