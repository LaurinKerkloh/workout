# One radio option of the swap sheet. Options with the same `name` form the group; wrap them in a
# <fieldset class="wk-options"> with a <legend>.
class SwapOptionComponent < ApplicationComponent
  def initialize(title:, value:, caption: nil, checked: false, name: "exercise_id", **html)
    @title = title
    @value = value
    @caption = caption
    @checked = checked
    @name = name
    @html = html
  end

  private

  def input_attributes
    merge_attributes({type: "radio", name: @name, value: @value, checked: @checked, class: "wk-radio"}, @html)
  end
end
