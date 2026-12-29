import { Controller } from "@hotwired/stimulus"

// Goes to another page when something happens, without leaving this one in the history
export default class extends Controller {
  static values = { url: String }

  go() {
    window.Turbo.visit(this.urlValue, { action: "replace" })
  }
}
