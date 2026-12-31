import {setupRace,clock} from './race.js'
import {createMixer} from './mixer.js'
import {setupSound} from './sound.js'
import {setupWorld} from './settings.js'

const el = id => document.getElementById(id)
const canvas = el('canvas')
const guide = el('guide')
const originalLabel = canvas.getAttribute('aria-label')
const originalGuideTitle = el('guide-title').textContent
const keys = new Set()
let library, timer, previousCount, previousSplit, previousMason
Object.assign(window, {
  worldReducedMotion:matchMedia('(prefers-reduced-motion: reduce)').matches,
  worldX:0,worldZ:0,worldTurn:0,worldRun:false,worldJump:false,worldReset:false,
  worldDX:0,worldDY:0,worldRevision:0,worldPaused:false,worldAction:'',worldReplay:0,worldPauseID:0,
})

function resize() {
  const scale = Math.min(devicePixelRatio,1.5,1600 / Math.max(innerWidth,innerHeight))
  canvas.width = Math.max(1, Math.round(innerWidth * scale))
  canvas.height = Math.max(1, Math.round(innerHeight * scale))
}
resize()
addEventListener('resize',resize)

function toast(text) {
  el('toast').textContent = text
  clearTimeout(timer)
  timer = setTimeout(()=>{ el('toast').textContent = '' },3800)
}
function report(status,message='') {
  if (parent!==window) parent.postMessage({type:'glowbom:pack',app:'world',status,message}, location.origin)
  if (status==='error' || status==='saved') toast(message)
}

function onChange(file,state,reviewing=false) {
  clearMovement()
  el('lookout').hidden = true
  el('guide-lookout').hidden = true
  previousCount = null
  const config = file.config
  canvas.dataset.hero = config.game.hero.model
  canvas.dataset.map = config.map ? 'custom' : 'san-francisco'
  canvas.setAttribute('aria-label',config.map
    ? 'Run in '+config.district+'. Move with WASD or arrows. Drag to look. Shift to run. Space to jump.'
    : originalLabel)
  el('guide-title').textContent = config.map ? 'Run in '+config.district : originalGuideTitle
  // Opening a short screen at Resume would scroll past the custom route.
  el('guide-title').autofocus = !!config.map
  el('resume').autofocus = !config.map
  for (const item of guide.querySelectorAll('[data-sf]')) item.hidden = !!config.map
  el('guide-map').hidden = !config.map
  el('guide-map').textContent = config.map
    ? 'Follow the arrow between '+config.landmarks[0]+' and '+config.landmarks[2]+'. Each new crossing takes you back the other way.'
    : ''
  window.worldAction = ''
  clearTimeout(timer)
  el('toast').textContent = ''
  configureSound(config.game.audio,state?.career?.crossing || 1)
  race.reset(config,reviewing)
  el('game-title').textContent = config.title
  el('district').textContent = config.district
  document.title = config.title
  document.body.dataset.weather = config.time
  delete canvas.dataset.rendered
  delete canvas.dataset.motion
  delete canvas.dataset.clip
  el('customize').disabled = reviewing
  const rgb = config.theme.accent.slice(1).match(/../g).map(s=>parseInt(s,16)/255)
  const luminance = rgb.reduce((sum,v,i)=>sum+[.2126,.7152,.0722][i]*(v<=.04045?v/12.92:((v+.055)/1.055)**2.4),0)
  document.documentElement.style.setProperty('--accent', luminance>.183 ? '#075f52' : config.theme.accent)
  const revision = ++window.worldRevision
  window.worldLoad = JSON.stringify({revision,config,state})
}
window.worldPenalty = (revision,name,seconds)=>{
  if (revision===window.worldRevision) toast(name+' · +'+seconds+' s')
}
window.worldUpdate = (revision,x,y,z,yaw,visited,count,goal,angle,grounded,guiding,stats,slowdown,bridgeLeg,offset,action,clip,view,viewing)=>{
  if (revision!==window.worldRevision) return
  const career = JSON.parse(stats)
  const free = !!career.destination
  const finished = !!career.result
  el('lookout').hidden = !view || finished
  if (view) {
    el('guide-lookout').hidden = false
    el('lookout').textContent = viewing ? 'Back to run' : 'View · '+view
  }
  el('return').hidden = finished
  document.body.dataset.weather = career.weather
  canvas.dataset.rendered = career.weather
  canvas.dataset.crossing = career.crossing
  canvas.dataset.course = free ? 'free' : career.course
  canvas.dataset.destination = career.destination
  el('customize').disabled = free || el('race-hud').classList.contains('race-preview')
  el('return').textContent = free ? 'Return to Fort Mason' : 'Return to start'
  canvas.dataset.position = [x,y,z].join(',')
  if (!canvas.dataset.ready) {
    el('loader').remove()
    canvas.dataset.ready = 'true'
  }
  if (finished) {
    clearTimeout(timer)
    el('toast').textContent = ''
  } else if (previousCount!==null) {
    if (career.split && !previousSplit) toast('Fort Point split · '+clock(career.split)+' · Keep running!')
    else if (career.mason && !previousMason) toast('Fort Mason split · '+clock(career.mason)+' · Keep running!')
    else if (count>previousCount) toast(count===career.markers ? 'All markers collected. Head for the finish!' : 'Gold marker collected.')
  }
  previousCount = count
  previousSplit = career.split
  previousMason = career.mason
  el('goal').textContent = goal
  el('score').hidden = free
  el('score').textContent = free ? '' : count+' / '+career.markers
  el('pointer').textContent = finished ? '✓' : '↑'
  el('pointer').style.transform = 'rotate('+(finished ? 0 : angle)+'rad)'
  if (!free && (grounded || finished)) library.remember({x,y,z,yaw,visited,guiding,career,slowdown,bridgeLeg,offset})
  canvas.dataset.motion = action || ''
  canvas.dataset.clip = clip || ''
  race.update(career,finished && !!action)
}

