# kind :last (what happened last time) or :next (what to change next time).
class NoteComponent < ApplicationComponent
  KINDS = {last: [:history, "Last time"], next: [:arrow, "Next time"]}.freeze

  def initialize(kind: :last, label: nil, **html)
    @kind = kind
    @icon, default_label = KINDS.fetch(kind)
    @label = label || default_label
    @html = html
  end

  private

  def attributes
    merge_attributes({class: class_names("wk-note", "wk-note--next" => @kind == :next)}, @html)
  end
end
