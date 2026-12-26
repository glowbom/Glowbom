let context: AudioContext | undefined

// Short percussive feedback. The noise burst makes a key tap, with a softer
// low-frequency body for the larger buttons and a flurry of keys as work begins.
export function clickKeys(work = false) {
  if (!window.AudioContext) return
  const ac = context ??= new AudioContext()
  if (ac.state === 'suspended') void ac.resume()
  const buffer = ac.createBuffer(1, Math.ceil(.066 * ac.sampleRate), ac.sampleRate)
  const out = buffer.getChannelData(0)
  for (let i = 0; i < out.length; i++) {
    const t = i / ac.sampleRate
    out[i] = (.22 * (Math.random() - .5) + .117 * Math.sin(1150 * t)) * Math.exp(-108 * t)
  }
  for (let i = 0; i < (work ? 7 : 1); i++) {
    const player = ac.createBufferSource()
    player.buffer = buffer
    player.playbackRate.value = work ? .94 + Math.random() * .72 : .86
    player.connect(ac.destination)
    player.start(ac.currentTime + i * .078 + (i ? .034 * Math.random() : 0))
  }
}
