import { Controller } from "@hotwired/stimulus"

// Offers an option in a form once one of its steppers was changed
export default class extends Controller {
  static targets = ["option"]

  offer() {
    if (this.hasOptionTarget) this.optionTarget.hidden = false
  }
}
