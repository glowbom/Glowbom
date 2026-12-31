import {usesGreeceTrack} from './mixer.js'

const storageKey = 'glowbom.world.sound.v1'
const modes = {rotate:'Rotate each crossing',shuffle:'Shuffle each crossing',
  original:'Original',nylon:'Nylon',instrumental:'Instrumental'}
const speaker = `<svg aria-hidden="true" viewBox="0 0 24 24" width="22" height="22"
    fill="none" stroke="currentColor" stroke-width="2" stroke-linejoin="round" stroke-linecap="round">
  <path d="M3 9h4l5-4v14l-5-4H3z"/>
  <path class="sound-waves" d="M15.6 8.6a5 5 0 0 1 0 6.8M18.4 5.8a9 9 0 0 1 0 12.4"/>
  <path class="sound-cross" d="m16.5 9.5 5 5m0-5-5 5"/>
</svg>`

function channel(key,label) {
  const id = 'sound-'+key
  return `<section>
    <div class="sound-row">
      <div>
        <label for="${id}">${label}</label>
        ${key==='music' ? '<p id="sound-track">Love This Better Than LA</p>' : ''}
      </div>
      <button type="button" id="${id}-mute" aria-label="Mute ${label.toLowerCase()}">${speaker}<span>Mute</span></button>
    </div>
    <div class="sound-row">
      <input type="range" id="${id}" min="0" max="100" step="1" ${key==='music' ? 'aria-describedby="sound-track"' : ''}>
      <span aria-hidden="true" id="${id}-value"></span>
    </div>
  </section>`
}

