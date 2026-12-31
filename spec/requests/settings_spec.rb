RSpec.describe "Settings" do
  before { sign_in_as users.laurin }

  it "starts with the mocha theme", :aggregate_failures do
    get settings_path

    expect(response.body).to have_css("html[data-theme='mocha']")
    expect(response.body).to have_css("button[aria-pressed='true']", text: "Mocha").and have_css("button[aria-pressed='false']", text: "Latte")
    expect(response.body).to have_link("Exercises", href: exercises_path).and have_button("Sign out")
  end

  it "remembers the chosen theme, also after signing out", :aggregate_failures do
    patch settings_path, params: {theme: "latte"}
    delete session_path
    follow_redirect!

    expect(response.body).to have_css("html[data-theme='latte']")
    expect(response.body).to have_css("meta[name='theme-color'][content='#dce0e8']", visible: :all)
  end

  it "turns the timer sound off and leaves the theme alone", :aggregate_failures do
    patch settings_path, params: {theme: "latte"}
    patch settings_path, params: {timer_sound: "off"}
    follow_redirect!

    expect(response.body).to have_css("button[aria-pressed='false']", text: "Sound").and have_css("html[data-theme='latte']")
  end

  {"on" => 1, "off" => 0}.each do |value, count|
    it "tells the timers that the sound is #{value}" do
      patch settings_path, params: {timer_sound: value}
      get workout_run_path(workouts.full_body_a.start!)

      expect(response.body).to have_css("meta[name='timer-sound']", visible: :all, count:)
    end
  end

  it "falls back to mocha for an unknown theme" do
    patch settings_path, params: {theme: %("><script>)}
    follow_redirect!

    expect(response.body).to have_css("html[data-theme='mocha']")
  end
end
