module ApplicationHelper
  # The design system comes first, so that the app's own stylesheets can override it
  def ordered_stylesheet_paths
    app_stylesheets_paths.partition { it.to_s.start_with?("design_system/") }.flatten
  end

  def assets_version
    stylesheets = ordered_stylesheet_paths.map { stylesheet_path(it) }
    Digest::SHA256.hexdigest([Rails.application.importmap.digest(resolver: self), *stylesheets].join("\n")).first(12)
  end

  # A bottom sheet over the current page. Links open it with data-turbo-frame="sheet".
  # Opened directly by URL, the same view fills the layout's frame instead.
  def sheet(&)
    turbo_frame_request? ? turbo_frame_tag("sheet", &) : content_for(:sheet, &)
  end

  def page_title
    [content_for(:title), "Workout"].compact_blank.uniq.join(" · ")
  end
end
