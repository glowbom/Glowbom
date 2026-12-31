const files = {original:'love-this-better-than-la',nylon:'nylon',instrumental:'instrumental',greece:'greece'}

const glowbom = 'https://audio.glowbom.com/apps/world/'

// The portable World format has three slots. Older exports put the same
// official recording in all three to keep it fixed across saved preferences.
export function usesGreeceTrack(audio) {
  return audio.library===glowbom && ['original','nylon','instrumental'].every(
    id=>audio.sources[id]===glowbom+files.greece+'.mp3')
}

// Only the selected, approved track is read. Give the media element a
// local blob so a link cannot redirect the player to a different host.
async function linkedTrack(url,signal) {
  const limit = 20*1024*1024
  const response = await fetch(url,{mode:'cors',credentials:'omit',referrerPolicy:'no-referrer',
    redirect:'error',signal})
  const type = response.headers.get('Content-Type')?.split(';')[0].toLowerCase()
  if (!response.ok || !type?.startsWith('audio/') || Number(response.headers.get('Content-Length'))>limit)
    throw new Error()
  const reader = response.body.getReader()
  const parts = []
  let size = 0
  while (true) {
    const {done,value} = await reader.read()
    if (done) break
    size += value.byteLength
    if (size>limit) throw new Error()
    parts.push(value)
  }
  if (!size) throw new Error()
  return new Blob(parts,{type})
}

// Preview servers and other sites can play the public recordings as media.
// Sending them through Web Audio would require CORS for each site's origin.
function mediaEffects(report) {
  const pool = new Map()
  const timers = new Set()
  let bed, level = 0
  function make(file) {
    const audio = new Audio()
    audio.onerror = ()=>report('A game sound could not load. Check your connection and reload to try again.')
    audio.src = glowbom+file
    return audio
  }
  function play(audio) {
    if (!audio.paused || audio.error) return
    audio.play().catch(error=>{
      if (error.name==='NotAllowedError') report('Sound paused. Tap the game to try again.')
    })
  }
  function cue(name,volume,rate,delay) {
    if (!level) return
    if (delay) {
      const timer = setTimeout(()=>{
        timers.delete(timer)
        cue(name,volume,rate,0)
      },delay*1000)
      timers.add(timer)
      return
    }
    if (!pool.has(name)) pool.set(name,[])
    const voices = pool.get(name)
    let voice = voices.find(v=>v.audio.paused)
    if (!voice) {
      // Keep overlapping one-shots bounded on slow connections.
      if (voices.length>=3 || voices[0]?.audio.readyState===0) return
      voice = {audio:make(name+'.wav')}
      voices.push(voice)
    }
    const {audio} = voice
    if (audio.error) return
    voice.volume = volume
    audio.volume = level*volume
    audio.preservesPitch = false
    audio.playbackRate = rate
    audio.currentTime = 0
    play(audio)
  }
  function stop() {
    for (const timer of timers) clearTimeout(timer)
    timers.clear()
    for (const voices of pool.values()) for (const voice of voices) voice.audio.pause()
  }
  function update(value,weather,background) {
    level = value
    if (!level) stop()
    else for (const voices of pool.values()) for (const voice of voices) voice.audio.volume = level*voice.volume
    if (!level || !weather || !background) {
      bed?.pause()
      return
    }
    const file = weather+'.mp3'
    if (!bed || bed.src!==glowbom+file) {
      bed?.pause()
      bed = make(file)
      bed.loop = true
    }
    bed.volume = level*background
    play(bed)
  }
  return {cue,stop,update}
}

// On glowbom.com, use Web Audio's clock for overlapping cues and crossfades.
function webEffects(context,report) {
  const buffers = new Map()
  const voices = new Set()
  const output = gain(context.destination,0)
  let generation = 0, bed, playing, level = 0, background = 0
  function gain(output,value) {
    const node = context.createGain()
    node.gain.value = value
    node.connect(output)
    return node
  }
  async function readSound(file) {
    const response = await fetch(glowbom+file,{mode:'cors',credentials:'omit',redirect:'error',
      referrerPolicy:'no-referrer',signal:AbortSignal.timeout(10000)})
    if (!response.ok) throw new Error()
    return context.decodeAudioData(await response.arrayBuffer())
  }
  function buffer(file) {
    if (!buffers.has(file)) {
      buffers.set(file,readSound(file).catch(()=>{
        // Keep a failed step from making a new request on every stride.
        setTimeout(()=>buffers.delete(file),15000)
        report('A game sound could not load. Check your connection and reload to try again.')
      }))
    }
    return buffers.get(file)
  }
  function source(data,level) {
    const node = context.createBufferSource()
    node.buffer = data
    const channel = gain(output,level)
    node.connect(channel)
    node.onended = ()=>{
      voices.delete(node)
      node.disconnect()
      channel.disconnect()
    }
    return {node,channel}
  }
  async function cue(name,volume,rate,delay) {
    if (!level) return
    const start = context.currentTime
    const current = generation
    const data = await buffer(name+'.wav')
    if (!data || current!==generation || !level) return
    if ((name==='left' || name==='right') && context.currentTime-start>.18) return
    const {node} = source(data,volume)
    node.playbackRate.value = rate
    voices.add(node)
    node.start(start+delay)
  }
  function stop() {
    generation++
    for (const node of voices) node.stop()
    voices.clear()
  }
  async function update(value,weather,volume) {
    level = value
    background = volume
    output.gain.setTargetAtTime(level,context.currentTime,.015)
    if (!level) stop()
    const next = level && background ? weather : null
    if (playing===next) {
      if (bed) bed.channel.gain.setTargetAtTime(background,context.currentTime,.1)
      return
    }
    playing = next
    if (bed) {
      bed.channel.gain.setTargetAtTime(0,context.currentTime,.15)
      bed.node.stop(context.currentTime+.9)
      bed = null
    }
    if (!next) return
    const data = await buffer(next+'.mp3')
    if (next!==playing || bed) return
    if (!data) { playing = null; return }
    bed = source(data,0)
    bed.node.loop = true
    bed.node.start()
    bed.channel.gain.setTargetAtTime(background,context.currentTime,.18)
  }
  return {cue,stop,update}
}

