// Says so when a request didn't reach the server: otherwise a tap on "Log set" would silently do nothing
const clear = () => document.querySelectorAll("[data-connection-alert]").forEach((alert) => alert.remove())

document.addEventListener("turbo:fetch-request-error", () => {
  clear()
  const alert = document.getElementById("connection-alert").content.cloneNode(true)
  // An open sheet covers the rest of the page
  const place = document.querySelector("dialog[open] .wk-sheet__body") ?? document.getElementById("flash")
  place.prepend(alert)
})

document.addEventListener("turbo:before-fetch-response", clear)
