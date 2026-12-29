class SectionHeaderComponent < ApplicationComponent
  def initialize(name:, count: nil, href: nil, **html)
    @name = name
    @count = count
    @href = href
    @html = html
  end

  private

  def attributes
    merge_attributes({class: "wk-section"}, @html)
  end
end
