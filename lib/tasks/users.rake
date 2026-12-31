namespace :users do
  desc "Create a user, asks for the email address and password"
  task create: :environment do
    UserPrompt.new.create
  rescue UserPrompt::Refused => error
    abort error.message
  end

  desc "Set a new password for a user, asks for both"
  task password: :environment do
    UserPrompt.new.change_password
  rescue UserPrompt::Refused => error
    abort error.message
  end
end
