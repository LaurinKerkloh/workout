class StatusBadgeComponent < ApplicationComponent
  STATUSES = {
    draft: ["wk-badge--draft", "Draft"],
    planned: ["wk-badge--planned", "Planned"],
    in_progress: ["wk-badge--live", "In progress"],
    completed: ["wk-badge--completed", "Completed"]
  }.freeze

  def initialize(status, **html)
    @modifier, @text = STATUSES.fetch(status.to_sym)
    @html = html
  end

  private

  def attributes
    merge_attributes({class: "wk-badge #{@modifier}"}, @html)
  end
end
