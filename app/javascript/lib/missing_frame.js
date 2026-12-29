// A sheet that can't be shown any more, because the plan changed elsewhere: show the page it redirected to, or reload
document.addEventListener("turbo:frame-missing", (event) => {
  const { response, visit } = event.detail
  event.preventDefault()
  visit(response.ok ? response.url : window.location.href, { action: "replace" })
})
