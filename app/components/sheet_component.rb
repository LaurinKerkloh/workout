# A bottom sheet on a native <dialog>. Two uses:
# - a page or Turbo frame that is the sheet: `open: true`, with `close_url` to say where closing leads. In a frame
#   without close_url, closing empties the frame.
# - a sheet on the page: `with_trigger` holds a button with data: {action: "sheet#open"}.
class SheetComponent < ApplicationComponent
  renders_one :trigger
  renders_one :action
  renders_one :actions

  def initialize(title:, overline: nil, open: false, close_url: nil, id: "#{title.parameterize}-sheet", **html)
    @title = title
    @overline = overline
    @open = open
    @close_url = close_url
    @id = id
    @html = html
  end

  private

  def wrapper_attributes
    # The id keeps a morph from turning one sheet into another, whose dialog would then never become modal
    {id: "#{@id}-host", class: "wk-sheet-host", data: {
      controller: "sheet",
      action: "turbo:before-cache@document->sheet#beforeCache",
      sheet_close_url_value: @close_url
    }}
  end

  def dialog_attributes
    merge_attributes({
      id: @id, class: "wk-sheet", open: @open, aria: {labelledby: "#{@id}-title"},
      data: {sheet_target: "dialog", action: "click->sheet#closeOnBackdrop close->sheet#closed"}
    }, @html)
  end

  def close_attributes
    {class: "wk-sheet__close", aria: {label: "Close"}, data: {action: "sheet#close"}}
  end

  # Focus starts on the title: on the first control it would open the keyboard or highlight Close
  def title_attributes
    {id: "#{@id}-title", class: "heading wk-sheet__title", tabindex: -1, autofocus: true}
  end

  def grab
    tag.span(class: "wk-sheet__grab")
  end
end
