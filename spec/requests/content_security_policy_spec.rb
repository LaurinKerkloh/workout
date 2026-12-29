RSpec.describe "Content security policy" do
  let(:policy) { response.headers["Content-Security-Policy"] }

  it "allows only the app itself and the import map's nonce", :aggregate_failures do
    get new_session_path

    nonce = response.body[/<script type="importmap"[^>]* nonce="([^"]+)"/, 1] || "missing"
    expect(policy).to include("default-src 'self'", "script-src 'self' 'nonce-#{nonce}'", "frame-ancestors 'none'")
    expect(policy).not_to match(/unsafe-eval|(?<!style-src-attr )'unsafe-inline'/)
  end

  it "does not block the inline styles of the static page for old browsers", :aggregate_failures do
    get new_session_path, headers: {"User-Agent" => "Mozilla/5.0 (Windows NT 10.0) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/80.0.0.0 Safari/537.36"}

    expect(response).to have_http_status(:not_acceptable)
    expect(response.headers).not_to include("Content-Security-Policy")
  end
end
