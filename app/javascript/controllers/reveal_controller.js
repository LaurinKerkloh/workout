import { Controller } from "@hotwired/stimulus"

// Scrolls to something that was just added
export default class extends Controller {
  connect() {
    for (let details = this.element.closest("details"); details; details = details.parentElement.closest("details")) {
      details.open = true
    }
    this.element.scrollIntoView({ block: "center" })
  }
}
