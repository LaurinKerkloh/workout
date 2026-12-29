import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { key: String }

  connect() {
    localStorage.removeItem(this.keyValue)
  }
}
