# Policies answer whether the user may do something at all. Whether the record is in a state that allows it is up to
# the models, see Workout::NotAllowed. Nothing is allowed unless a policy says so.
class ApplicationPolicy
  attr_reader :user, :record

  def initialize(user, record)
    raise Pundit::NotAuthorizedError, "Nobody is signed in" unless user

    @user = user
    @record = record
  end

  def index? = false

  def show? = false

  def create? = false

  def new? = create?

  def update? = false

  def edit? = update?

  def destroy? = false

  class Scope
    attr_reader :user, :scope

    def initialize(user, scope)
      raise Pundit::NotAuthorizedError, "Nobody is signed in" unless user

      @user = user
      @scope = scope
    end

    def resolve
      raise NotImplementedError, "#{self.class} has to say which records the user may see"
    end
  end
end
