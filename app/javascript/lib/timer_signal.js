// Beeps and vibrates when a timer starts or ends. The page has the meta tag unless the sound is turned off in the settings.
const soundOn = () => document.querySelector("meta[name=timer-sound]")

let context

// Browsers only allow sound after a tap. The tap that logs the set or starts the countdown is one.
const unlock = () => {
  if (!soundOn()) return

  context ??= new AudioContext()
  resume()
}

// iOS stops the sound when the app goes to the background
const resume = () => {
  if (context && context.state !== "running") context.resume().catch(() => {})
}

document.addEventListener("click", unlock, true)
document.addEventListener("visibilitychange", () => { if (!document.hidden) resume() })

export const signalStart = () => signal([200], [0])

export const signalEnd = () => signal([200, 100, 200], [0, 0.25])

function signal(vibration, beeps) {
  navigator.vibrate?.(vibration)
  if (soundOn() && context?.state === "running") beeps.forEach(beep)
}

function beep(delay) {
  const start = context.currentTime + delay
  const oscillator = new OscillatorNode(context, { frequency: 880 })
  const volume = new GainNode(context, { gain: 0 })
  // Fades in and out, a hard edge would click
  volume.gain.setValueAtTime(0, start)
  volume.gain.linearRampToValueAtTime(0.5, start + 0.01)
  volume.gain.setValueAtTime(0.5, start + 0.13)
  volume.gain.linearRampToValueAtTime(0, start + 0.15)
  oscillator.connect(volume).connect(context.destination)
  oscillator.start(start)
  oscillator.stop(start + 0.15)
}
