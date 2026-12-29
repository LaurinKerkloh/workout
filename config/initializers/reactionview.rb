ReActionView.configure do |config|
  config.intercept_erb = true
  # Wraps every output tag in a <span>, which breaks the design system's child and sibling selectors
  config.debug_mode = ENV["HERB_DEBUG"].present?
end
