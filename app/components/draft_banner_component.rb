# The block says what the draft is based on or what to do with it.
class DraftBannerComponent < ApplicationComponent
  renders_one :actions

  def initialize(title: "Draft from Claude", **html)
    @title = title
    @html = html
  end

  private

  def attributes
    merge_attributes({class: "wk-banner"}, @html)
  end
end
