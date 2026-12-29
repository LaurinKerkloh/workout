import { Controller } from "@hotwired/stimulus"

// Picks exercises from a searchable list. They are submitted in the order they were picked, which is the order in a
// superset.
export default class extends Controller {
  static targets = ["search", "option", "checkbox", "empty", "parent", "submit", "superset"]

  connect() {
    this.picked = this.checkboxTargets.filter((checkbox) => checkbox.checked)
    this.update()
  }

  filter() {
    const words = this.searchTarget.value.toLowerCase().split(/\s+/)
    for (const option of this.optionTargets) {
      option.hidden = !words.every((word) => option.dataset.text.includes(word))
    }
    this.emptyTarget.hidden = this.optionTargets.some((option) => !option.hidden)
  }

  pick({ target }) {
    this.picked = this.picked.filter((checkbox) => checkbox !== target)
    if (target.checked) this.picked.push(target)
    this.update()
  }

  update() {
    const count = this.picked.length
    this.submitTarget.disabled = count === 0
    this.submitTarget.textContent = count > 1 ? `Add ${count} exercises` : "Add exercise"
    this.supersetTarget.disabled = count < 2
    this.supersetTarget.hidden =
      this.hasParentTarget && this.parentTarget.selectedOptions[0]?.dataset.superset === "true"
  }

  order({ formData }) {
    formData.delete("exercise_ids[]")
    for (const checkbox of this.picked) formData.append("exercise_ids[]", checkbox.value)
  }
}
