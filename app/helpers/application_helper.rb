module ApplicationHelper
  # The design system comes first, so that the app's own stylesheets can override it
  def ordered_stylesheet_paths
    app_stylesheets_paths.partition { it.to_s.start_with?("design_system/") }.flatten
  end

  def assets_version
    stylesheets = ordered_stylesheet_paths.map { stylesheet_path(it) }
    Digest::SHA256.hexdigest([Rails.application.importmap.digest(resolver: self), *stylesheets].join("\n")).first(12)
  end

  def page_title
    [content_for(:title), "Workout"].compact_blank.uniq.join(" · ")
  end
end
