# A <button>, a link with `href`, or with `method` a one-button form for actions like log, undo and approve.
class ButtonComponent < ApplicationComponent
  VARIANTS = %i[primary secondary ghost danger rest].freeze
  SIZES = %i[sm md xl].freeze

  def initialize(text = nil, variant: :secondary, size: :md, icon: nil, icon_only: false, block: false,
    href: nil, method: nil, params: {}, type: "button", **html)
    raise ArgumentError, "unknown variant #{variant.inspect}" unless VARIANTS.include?(variant)
    raise ArgumentError, "unknown size #{size.inspect}" unless SIZES.include?(size)
    raise ArgumentError, "an icon-only button needs a text for its aria-label" if icon_only && text.blank?

    @text = text
    @variant = variant
    @size = size
    @icon = icon
    @icon_only = icon_only
    @block = block
    @href = href
    @method = method
    @params = params
    @type = type
    @html = html
  end

  private

  def attributes
    own = {class: class_names("wk-btn", "wk-btn--#{@variant}", "wk-btn--#{@size}" => @size != :md,
      "wk-btn--icon" => @icon_only, "wk-btn--block" => @block)}
    own[:aria] = {label: @text} if @icon_only
    merge_attributes(own, @html)
  end

  def form_attributes
    {class: class_names("wk-btn-form", "wk-btn-form--#{@variant}", "wk-btn-form--icon" => @icon_only,
      "wk-btn-form--block" => @block)}
  end

  def label
    safe_join([(render(IconComponent.new(@icon)) if @icon), (@text unless @icon_only), content])
  end
end
