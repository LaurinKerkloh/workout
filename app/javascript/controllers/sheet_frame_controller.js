import { Controller } from "@hotwired/stimulus"

// The layout's <turbo-frame id="sheet">: whatever loads into it is open, an empty frame is closed
export default class extends Controller {
  connect() {
    if (this.element.firstElementChild) this.open()
  }

  open() {
    if (!this.element.firstElementChild) return this.close()

    this.opener ??= document.activeElement
    this.page.inert = true
    if (!this.element.contains(document.activeElement)) {
      this.element.tabIndex = -1
      this.element.focus({ preventScroll: true })
    }
  }

  close() {
    this.page.inert = false
    if (!this.element.firstElementChild) return

    this.element.replaceChildren()
    // Without this, the same link would not load again
    this.element.removeAttribute("src")
    this.opener?.focus({ preventScroll: true })
    this.opener = null
  }

  closeOnBackdrop(event) {
    if (event.target === this.element) this.close()
  }

  get page() {
    return document.querySelector(".app")
  }
}
