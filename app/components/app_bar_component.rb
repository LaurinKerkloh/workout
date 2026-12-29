# The title is the page's <h1>, unless `heading: false` because the page has its own.
class AppBarComponent < ApplicationComponent
  renders_one :action

  def initialize(title:, subtitle: nil, back_href: nil, back_label: "Back", heading: true, **html)
    @title = title
    @subtitle = subtitle
    @back_href = back_href
    @back_label = back_label
    @heading = heading
    @html = html
  end

  private

  def attributes
    merge_attributes({class: "wk-appbar"}, @html)
  end
end
