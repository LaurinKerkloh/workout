# Creates accounts from a terminal, for bin/rails users:create and users:password. It asks for the password without
# showing it: as an argument or environment variable it would be in the shell history or the process list.
class UserPrompt
  Refused = Class.new(StandardError)

  def initialize(console = IO.console)
    @console = console || raise(Refused, "There is no terminal to ask for the password. Over ssh, use ssh -t.")
  end

  def create
    user = User.new(email_address: ask("Email address: "))
    # First, so that nobody types a password for nothing
    user.validate
    refuse(user.errors.full_messages_for(:email_address)) if user.errors.include?(:email_address)

    user.password = new_password
    user.save ? @console.puts("#{user.email_address} can sign in now.") : refuse(user.errors.full_messages)
  end

  # Whoever knew the old password is signed out. API tokens stay valid, they are revoked in the settings.
  def change_password
    email_address = ask("Email address: ")
    user = User.find_by(email_address:) || raise(Refused, "There is no user #{email_address}.")
    refuse(user.errors.full_messages) unless user.update(password: new_password)

    user.sessions.destroy_all
    @console.puts "#{user.email_address} has a new password and is signed out everywhere. API tokens still work."
  end

  private

  def ask(question)
    @console.print question
    @console.gets.to_s.strip
  end

  def new_password
    password = @console.getpass("Password (at least #{User::MINIMUM_PASSWORD_LENGTH} characters): ").to_s
    # has_secure_password ignores an empty one
    raise Refused, "The password can't be blank." if password.empty?
    raise Refused, "The passwords are different." unless @console.getpass("The same again: ") == password

    password
  end

  def refuse(messages) = raise(Refused, messages.to_sentence)
end
