Capybara.enable_aria_label = true

RSpec.configure do |config|
  config.before(:each, type: :system) do |example|
    # Phone-sized: the app is designed for 390px wide screens
    driven_by :selenium, using: :headless_chrome, screen_size: [390, 844]

    # The first page through a new service worker can lose a click that comes within milliseconds
    page.driver.browser.execute_cdp("Network.enable")
    page.driver.browser.execute_cdp("Network.setBypassServiceWorker", bypass: !example.metadata[:service_worker])
  end
end
