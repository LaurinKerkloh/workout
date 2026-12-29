import { Controller } from "@hotwired/stimulus"

// Keeps the screen on. The browser drops the lock whenever the page is hidden, so it's requested again.
export default class extends Controller {
  connect() {
    this.request()
  }

  disconnect() {
    this.#release()
  }

  async request() {
    if (document.visibilityState !== "visible") return

    try {
      const lock = await navigator.wakeLock?.request("screen")
      this.#release()
      this.lock = lock
      if (!this.element.isConnected) this.#release()
    } catch {
      // Unsupported or refused, e.g. to save power: the screen turns off as usual
    }
  }

  #release() {
    this.lock?.release()
    this.lock = null
  }
}
