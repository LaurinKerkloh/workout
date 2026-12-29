import { Controller } from "@hotwired/stimulus"

// Goes to another page when something happens, without leaving this one in the history
export default class extends Controller {
  static values = { url: String }

  disconnect() {
    window.removeEventListener("online", this.go)
  }

  // Without a connection it would end on an error page, so it waits
  go = () => {
    if (navigator.onLine) window.Turbo.visit(this.urlValue, { action: "replace" })
    else window.addEventListener("online", this.go, { once: true })
  }
}
