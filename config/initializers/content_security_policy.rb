# https://guides.rubyonrails.org/security.html#content-security-policy-header
Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.base_uri :self
    policy.form_action :self
    policy.frame_ancestors :none
    policy.img_src :self, :data
    policy.object_src :none
    policy.script_src :self
    policy.style_src :self
    # Components set CSS custom properties in style attributes
    policy.style_src_attr :unsafe_inline

    if Rails.env.development?
      # ReActionView's dev tools and web-console add <style> elements, compile WebAssembly bindings with
      # `new Function` and connect to Herb's dev server. Lookbook turns the policy off for itself.
      policy.script_src :self, :unsafe_eval
      policy.style_src :self, :unsafe_inline
      policy.connect_src :self, "ws://localhost:*"
    end
  end

  # For the inline import map, and for the <style> of Turbo's progress bar, which reads it from csp_meta_tag
  config.content_security_policy_nonce_generator = ->(_request) { SecureRandom.base64(16) }
  # A nonce would switch off the unsafe-inline that development needs for styles
  config.content_security_policy_nonce_directives = Rails.env.development? ? %w[script-src] : %w[script-src style-src]
end
