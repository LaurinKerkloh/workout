// 90 → "1:30", like the clock helper in FormattingHelper
export function formatClock(seconds) {
  const pad = (number) => String(number).padStart(2, "0")
  const minutes = Math.floor(seconds / 60)
  if (minutes < 60) return `${minutes}:${pad(seconds % 60)}`
  return `${Math.floor(minutes / 60)}:${pad(minutes % 60)}:${pad(seconds % 60)}`
}

// "1:30" → 90, "45" → 45. The numeric keypad has no colon, so "130" also means 1:30.
export function parseClock(text) {
  const match = text.trim().match(/^(?:(\d+):(\d{1,2})|(\d{1,2})|(\d+)(\d{2}))$/)
  if (!match) return NaN
  const [, minutes, seconds, plain, leading, trailing] = match
  if (plain !== undefined) return Number(plain)
  return Number(minutes ?? leading) * 60 + Number(seconds ?? trailing)
}
