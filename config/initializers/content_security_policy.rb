# Report-only: browsers report violations to /csp_reports, which logs them, and block nothing.
Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.base_uri    :self
    policy.form_action :self
    policy.frame_ancestors :self
    policy.object_src  :none
    policy.script_src  :self
    # Trestle, Turbo and CodeMirror set inline styles, and the email preview is inline-styled HTML.
    policy.style_src   :self, :unsafe_inline
    # Posts can embed images from anywhere, header images redirect to Cloudflare R2, and admin avatars come from Gravatar.
    policy.img_src     :self, :data, :https
    policy.font_src    :self, :data
    # SimpleMDE's spell checker downloads its dictionaries.
    policy.connect_src :self, "https://cdn.jsdelivr.net"
    policy.report_uri  "/csp_reports"
  end

  config.content_security_policy_nonce_generator = ->(request) { SecureRandom.base64(16) }
  config.content_security_policy_nonce_directives = %w[script-src]
  config.content_security_policy_nonce_auto = true

  config.content_security_policy_report_only = true
end
