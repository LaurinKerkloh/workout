# Records are looked up in their policy_scope, so that someone else's are as unknown as ones that don't exist. An
# action that forgets the scope or the policy raises, which the specs turn into a failure.
module Authorization
  extend ActiveSupport::Concern
  include Pundit::Authorization

  included do
    after_action :verify_authorized, :verify_policy_scoped
  end
end
