import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  // The server doesn't know which sections are open
  keepOpen(event) {
    if (event.target.matches("details") && event.detail.attributeName === "open") event.preventDefault()
  }
}
