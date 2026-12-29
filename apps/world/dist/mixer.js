// Keep the long song streaming. Short, overlapping sounds use Web Audio's
// clock so a slow frame or a scene rebuild doesn't break up a chime.
export function createMixer() {
  const levels = {music:0,effects:0}
  const buffers = new Map()
  const voices = new Set()
  let context, music, effects, song, bed, weather, playing, unavailable = false
  let generation = 0
  const notice = () => document.getElementById('sound-error')
  function report(message) {
    if (notice()) notice().textContent = message
  }
  function gain(output,value) {
    const node = context.createGain()
    node.gain.value = value
    node.connect(output)
    return node
  }
  function volume(node,value,seconds=.015) {
    node.gain.setTargetAtTime(value,context.currentTime,seconds)
  }
  function buffer(file) {
    if (!buffers.has(file)) {
      buffers.set(file,fetch('audio/'+file,{mode:'same-origin'})
        .then(response=>{
          if (!response.ok) throw new Error()
          return response.arrayBuffer()
        })
        .then(bytes=>context.decodeAudioData(bytes))
        .catch(()=>{
          buffers.delete(file)
          report('A game sound could not load. Check your connection and reload to try again.')
        }))
    }
    return buffers.get(file)
  }
  function source(data,level) {
    const node = context.createBufferSource()
    node.buffer = data
    const channel = gain(effects,level)
    node.connect(channel)
    node.onended = ()=>{
      voices.delete(node)
      node.disconnect()
      channel.disconnect()
    }
    return {node,channel}
  }
  async function cue(name,level,rate=1,delay=0) {
    if (!context || unavailable || !levels.effects || document.hidden) return
    const start = context.currentTime
    const current = generation
    const data = await buffer(name+'.wav')
    if (!data || current!==generation || !levels.effects || document.hidden) return
    if ((name==='left' || name==='right') && context.currentTime-start>.18) return
    const {node} = source(data,level)
    node.playbackRate.value = rate
    voices.add(node)
    node.start(start+delay)
  }
  async function ambience() {
    if (!weather || weather===playing || !levels.effects || document.hidden) return
    const next = playing = weather
    const data = await buffer(next+'.mp3')
    if (next!==playing) return
    if (!data) { playing = null; return }
    if (bed) {
      volume(bed.channel,0,.15)
      bed.node.stop(context.currentTime+.9)
    }
    bed = source(data,0)
    bed.node.loop = true
    bed.node.start()
    volume(bed.channel,.24,.18)
  }
  function stopCues() {
    generation++
    for (const node of voices) node.stop()
    voices.clear()
  }
  function update() {
    if (!context || unavailable) return
    volume(music,document.hidden ? 0 : levels.music)
    volume(effects,document.hidden ? 0 : levels.effects)
    if (document.hidden || !levels.effects) stopCues()
    else ambience()
    if (document.hidden || !levels.music) song.pause()
    else if (song.paused) {
      if (!song.src || song.error) song.src = 'audio/love-this-better-than-la.mp3'
      song.play().catch(error=>{
        if (error.name!=='AbortError') report('Music paused. Tap the game to try again.')
      })
    }
  }
  function activate(event) {
    if (unavailable || !event.isTrusted || event.metaKey || event.ctrlKey || event.altKey) return
    if (context?.state==='running' && (!song.paused || !levels.music)) return
    try {
      if (!context) {
        context = new AudioContext()
        music = gain(context.destination,0)
        effects = gain(context.destination,0)
        song = new Audio()
        song.loop = true
        context.createMediaElementSource(song).connect(music)
        song.onplaying = ()=>{ if (notice()?.textContent.startsWith('Music paused')) report('') }
      }
      if (context.state!=='running') context.resume().catch(()=>{})
      update()
    } catch {
      unavailable = true
      report('Sound is unavailable in this browser. You can still play.')
    }
  }
  // The touch pad and the keyboard both work without focusing the canvas.
  for (const type of ['pointerdown','keydown','touchend','click']) {
    addEventListener(type,activate,{capture:true,passive:true})
  }
  document.addEventListener('visibilitychange',update)
  window.worldCue = cue
  window.worldWeather = time=>{
    stopCues()
    weather = time
    if (context && !unavailable) ambience()
  }
  return {
    set(key,value) {
      levels[key] = value
      update()
    },
    preview:()=>cue('marker',.42)
  }
}
