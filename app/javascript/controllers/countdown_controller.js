import { Controller } from "@hotwired/stimulus"
import { formatClock } from "lib/clock"

// Counts a timed set down. Only a help for holding it: logging works with or without.
export default class extends Controller {
  static targets = ["time", "button"]
  static values = { seconds: Number }

  disconnect() {
    clearInterval(this.interval)
  }

  toggle() {
    if (this.interval) return this.#stop(this.secondsValue)

    this.endsAt = Date.now() + this.secondsValue * 1000
    this.buttonTarget.textContent = "Stop timer"
    this.interval = setInterval(() => this.tick(), 250)
  }

  tick() {
    const left = Math.max(0, Math.ceil((this.endsAt - Date.now()) / 1000))
    this.timeTarget.textContent = formatClock(left)
    if (left > 0) return

    navigator.vibrate?.([200, 100, 200])
    this.#stop(0)
  }

  #stop(shown) {
    clearInterval(this.interval)
    this.interval = null
    this.buttonTarget.textContent = "Start timer"
    this.timeTarget.textContent = formatClock(shown)
  }
}
