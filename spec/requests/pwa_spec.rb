RSpec.describe "PWA" do
  it "serves an installable manifest whose icons exist", :aggregate_failures do
    get pwa_manifest_path(format: :json)

    manifest = response.parsed_body
    expect(manifest).to include("name" => "Workout", "display" => "standalone", "orientation" => "portrait", "background_color" => "#11111b")
    expect(manifest["icons"].pluck("sizes", "purpose")).to include(["192x192", nil], ["512x512", nil], ["512x512", "maskable"])
    expect(manifest["icons"].pluck("src")).to all(satisfy { Rails.public_path.join(it.delete_prefix("/")).exist? })
  end

  it "serves the service worker to signed-out visitors as JavaScript", :aggregate_failures do
    get pwa_service_worker_path(format: :js)

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("text/javascript")
    expect(response.body).to match(/const CACHE = "workout-\h{12}"/)
  end

  it "links the manifest and the icons" do
    get new_session_path

    expect(response.body).to have_css("link[rel='manifest'][href='/manifest.json']", visible: :all)
      .and have_css("link[rel='apple-touch-icon']", visible: :all)
  end
end
