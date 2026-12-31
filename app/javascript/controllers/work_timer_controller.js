import { Controller } from "@hotwired/stimulus"
import { formatClock } from "lib/clock"
import { signalEnd, signalStart } from "lib/timer_signal"

// Times a set: first a countdown to get ready, then the set. Then it logs the set by itself.
export default class extends Controller {
  static targets = ["label", "time", "total", "arc", "status", "form", "seconds", "button"]
  static values = { seconds: Number, ready: Number }

  connect() {
    if (document.documentElement.hasAttribute("data-turbo-preview")) return

    this.held = null
    this.#run("Get ready", Date.now(), this.readyValue)
    this.interval = setInterval(() => this.tick(), 250)
  }

  disconnect() {
    clearInterval(this.interval)
  }

  // By the clock and not by counting ticks, which are late in the background
  tick() {
    if (Date.now() >= this.endsAt) {
      if (this.working) return this.#finish()

      this.working = true
      this.buttonTarget.disabled = false
      this.#run("Work", this.endsAt, this.secondsValue)
      signalStart()
    }
    this.#show()
  }

  // For every submit. A second try after a lost connection sends the same time.
  stop() {
    clearInterval(this.interval)
    this.held ??= Math.max(1, Math.min(this.secondsValue, Math.floor((Date.now() - this.startedAt) / 1000)))
    this.secondsTarget.value = this.held
  }

  #finish() {
    this.held = this.secondsValue
    clearInterval(this.interval)
    this.#show()
    this.statusTarget.textContent = "Set is over"
    signalEnd()
    this.formTarget.requestSubmit(this.buttonTarget)
  }

  #run(label, startedAt, seconds) {
    this.startedAt = startedAt
    this.total = seconds
    this.endsAt = startedAt + seconds * 1000
    this.labelTarget.textContent = label
    this.statusTarget.textContent = label
    this.timeTarget.setAttribute("aria-label", label)
    this.totalTarget.textContent = formatClock(seconds)
  }

  #show() {
    const left = Math.max(0, Math.ceil((this.endsAt - Date.now()) / 1000))
    this.timeTarget.textContent = formatClock(left)
    this.arcTarget.style.strokeDashoffset = left > 0 ? 1 - left / this.total : 0
  }
}
