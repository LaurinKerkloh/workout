# type is the flash key: alert interrupts screen readers, everything else is a quiet status.
class FlashComponent < ApplicationComponent
  def initialize(message, type: :notice, **html)
    @message = message
    @alert = type.to_sym == :alert
    @html = html
  end

  def render?
    @message.present?
  end

  private

  def attributes
    merge_attributes({class: class_names("wk-flash", "wk-flash--alert" => @alert), role: @alert ? "alert" : "status"}, @html)
  end
end
