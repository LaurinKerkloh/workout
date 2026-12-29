import { Controller } from "@hotwired/stimulus"

// Saves a form in the background, one request at a time and always with the latest values. It doesn't use Turbo's form
// submission, because that is cancelled by the next one and by navigation.
export default class extends Controller {
  static targets = ["status"]

  // Also reached when the sheet closes, so nothing typed gets lost
  disconnect() {
    if (this.timer) this.save()
  }

  saveSoon() {
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.save(), 600)
  }

  save() {
    clearTimeout(this.timer)
    this.timer = null
    this.pending = new FormData(this.element)
    this.saving ??= this.#run().finally(() => (this.saving = null))
  }

  // Holds back all other requests until everything is saved, so their responses can't show old values
  wait(event) {
    if (this.timer) this.save()
    if (!this.saving) return

    event.preventDefault()
    this.saving.then(() => event.detail.resume())
  }

  async #run() {
    while (this.pending) {
      const body = this.pending
      this.pending = null
      await this.#send(body)
    }
  }

  async #send(body) {
    try {
      const response = await fetch(this.element.action, {
        method: "POST",
        body,
        headers: { Accept: "text/vnd.turbo-stream.html" },
        redirect: "manual",
        keepalive: true
      })
      if (response.ok) {
        window.Turbo.renderStreamMessage(await response.text())
        this.#say("")
      } else {
        // Refused: the reloaded page shows why and what is stored
        window.Turbo.visit(window.location.href, { action: "replace" })
      }
    } catch {
      this.#say("Not saved. Check your connection and change it again.")
    }
  }

  #say(text) {
    if (this.hasStatusTarget) this.statusTarget.textContent = text
  }
}
