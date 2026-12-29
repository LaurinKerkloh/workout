import { Controller } from "@hotwired/stimulus"

const THRESHOLD = 4 // px before a press becomes a drag
const EDGE = 100 // px from the top and bottom of the free area where the page starts to scroll
const MAX_SPEED = 14 // px per frame

// Moves items by their handle, also into other lists that accept their type. While dragging, the item stays in place;
// a line shows where it would go. The arrow keys on a handle move the item within its list.
export default class extends Controller {
  static targets = ["list", "item", "form"]

  disconnect() {
    this.#cleanUp()
  }

  start(event) {
    if (event.button !== 0 || this.drag) return

    const item = this.#itemOf(event.currentTarget)
    this.drag = { item, pointerId: event.pointerId, startY: event.clientY, y: event.clientY, listeners: new AbortController() }
    const options = { signal: this.drag.listeners.signal }
    window.addEventListener("pointermove", (move) => this.#move(move), options)
    window.addEventListener("pointerup", (up) => this.#drop(up), options)
    window.addEventListener("pointercancel", () => this.#cleanUp(), options)
    window.addEventListener("keydown", (key) => key.key === "Escape" && this.#cleanUp(), options)
  }

  step(event) {
    const by = { ArrowUp: -1, ArrowDown: 1 }[event.key]
    if (!by) return

    event.preventDefault()
    const item = this.#itemOf(event.currentTarget)
    const list = item.parentElement
    const siblings = this.#itemsIn(list)
    const index = siblings.indexOf(item) + by
    if (index >= 0 && index < siblings.length) this.#submit(item, list, index)
  }

  // A handle in a section header would otherwise fold the section
  ignore(event) {
    event.preventDefault()
  }

  #move(event) {
    const drag = this.drag
    if (event.pointerId !== drag.pointerId) return

    drag.y = event.clientY
    if (!drag.ghost) {
      if (Math.abs(drag.y - drag.startY) < THRESHOLD) return
      this.#lift()
    }
    this.#update()
  }

  #lift() {
    const { drag } = this
    drag.item.classList.add("plan-item--dragged")
    drag.ghost = this.#add("plan-ghost")
    drag.ghost.textContent = drag.item.dataset.name
    drag.line = this.#add("plan-dropline")
    drag.frame = requestAnimationFrame(() => this.#scroll())
  }

  #add(className) {
    const element = document.createElement("div")
    element.className = className
    this.element.append(element)
    return element
  }

  #update() {
    const { drag } = this
    drag.ghost.style.top = `${drag.y}px`
    this.#openSectionAt(drag.y)

    const gaps = this.#gaps()
    drag.gap = gaps.reduce((best, gap) => (Math.abs(gap.y - drag.y) < Math.abs(best.y - drag.y) ? gap : best), gaps[0])
    if (!drag.gap) return

    const origin = this.element.getBoundingClientRect()
    drag.line.style.top = `${drag.gap.y - origin.top}px`
    drag.line.style.left = `${drag.gap.left - origin.left}px`
    drag.line.style.width = `${drag.gap.width}px`
  }

  #scroll() {
    const { drag } = this
    const top = document.querySelector(".app-top")?.getBoundingClientRect().bottom ?? 0
    const bottom = document.querySelector(".app-actions")?.getBoundingClientRect().top ?? window.innerHeight
    // Only towards the edge the finger moves to: many drags start close to one
    const above = drag.y < drag.startY ? top + EDGE - drag.y : 0
    const below = drag.y > drag.startY ? drag.y - (bottom - EDGE) : 0
    const depth = above > 0 ? -above : Math.max(0, below)
    if (depth) {
      const before = window.scrollY
      window.scrollBy(0, Math.max(-1, Math.min(1, depth / EDGE)) * MAX_SPEED)
      if (window.scrollY !== before) this.#update()
    }
    drag.frame = requestAnimationFrame(() => this.#scroll())
  }

  #drop(event) {
    if (event.pointerId !== this.drag.pointerId) return

    const { item, gap } = this.drag
    this.#cleanUp()
    if (!gap) return

    const others = this.#itemsIn(gap.list).filter((other) => other !== item)
    if (gap.list === item.parentElement && this.#itemsIn(gap.list).indexOf(item) === gap.index) return

    // Right away, so the item doesn't jump back until the server has answered
    gap.list.insertBefore(item, others[gap.index] ?? null)
    this.#submit(item, gap.list, gap.index)
  }

  #cleanUp() {
    const { drag } = this
    if (!drag) return

    this.drag = null
    drag.listeners.abort()
    cancelAnimationFrame(drag.frame)
    drag.item.classList.remove("plan-item--dragged")
    drag.ghost?.remove()
    drag.line?.remove()
  }

  // The places the dragged item could go to: between the other items of every list that takes it
  #gaps() {
    const { item } = this.drag
    return this.listTargets.filter((list) => this.#accepts(list, item)).flatMap((list) => {
      const { left, width, top, height } = list.getBoundingClientRect()
      const rects = this.#itemsIn(list).filter((other) => other !== item).map((other) => other.getBoundingClientRect())
      if (rects.length === 0) return [{ list, index: 0, left, width, y: top + height / 2 }]

      return [...rects, null].map((rect, index) => {
        const previous = rects[index - 1]
        const y = !previous ? rect.top - 6 : !rect ? previous.bottom : (previous.bottom + rect.top) / 2
        return { list, index, left, width, y }
      })
    })
  }

  #accepts(list, item) {
    return !item.contains(list) && list.getClientRects().length > 0 && list.dataset.accepts.split(" ").includes(item.dataset.type)
  }

  #openSectionAt(y) {
    if (this.drag.item.dataset.type === "Section") return

    for (const details of this.element.querySelectorAll("details:not([open])")) {
      const { top, bottom } = details.getBoundingClientRect()
      if (y > top && y < bottom) details.open = true
    }
  }

  #itemOf(handle) {
    return handle.closest("[data-reorder-target~='item']")
  }

  #itemsIn(list) {
    return [...list.children].filter((child) => child.matches("[data-reorder-target~='item']"))
  }

  #submit(item, list, index) {
    const form = this.formTarget
    form.action = item.dataset.url
    form.elements.parent_id.value = list.dataset.parentId ?? ""
    form.elements.position.value = index + 1
    form.requestSubmit()
  }
}
