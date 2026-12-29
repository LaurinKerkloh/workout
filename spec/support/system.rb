Capybara.enable_aria_label = true

RSpec.configure do |config|
  config.before(:each, type: :system) do |example|
    # Phone-sized: the app is designed for 390px wide screens
    driven_by :selenium, using: :headless_chrome, screen_size: [390, 844] do |options|
      # After signing in with a known password, Chrome warns in a dialog that swallows the clicks
      options.add_preference("profile.password_manager_leak_detection", false)
      options.add_preference("credentials_enable_service", false)
    end

    # The first page through a new service worker can lose a click that comes within milliseconds
    page.driver.browser.execute_cdp("Network.enable")
    page.driver.browser.execute_cdp("Network.setBypassServiceWorker", bypass: !example.metadata[:service_worker])
  end
end
