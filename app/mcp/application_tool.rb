# Tools implement `run(arguments, user)` and return a hash. They act as the token's user and find records only through
# the policies. What the client did wrong becomes a tool error it can act on; other exceptions go to the gem, which logs
# them and answers without details.
class ApplicationTool < MCP::Tool
  Error = Class.new(StandardError)

  READ_ONLY = {read_only_hint: true, destructive_hint: false, idempotent_hint: true, open_world_hint: false}.freeze

  class << self
    def call(arguments, server_context:)
      result = run(arguments, server_context[:user])
      MCP::Tool::Response.new([MCP::Content::Text.new(result.to_json)], structured_content: result)
    rescue Error, MCP::Tool::InputSchema::ValidationError, WorkoutBuilder::Invalid, WorkoutSearch::Invalid,
      Workout::NotAllowed, ActiveRecord::RecordInvalid => error
      MCP::Tool::Response.new([MCP::Content::Text.new(error.message)], error: true)
    end

    private

    def find_workout(id, user, query)
      workout = Pundit.policy_scope!(user, Workout).with_tree.find_by(id:) if id.is_a?(Integer)
      workout ? Pundit.authorize(user, workout, query) : fail_with("id: there is no workout #{id.inspect.truncate(40)}")
    end

    def fail_with(message) = raise(Error, message)
  end
end
