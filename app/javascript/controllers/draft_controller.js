import { Controller } from "@hotwired/stimulus"

// Keeps what's typed into a form's fields so that leaving the page doesn't lose it. The page after saving
// clears it (saved_draft_controller.js): only the server knows whether it was saved or redirected to the sign-in.
export default class extends Controller {
  static targets = ["field"]
  static values = { key: String }

  connect() {
    const draft = JSON.parse(localStorage.getItem(this.keyValue) ?? "{}")
    this.fieldTargets.forEach((field) => { field.value = draft[field.name] ?? field.value })
  }

  save() {
    const draft = Object.fromEntries(this.fieldTargets.map((field) => [field.name, field.value]))
    localStorage.setItem(this.keyValue, JSON.stringify(draft))
  }
}
