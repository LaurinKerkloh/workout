import { Controller } from "@hotwired/stimulus"
import { formatClock } from "lib/clock"
import { serverClock } from "lib/server_clock"

// The running time since `since`. Both values are the server's, in ms since the epoch.
export default class extends Controller {
  static values = { since: Number, now: Number }

  connect() {
    this.now = serverClock(this.nowValue)
    this.interval = setInterval(() => this.tick(), 1000)
  }

  disconnect() {
    clearInterval(this.interval)
  }

  tick() {
    this.element.textContent = formatClock(Math.max(0, Math.floor((this.now() - this.sinceValue) / 1000)))
  }
}
