ReActionView.configure do |config|
  config.intercept_erb = true
  config.debug_mode = Rails.env.development?
  # Compiled into the layout, so it can't depend on whether bindev's herb process is already up
  config.dev_server_port = ENV["HERB_DEV_PORT"]
end

# Debug mode wraps every output tag in a <span>, which breaks the design system's child and sibling selectors.
# Without the spans the dev tools still outline templates, partials and components.
if Rails.env.development?
  Herb::Engine::DebugVisitor.prepend(Module.new do
    private

    def create_debug_span_for_erb(erb_node) = erb_node
  end)
end
