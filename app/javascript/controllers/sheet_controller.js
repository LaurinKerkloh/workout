import { Controller } from "@hotwired/stimulus"

const REPLACED_WITHIN_MS = 100
let lastRemovedAt = -Infinity

// A bottom sheet on a native <dialog>, which brings the focus trap, Escape and focus return.
export default class extends Controller {
  static targets = ["dialog"]
  static values = { closeUrl: String }

  // The server renders sheets that are their own page with `open`; only showModal makes them modal
  connect() {
    const dialog = this.dialogTarget
    if (!dialog.open || dialog.matches(":modal")) return

    this.renderedOpen = true
    // A sheet replacing another one (a frame update) shouldn't slide in again
    dialog.toggleAttribute("data-instant", performance.now() - lastRemovedAt < REPLACED_WITHIN_MS)
    dialog.removeAttribute("open")
    dialog.showModal()
  }

  disconnect() {
    if (this.hasDialogTarget && this.dialogTarget.open) lastRemovedAt = performance.now()
  }

  open() {
    this.dialogTarget.removeAttribute("data-instant")
    this.dialogTarget.showModal()
  }

  close(event) {
    event?.preventDefault()
    this.dialogTarget.removeAttribute("data-instant")
    this.dialogTarget.close()
  }

  closeOnBackdrop(event) {
    if (event.target !== this.dialogTarget) return

    const { top, left, right } = this.dialogTarget.getBoundingClientRect()
    if (event.clientY < top || event.clientX < left || event.clientX > right) this.close()
  }

  // Runs for every way of closing, Escape included
  async closed() {
    this.dispatch("closed")
    if (this.hasCloseUrlValue) {
      window.Turbo.visit(this.closeUrlValue, { action: "replace" })
    } else if (this.#frame) {
      await Promise.allSettled(this.dialogTarget.getAnimations().map((animation) => animation.finished))
      if (this.element.isConnected && !this.dialogTarget.open) this.#emptyFrame()
    }
  }

  // Keeps sheets opened on top of a page out of Turbo's snapshot of it
  beforeCache() {
    if (this.hasCloseUrlValue) return

    if (this.#frame) this.#emptyFrame()
    else this.dialogTarget.removeAttribute("open")
  }

  #emptyFrame() {
    const frame = this.#frame
    frame.removeAttribute("src")
    frame.replaceChildren()
  }

  // Only a sheet that arrived open was loaded into the frame; others are part of a page that may use frames itself
  get #frame() {
    return this.renderedOpen && this.element.closest("turbo-frame")
  }
}
