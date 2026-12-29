class ApplicationComponent < ViewComponent::Base
  include FormattingHelper

  private

  # The caller's attributes win, except for classes and Stimulus controllers and actions, which add up
  def merge_attributes(own, passed)
    own.deep_merge(passed) do |key, ours, theirs|
      case key.to_sym
      when :class then class_names(ours, theirs)
      when :controller, :action then [ours, theirs].compact.join(" ")
      else theirs
      end
    end
  end
end
