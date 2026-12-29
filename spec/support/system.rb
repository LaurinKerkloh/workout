Capybara.enable_aria_label = true

RSpec.configure do |config|
  config.before(:each, type: :system) do
    # Phone-sized: the app is designed for 390px wide screens
    driven_by :selenium, using: :headless_chrome, screen_size: [390, 844]
  end
end
