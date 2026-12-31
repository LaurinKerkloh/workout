RSpec.describe "App shell" do
  def sign_in_to_settings
    visit settings_path
    fill_in "Email address", with: users.laurin.email_address
    fill_in "Password", with: "password"
    click_button "Sign in"
    expect(page).to have_css("h1", text: "Settings")
  end

  it "signs in, switches the theme and signs out", :aggregate_failures do
    sign_in_to_settings

    click_button "Latte"
    expect(page).to have_css("html[data-theme='latte']")

    click_button "Sign out"
    expect(page).to have_button("Sign in")
    expect(page).to have_css("html[data-theme='latte']")
  end

  it "shows the offline page without a connection and caches no signed-in pages", :aggregate_failures, :service_worker do
    sign_in_to_settings
    page.evaluate_async_script("navigator.serviceWorker.ready.then(arguments[0])")
    visit settings_path
    expect(page).to have_css("h1", text: "Settings")

    cached = page.evaluate_async_script(<<~JS)
      const done = arguments[0]
      caches.keys()
        .then((names) => Promise.all(names.map((name) => caches.open(name).then((cache) => cache.keys()))))
        .then((requests) => done(requests.flat().map((request) => new URL(request.url).pathname)))
    JS
    expect(cached).to include("/offline.html", %r{\A/assets/layout-\h+\.css\z})
    expect(cached - ["/offline.html"]).to all(start_with("/assets/"))

    # Chrome's offline mode doesn't reach the worker's own requests, so the server hangs up instead
    allow_any_instance_of(SettingsController).to receive(:process_action) { it.request.env["rack.hijack"].call.close } # rubocop:disable RSpec/AnyInstance
    visit settings_path
    expect(page).to have_css("h1", text: "You are offline")
  end
end
