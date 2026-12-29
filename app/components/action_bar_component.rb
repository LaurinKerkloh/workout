# The sticky bar at the bottom of a screen. The primary button takes twice the space of the others.
class ActionBarComponent < ApplicationComponent
  def initialize(**html)
    @html = html
  end

  private

  def attributes
    merge_attributes({class: "wk-actionbar"}, @html)
  end
end
