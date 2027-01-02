import { Controller } from "@hotwired/stimulus"
import { formatClock, parseClock } from "lib/clock"

// `display` is the visible text input. For numbers it is the form field itself; for times it shows 0:45 while
// the hidden `field` holds the seconds. With a `sign` toggle, numbers typed without a sign get the one it shows.
export default class extends Controller {
  static targets = ["display", "field", "sign"]
  static values = { step: { type: Number, default: 1 }, min: Number, max: Number, format: String }

  increment() {
    this.#step(1)
  }

  decrement() {
    this.#step(-1)
  }

  select() {
    this.displayTarget.select()
  }

  // The native change event stops here so listeners get exactly one, after the typed text became a valid value
  typed(event) {
    if (!event.isTrusted) return // dispatched by #write

    event.stopImmediatePropagation()
    let value = this.#parse(this.displayTarget.value)
    if (this.#isNegative && value > 0) value = -value
    if (Number.isNaN(value)) this.#show()
    else this.#write(value)
  }

  // Also works before there is a number
  toggleSign() {
    const negative = !this.#isNegative
    if (this.#value) this.#write(-this.#value)
    this.signTarget.setAttribute("aria-pressed", negative)
  }

  #step(direction) {
    const typed = this.#parse(this.displayTarget.value)
    const current = Number.isNaN(typed) ? this.#value : typed
    this.#write((Number.isNaN(current) ? 0 : current) + direction * this.stepValue)
  }

  #write(value) {
    if (this.hasMinValue) value = Math.max(value, this.minValue)
    if (this.hasMaxValue) value = Math.min(value, this.maxValue)
    value = Math.round(value * 100) / 100
    const changed = value !== this.#value
    this.#field.value = value
    this.#field.setAttribute("value", value)
    this.#show()
    if (this.hasSignTarget) this.signTarget.setAttribute("aria-pressed", value < 0)
    if (!changed) return

    this.#field.dispatchEvent(new Event("change", { bubbles: true }))
    this.dispatch("change", { detail: { value } })
  }

  #show() {
    const value = this.#value
    if (Number.isNaN(value)) this.displayTarget.value = ""
    else this.displayTarget.value = this.#isTime ? formatClock(value) : value
  }

  #parse(text) {
    if (this.#isTime) return parseClock(text)
    return text.trim() === "" ? NaN : Number(text.trim().replace(",", "."))
  }

  // The value attribute always holds the last valid value, also while something else is being typed
  get #value() {
    const value = this.#field.getAttribute("value")
    return value ? Number(value) : NaN
  }

  get #field() {
    return this.hasFieldTarget ? this.fieldTarget : this.displayTarget
  }

  get #isNegative() {
    return this.hasSignTarget && this.signTarget.getAttribute("aria-pressed") === "true"
  }

  get #isTime() {
    return this.formatValue === "time"
  }
}