const stick = el('stick')
let padX = 0, padZ = 0, padPointer = null, drag = null
function move() {
  const k = (...codes)=>Number(codes.some(code=>keys.has(code)))
  window.worldX = padX + k('KeyD','ArrowRight') - k('KeyA','ArrowLeft')
  window.worldZ = padZ + k('KeyS','ArrowDown') - k('KeyW','ArrowUp')
  window.worldTurn = k('KeyQ')-k('KeyE')
  window.worldRun = !!k('ShiftLeft','ShiftRight') || Math.hypot(padX,padZ)>.88
}
function clearMovement() {
  keys.clear()
  padX = padZ = 0
  padPointer = drag = null
  window.worldJump = window.worldReset = false
  window.worldDX = window.worldDY = 0
  el('thumb').style.transform = ''
  move()
}
const configureSound = setupSound({clearMovement,mixer:createMixer(),toast})
const race = setupRace({clearMovement,toast,send(action,number=0) {
  clearMovement()
  previousCount = null
  clearTimeout(timer)
  el('toast').textContent = ''
  window.worldReplay = number
  window.worldAction = action
}})
function pauseForDialog() {
  const paused = document.hidden || race.paused() || !!document.querySelector('dialog[open]')
  if (paused && !window.worldPaused) {
    clearMovement()
    window.worldPauseID++
  }
  window.worldPaused = paused
}
new MutationObserver(pauseForDialog).observe(document.body,{attributes:true,attributeFilter:['open'],subtree:true})
document.addEventListener('visibilitychange',pauseForDialog)
el('lookout').onclick = ()=>{
  clearMovement()
  window.worldAction = 'view'
  canvas.focus({preventScroll:true})
}
const controls = ['KeyW','KeyA','KeyS','KeyD','ArrowUp','ArrowLeft','ArrowRight','ArrowDown',
  'KeyQ','KeyE','KeyR','ShiftLeft','ShiftRight','Space']