export function createMixer() {
  const levels = {music:0,effects:0}
  let context, music, effects, song, weather, background = 0
  let stream, linked, pending, blob, failed
  const status = text => { document.getElementById('sound-link-status').textContent = text }
  const notice = () => document.getElementById('sound-error')
  function report(message) {
    if (notice()) notice().textContent = message
  }
  function release() {
    pending?.abort()
    pending = null
    if (blob) URL.revokeObjectURL(blob)
    blob = null
  }
  function fallback() {
    release()
    failed = true
    status('The link did not play. '+(stream?'Using the built-in track. ':'')+'Turn linked music off and on to retry.')
    update()
  }
  async function loadLinked() {
    const request = pending = new AbortController()
    const timer = setTimeout(()=>request.abort(),20000)
    status('Loading linked music…')
    try {
      const data = await linkedTrack(linked,request.signal)
      if (request!==pending) return
      pending = null
      blob = URL.createObjectURL(data)
      update()
    } catch {
      if (pending===request) fallback()
    } finally { clearTimeout(timer) }
  }
  function updateEffects() {
    effects?.update(stream && !document.hidden ? levels.effects : 0,weather,background)
  }
  function update() {
    if (!song) return
    updateEffects()
    const volume = document.hidden ? 0 : levels.music
    if (music) music.gain.setTargetAtTime(volume,context.currentTime,.015)
    else song.volume = volume
    if (!volume || (!stream && (!linked || failed))) {
      song.pause()
      if (pending) {
        release()
        status('')
      }
      return
    }
    if (linked && !failed && !blob) {
      song.pause()
      if (!pending) loadLinked()
      return
    }
    const src = blob || stream
    if (song.src!==src) song.src = src
    if (song.paused && !song.error) song.play().catch(error=>{
      if (src===song.src && error.name==='NotAllowedError') report('Music paused. Tap the game to try again.')
    })
  }
  function activate(event) {
    if (!event.isTrusted || event.metaKey || event.ctrlKey || event.altKey) return
    if (!song) {
      song = new Audio()
      song.loop = true
      if (location.origin==='https://glowbom.com' && window.AudioContext) {
        try { context = new AudioContext() } catch { /* Direct playback still works. */ }
      }
      if (context) {
        music = context.createGain()
        music.gain.value = 0
        music.connect(context.destination)
        song.crossOrigin = 'anonymous'
        context.createMediaElementSource(song).connect(music)
        effects = webEffects(context,report)
      } else effects = mediaEffects(report)
      song.onerror = ()=>{
        if (!song.error) return
        if (blob && song.src===blob) fallback()
        else report('Music unavailable. Check your connection and reload to try again.')
      }
      song.onplaying = ()=>{
        if (notice()?.textContent.startsWith('Music ')) report('')
        if (blob && song.src===blob) status('Playing linked music from '+new URL(linked).hostname)
      }
      song.onpause = ()=>{
        if (blob && song.paused) status('Linked music paused.')
      }
    }
    if (context && context.state!=='running') context.resume().catch(()=>{})
    if (song.paused) update()
  }
  for (const type of ['pointerdown','keydown','touchend','click']) {
    addEventListener(type,activate,{capture:true,passive:true})
  }
  document.addEventListener('visibilitychange',update)
  window.worldCue = (name,level,rate=1,delay=0)=>{
    if (!document.hidden && level>0) effects?.cue(name,level,rate,delay)
  }
  return {
    weather(name,level) {
      effects?.stop()
      weather = name
      background = level
      updateEffects()
    },
    track(id,url,library) {
      // Only the official library loads automatically. Custom links require consent.
      const next = library===glowbom ? glowbom+files[id]+'.mp3' : null
      if (stream===next && linked===url) return
      release()
      if (song && !next && !url && song.hasAttribute('src')) {
        song.removeAttribute('src')
        song.load()
        report('')
      }
      status('')
      failed = false
      stream = next
      linked = url
      update()
    },
    set(key,value) {
      levels[key] = value
      update()
    },
    preview(effect) {
      if (effect.volume) window.worldCue(effect.clip,effect.volume/100,effect.pitch)
    }
  }
}
