const storageKey = 'glowbom.world.sound.v1'
const defaults = {music:35,effects:65}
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

export function setupSound({clearMovement,mixer}) {
  const byId = id => document.getElementById(id)
  byId('help').insertAdjacentHTML('beforebegin',`
    <button id="sound-open" type="button" aria-label="Sound" title="Sound" aria-haspopup="dialog" aria-controls="sound">${speaker}</button>`)
  document.body.insertAdjacentHTML('beforeend',`
    <dialog id="sound" class="race-panel" aria-labelledby="sound-title">
      <form method="dialog">
        <h2 id="sound-title" tabindex="-1" autofocus>Sound</h2>
        ${channel('music','Music')}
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

  // Sound is a preference for this browser, shared by all World copies.
  let saved
  try { saved = JSON.parse(localStorage.getItem(storageKey)) } catch {}
  const prefs = {}
  function save() {
    const notice = byId('sound-notice')
    try {
      localStorage.setItem(storageKey,JSON.stringify(prefs))
      notice.textContent = ''
    } catch {
      notice.textContent = 'Sound changes last until you reload. Allow browser storage to keep them.'
    }
  }

  function connect(key) {
    const muted = key+'Muted'
    const range = byId('sound-'+key)
    const toggle = byId(range.id+'-mute')
    const percent = byId(range.id+'-value')
    const level = saved?.[key]
    prefs[key] = Number.isInteger(level) && level>=0 && level<=100 ? level : defaults[key]
    prefs[muted] = saved?.[muted]===true || !prefs[key]
    range.value = prefs[key]

    function update() {
      const silent = prefs[muted]
      const text = prefs[key]+'%'
      percent.textContent = text
      range.setAttribute('aria-valuetext',text+(silent ? ', muted' : ''))
      range.style.setProperty('--level',text)
      toggle.setAttribute('aria-pressed',String(silent))
      toggle.querySelector('span').textContent = silent ? 'Muted' : 'Mute'
      mixer.set(key,silent ? 0 : prefs[key]/100)
      open.classList.toggle('sound-off',prefs.musicMuted && prefs.effectsMuted)
    }
    function commit() {
      save()
      if (dialog.open && key==='effects' && !prefs[muted]) mixer.preview()
    }
    range.oninput = () => {
      prefs[key] = range.valueAsNumber
      prefs[muted] = !prefs[key]
      update()
    }
    range.onchange = commit
    toggle.onclick = () => {
      prefs[muted] = !prefs[muted]
      if (!prefs[key]) range.value = prefs[key] = defaults[key]
      update()
      commit()
    }
    update()
  }
  connect('music')
  connect('effects')
}
