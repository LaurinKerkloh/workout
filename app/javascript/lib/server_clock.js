const offsets = new Map()

// Returns a Date.now() that follows the server's clock, however wrong the phone's is. `renderedAt` is the server's time
// in the page (ms since the epoch). A page seen before (from a cache) keeps the offset from when it was new.
export function serverClock(renderedAt) {
  if (!offsets.has(renderedAt)) offsets.set(renderedAt, renderedAt - Date.now())
  const offset = offsets.get(renderedAt)
  return () => Date.now() + offset
}