export function setupSound({clearMovement,mixer,toast}) {
  const byId = id => document.getElementById(id)
  byId('help').insertAdjacentHTML('beforebegin',`
    <button id="sound-open" type="button" aria-label="Sound" title="Sound" aria-haspopup="dialog" aria-controls="sound">${speaker}</button>`)
  document.body.insertAdjacentHTML('beforeend',`
    <dialog id="sound" class="race-panel" aria-labelledby="sound-title">
      <form method="dialog">
        <div class="sound-row sound-heading">
          <h2 id="sound-title" tabindex="-1" autofocus>Sound</h2>
          <button type="button" id="sound-reset">Use setup defaults</button>
        </div>
        ${channel('music','Music')}
        <label id="sound-mode-label" for="sound-mode">Soundtrack</label>
        <select id="sound-mode"></select>
        <section id="sound-links" hidden>
          <strong>Linked music</strong>
          <p id="sound-hosts"></p>
          <button type="button" id="sound-allow">Allow linked music</button>
          <button type="button" id="sound-local">Use built-in music</button>
          <p id="sound-link-status" role="status"></p>
        </section>
        ${channel('effects','Sound effects')}
        <p role="status" id="sound-error"></p>
        <p role="status" id="sound-notice"></p>
        <button id="sound-done" class="race-primary">Done</button>
      </form>
    </dialog>`)
  const dialog = byId('sound')
  const open = byId('sound-open')
  open.onclick = () => {
    clearMovement()
    dialog.showModal()
    dialog.scrollTop = 0
  }

  // Store only explicit preferences. Setup defaults can change with each copy.
  let saved
  try { saved = JSON.parse(localStorage.getItem(storageKey)) } catch {}
  let prefs = {}, setup, crossing, track, allowed = false, hosts = [], greece = false
  const mode = byId('sound-mode')
  const allow = byId('sound-allow')
  const local = byId('sound-local')
  mode.add(new Option('Use setup','setup'))
  for (const [id,text] of Object.entries(modes)) mode.add(new Option(text,id))
  if (typeof saved?.mode==='string' && Object.hasOwn(modes,saved.mode)) prefs.mode = saved.mode

  function save() {
    const notice = byId('sound-notice')
    try {
      localStorage.setItem(storageKey,JSON.stringify(prefs))
      notice.textContent = ''
    } catch {
      notice.textContent = 'Sound changes last until you reload. Allow browser storage to keep them.'
    }
  }
  function selectTrack(change=false) {
    if (greece) {
      track = 'greece'
      byId('sound-track').textContent = 'Greece · Every run'
      mixer.track(track,undefined,setup.library)
      return
    }
    const choice = prefs.mode || setup.mode
    const list = setup.playlist
    if (choice==='rotate') track = list[(crossing-1)%list.length]
    else if (choice!=='shuffle') track = choice
    else if (change || !list.includes(track)) {
      const next = list.filter(id=>id!==track)
      track = next[Math.floor(Math.random()*next.length)] || list[0]
    }
    mode.value = prefs.mode || 'setup'
    mode.options[0].text = 'Setup · '+modes[setup.mode]
    const link = allowed && setup.sources[track]
    const builtIn = setup.library!=='off'
    byId('sound-track').textContent = link ? modes[track]+' · '+new URL(link).hostname :
      builtIn ? 'Love This Better Than LA · '+modes[track] : 'Built-in audio is off. Enable it in Customize under Sound defaults.'
    allow.hidden = allowed
    local.hidden = !allowed
    local.textContent = builtIn ? 'Use built-in music' : 'Turn off linked music'
    byId('sound-hosts').textContent = allowed ?
      'Allowed for this visit only. '+hosts.join(', ') :
      'Allow this tab to load music from '+hosts.join(', ')+
      '? These sites will see your IP address.'+(builtIn?' Built-in tracks play until you allow it.':'')
    mixer.track(track,link || undefined,setup.library)
  }
  mode.onchange = ()=>{
    if (mode.value==='setup') delete prefs.mode
    else prefs.mode = mode.value
    selectTrack(true)
    save()
  }
  allow.onclick = ()=>{
    allowed = true
    selectTrack()
    local.focus()
  }
  local.onclick = ()=>{
    allowed = false
    selectTrack()
    allow.focus()
  }

  function connect(key) {
    const muted = key+'Muted'
    const range = byId('sound-'+key)
    const toggle = byId(range.id+'-mute')
    const percent = byId(range.id+'-value')
    const level = saved?.[key]
    if (Number.isInteger(level) && level>=0 && level<=100) prefs[key] = level
    if (typeof saved?.[muted]==='boolean') prefs[muted] = saved[muted]
    function update() {
      const value = prefs[key] ?? setup[key+'Volume']
      range.value = value
      const silent = prefs[muted] || !value
      const text = value+'%'
      percent.textContent = text
      range.setAttribute('aria-valuetext',text+(silent ? ', muted' : ''))
      range.style.setProperty('--level',text)
      toggle.setAttribute('aria-pressed',String(silent))
      toggle.querySelector('span').textContent = silent ? 'Muted' : 'Mute'
      mixer.set(key,silent ? 0 : value/100)
      open.classList.toggle('sound-off',dialog.querySelectorAll('[aria-pressed=true]').length===2)
    }
    function commit() {
      save()
      if (dialog.open && key==='effects' && !prefs[muted]) mixer.preview(setup.effects.marker)
    }
    range.oninput = ()=>{
      prefs[key] = range.valueAsNumber
      prefs[muted] = !prefs[key]
      update()
    }
    range.onchange = commit
    toggle.onclick = ()=>{
      prefs[muted] = toggle.getAttribute('aria-pressed')!=='true'
      if (!range.valueAsNumber) prefs[key] = setup[key+'Volume'] || (key==='music'?35:30)
      update()
      commit()
    }
    return update
  }
  const music = connect('music')
  const effects = connect('effects')
  byId('sound-reset').onclick = ()=>{
    prefs = {}
    allowed = false
    selectTrack()
    music()
    effects()
    save()
  }
  window.worldWeather = (number,background,level)=>{
    const changed = crossing!==number
    crossing = number
    selectTrack(changed)
    mixer.weather(background,level)
  }
  return (audio,number)=>{
    const changed = JSON.stringify(setup?.sources)!==JSON.stringify(audio.sources)
    const advance = crossing!==number
    crossing = number
    setup = audio
    greece = usesGreeceTrack(audio)
    byId('guide-music').textContent = greece ? 'Greece plays on every run.' :
      'Rotate tracks each crossing, shuffle or select a favorite.'
    mode.hidden = byId('sound-mode-label').hidden = greece
    hosts = greece ? [] : [...new Set(Object.values(audio.sources).map(link=>new URL(link).hostname))]
    byId('sound-links').hidden = !hosts.length
    if (changed) {
      allowed = false
      if (hosts.length) toast('This setup includes linked music. Open Sound to allow it.')
    }
    selectTrack(advance)
    music()
    effects()
  }
}
