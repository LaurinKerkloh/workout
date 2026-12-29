# A line icon by name. Decorative by default: the words next to it, or the control's aria-label, carry the meaning.
class IconComponent < ApplicationComponent
  # Lucide style on a 24px grid; most are the design system's own drawings
  PATHS = {
    alert: '<circle cx="12" cy="12" r="10"/><path d="M12 8v4M12 16h.01"/>',
    arrow: '<path d="M5 12h14M13 6l6 6-6 6"/>',
    back: '<path d="m15 18-6-6 6-6"/>',
    check: '<path d="M20 6 9 17l-5-5"/>',
    chevron_down: '<path d="m6 9 6 6 6-6"/>',
    chevron_up: '<path d="m18 15-6-6-6 6"/>',
    copy: '<rect width="14" height="14" x="8" y="8" rx="2"/><path d="M4 16c-1.1 0-2-.9-2-2V4c0-1.1.9-2 2-2h10c1.1 0 2 .9 2 2"/>',
    edit: '<path d="M4 20h4L19 9l-4-4L4 16z"/><path d="m13 7 4 4"/>',
    handle: '<path d="M9 6h.01M15 6h.01M9 12h.01M15 12h.01M9 18h.01M15 18h.01" stroke-width="3"/>',
    history: '<path d="M3 12a9 9 0 1 0 3-6.7L3 8"/><path d="M3 3v5h5M12 7v5l3 2"/>',
    minus: '<path d="M5 12h14"/>',
    more: '<path d="M12 6h.01M12 12h.01M12 18h.01" stroke-width="3"/>',
    play: '<path d="M7 4l12 8-12 8z"/>',
    plus: '<path d="M12 5v14M5 12h14"/>',
    settings: '<path d="M4 7h10M18 7h2M4 17h2M10 17h10"/><circle cx="16" cy="7" r="2"/><circle cx="8" cy="17" r="2"/>',
    skip: '<path d="M5 5l10 7-10 7z"/><path d="M19 5v14"/>',
    swap: '<path d="M7 4 3 8l4 4M3 8h14M17 20l4-4-4-4M21 16H7"/>',
    timer: '<circle cx="12" cy="13" r="8"/><path d="M12 9v4l2 2M9 2h6"/>',
    trash: '<path d="M3 6h18M19 6v14c0 1-1 2-2 2H7c-1 0-2-1-2-2V6M8 6V4c0-1 1-2 2-2h4c1 0 2 1 2 2v2"/>'
  }.transform_values(&:html_safe).freeze

  def initialize(name, **html)
    @paths = PATHS.fetch(name.to_sym)
    @html = html
  end

  private

  def attributes
    merge_attributes({class: "wk-icon", viewBox: "0 0 24 24", aria: {hidden: true}}, @html)
  end
end
