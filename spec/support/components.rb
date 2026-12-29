require "view_component/test_helpers"

RSpec.configure do |config|
  config.define_derived_metadata(file_path: %r{/spec/components/}) { it[:type] = :component }
  config.include ViewComponent::TestHelpers, type: :component
  config.include Capybara::RSpecMatchers, type: :component
  config.include Capybara::RSpecMatchers, type: :request
end