addEventListener('keydown',event=>{
  if (document.querySelector('dialog[open]') || event.metaKey || event.ctrlKey || event.altKey) return
  if (event.code==='KeyV' && !event.repeat && !el('lookout').hidden) el('lookout').click()
  if (!controls.includes(event.code) || (event.code==='Space' && event.target.closest('button'))) return
  event.preventDefault()
  if (event.repeat) return
  keys.add(event.code)
  if (event.code==='Space') window.worldJump = true
  if (event.code==='KeyR') window.worldReset = true
  move()
})
addEventListener('keyup',event=>{ keys.delete(event.code); move() })
addEventListener('blur',clearMovement)
document.addEventListener('visibilitychange',clearMovement)
canvas.addEventListener('pointerdown',e=>{
  if (drag || e.button!==0) return
  canvas.focus({preventScroll:true})
  canvas.setPointerCapture(e.pointerId)
  drag = e
})
canvas.addEventListener('pointermove',e=>{
  if (drag?.pointerId!==e.pointerId) return
  window.worldDX += e.clientX-drag.clientX
  window.worldDY += e.clientY-drag.clientY
  drag = e
})
canvas.addEventListener('lostpointercapture',()=>{drag=null})
function pad(e) {
  if (padPointer!==e.pointerId) return
  const box = stick.getBoundingClientRect()
  const dx = e.clientX-box.left-box.width/2, dz = e.clientY-box.top-box.height/2
  const d = Math.max(40,Math.hypot(dx,dz))
  padX = dx/d
  padZ = dz/d
  el('thumb').style.transform = 'translate('+padX*31+'px,'+padZ*31+'px)'
  move()
}
stick.onpointerdown = e=>{
  if (padPointer!==null) return
  padPointer = e.pointerId
  stick.setPointerCapture(padPointer)
  pad(e)
}
stick.onpointermove = pad
stick.onlostpointercapture = clearMovement
el('leap').onclick = ()=>{ window.worldJump = true }
el('help').onclick = ()=>{ clearMovement(); guide.showModal() }
el('return').onclick = ()=>{ window.worldReset = true }
guide.onclose = ()=>canvas.focus({preventScroll:true})
el('retry').onclick = ()=>location.reload()

async function start() {
  const [starter,example,schema] = await Promise.all(['starter','example','schema'].map(async name=>{
    const response = await fetch(name+'.json',{mode:'same-origin'})
    if (!response.ok) throw new Error('Unable to load the trail settings. Check the local files.')
    return response.json()
  }))
  library = setupWorld({starter,example,schema,onChange,report})
  el('customize').onclick = ()=>{ clearMovement(); library.open() }
  onChange(library.current(),library.snapshot())
  addEventListener('message',event=>{
    if (event.source!==parent || event.origin!==location.origin || event.data?.app!=='world') return
    if (event.data.type==='glowbom:ping') report('ready')
    if (event.data.type==='glowbom:preview') {
      try {
        if (guide.open) guide.close()
        if (el('sound').open) el('sound').close()
        if (race.paused()) throw new Error('Close the results or medal wall before importing a new world.')
        library.preview(JSON.parse(event.data.text))
      } catch (error) {
        report('error',error instanceof SyntaxError?'Choose a readable World setup.':error.message)
      }
    }
  })
  if (location.hash === '#drama') {
    const response = await fetch('drama.json',{mode:'same-origin'})
    if (response.ok) library.preview(await response.json())
    history.replaceState(null,'',location.pathname+location.search)
  } else if (location.hash === '#rain') {
    const rainy = structuredClone(starter)
    rainy.config.time = 'rain'
    library.preview(rainy)
    history.replaceState(null,'',location.pathname+location.search)
  }
  report('ready')
  const missing = Engine.getMissingFeatures({threads:false})
  if (missing.length) throw new Error('To play, open this page in a browser with '+missing.join(' and ')+'.')
  const engine = new Engine(window.worldEngine)
  await engine.startGame({canvas,persistentPaths:[],onProgress(current,total) {
    if (total>0 && el('bar')) el('bar').value = current/total
  }})
}
start().catch(error=>{
  if (!el('loader')) return toast('Reload to try playing again.')
  el('bar').hidden = true
  el('loading').textContent = error.message || 'Could not load World. Check your connection and try again.'
  el('retry').hidden = false
})
