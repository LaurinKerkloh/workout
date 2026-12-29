ReActionView.configure do |config|
  config.intercept_erb = true
  config.debug_mode = Rails.env.development?
  # Compiled into the layout, so it can't depend on whether bindev's herb process is already up
  config.dev_server_port = ENV["HERB_DEV_PORT"]
end
