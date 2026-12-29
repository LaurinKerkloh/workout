import { Controller } from "@hotwired/stimulus"
import { formatClock } from "lib/clock"

// Counts down to an absolute time, so a phone that slept through the rest shows the right value when it wakes up.
export default class extends Controller {
  static targets = ["time", "total", "arc", "status"]
  static values = { endsAt: Number, seconds: Number, key: String } // endsAt in ms since the epoch

  connect() {
    if (document.documentElement.hasAttribute("data-turbo-preview")) return

    this.startsAt = this.endsAtValue - this.secondsValue * 1000
    this.endsAt = this.#stored ?? this.endsAtValue
    this.wasRunning = false
    this.finished = false
    this.interval = setInterval(() => this.tick(), 250)
    // Deferred so that controllers connecting in the same pass hear about a rest that is already over
    this.firstTick = setTimeout(() => this.tick())
  }

  disconnect() {
    clearInterval(this.interval)
    clearTimeout(this.firstTick)
  }

  adjust({ params: { by } }) {
    this.endsAt = Math.max(Date.now(), this.endsAt + by * 1000)
    this.#store()
    this.tick()
  }

  tick() {
    const left = Math.max(0, Math.ceil((this.endsAt - Date.now()) / 1000))
    const total = Math.max(0, Math.round((this.endsAt - this.startsAt) / 1000))

    this.timeTarget.textContent = formatClock(left)
    this.totalTarget.textContent = formatClock(total)
    this.arcTarget.style.strokeDashoffset = left > 0 ? 1 - Math.min(1, left / total) : 0

    if (left > 0) {
      this.wasRunning = true
      this.finished = false
      this.statusTarget.textContent = ""
    } else if (!this.finished) {
      this.#finish()
    }
  }

  #finish() {
    this.finished = true
    this.statusTarget.textContent = "Rest is over"
    if (this.wasRunning) navigator.vibrate?.([200, 100, 200])
    this.dispatch("finished")
  }

  get #storageKey() {
    return `rest-timer:${this.keyValue}`
  }

  get #stored() {
    if (!this.keyValue) return null
    return Number(sessionStorage.getItem(this.#storageKey)) || null
  }

  #store() {
    if (this.keyValue) sessionStorage.setItem(this.#storageKey, this.endsAt)
  }
}
