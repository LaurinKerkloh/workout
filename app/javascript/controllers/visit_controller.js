import { Controller } from "@hotwired/stimulus"

// Goes to another page when something happens, without leaving this one in the history
export default class extends Controller {
  static values = { url: String }

  disconnect() {
    window.removeEventListener("online", this.go)
  }

  // Waits while a sheet is open, where someone may be typing, and without a connection, which would end on an error page
  go = () => {
    const sheet = document.querySelector("dialog[open]")
    if (sheet) sheet.addEventListener("close", this.go, { once: true })
    else if (navigator.onLine) window.Turbo.visit(this.urlValue, { action: "replace" })
    else window.addEventListener("online", this.go, { once: true })
  }
}
