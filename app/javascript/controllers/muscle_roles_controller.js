import { Controller } from "@hotwired/stimulus"

// A muscle is either primary or secondary: checking it in one group unchecks it in the other
export default class extends Controller {
  pick({ target }) {
    if (!target.checked || !target.name.endsWith("_muscle_ids][]")) return

    const same = this.element.querySelectorAll(`input[name$="_muscle_ids][]"][value="${target.value}"]`)
    same.forEach((checkbox) => { if (checkbox !== target) checkbox.checked = false })
  }
}
