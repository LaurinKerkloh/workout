import { Controller } from "@hotwired/stimulus"

// The submit button names the chosen radio
export default class extends Controller {
  static targets = ["option", "submit"]

  update() {
    const chosen = this.optionTargets.find((option) => option.checked)
    if (chosen) this.submitTarget.textContent = chosen.dataset.label
  }
}
