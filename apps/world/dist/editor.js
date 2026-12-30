// The published World schema drives the numeric bounds, list sizes and options
// here and in the local remix helper. Only this app's schema is read.
const labels = {
  walkSpeed:'Walk speed', runSpeed:'Run speed', tiredSpeed:'Tired speed', stamina:'Stamina (s)',
  recovery:'Recovery rate', miles:'Bridge miles', gold:'Gold (s)', silver:'Silver (s)',
  finish:'Finish points', perSecond:'Bonus per second', minimum:'Time limit floor',
  extraEvery:'Crossings per extra character', maxCharacters:'Character limit',
  weather:'Weather', upgrades:'Upgrades', characters:'Characters', titles:'Titles',
  time:'Weather', grip:'Grip', speed:'Speed', price:'Price in points', name:'Name',
  type:'Kind', first:'First crossing', count:'How many', seconds:'Delay (s)', color:'Color',
  crossings:'Crossings', celebrate:'Show a celebration card', shorts:'Running shorts',
  backpack:'Backpack', shirt:'Running shirt', shoes:'Running shoes', shirtColor:'Shirt',
  shortsColor:'Shorts', shoeColor:'Shoes', capColor:'Cap', bandColor:'Wristband', sockColor:'Socks',
  bayLandmarks:'Bay landmarks', landmarks:'Landmarks', unlock:'Crossings to unlock',
  mode:'Playback', playlist:'Playlist', musicVolume:'Music volume (%)', effectsVolume:'Effects volume (%)',
  volume:'Volume (%)', clip:'Sound', pitch:'Pitch', audio:'Sound defaults', sources:'Music links',
  model:'Runner', accessory:'Accessory', height:'Height', width:'Width', headSize:'Head size',
  skinColor:'Skin', hairColor:'Hair', beard:'Beard', coatColor:'Body', accentColor:'Details',
  walkCadence:'Walk cadence', runCadence:'Run cadence', stride:'Stride length', armSwing:'Arm swing',
  lean:'Lean', bounce:'Bounce', idle:'Idle motion', tailSwing:'Tail swing', jumpTuck:'Jump tuck',
  landing:'Landing bend', jumpHeight:'Jump height', gravity:'Gravity (m/s²)', acceleration:'Speed up (s)',
  braking:'Stop (s)', turnSpeed:'Turn speed',
  motions:'Custom motions', clips:'Motion clips', frames:'Keyframes', pose:'Pose',
  trigger:'Play on', interval:'Pause (s)', avoidRepeat:'Avoid repeats in a row',
}
const choices = {
  human:'Human', cat:'Cat', dragon:'Dragon', robot:'Robot',
  auto:'Follow upgrades', backpack:'Backpack', scarf:'Scarf', none:'None',
  'https://audio.glowbom.com/apps/world/':'Stream from Glowbom',off:'Off',
  day:'Day',sunset:'Sunset',rain:'Rainy Night',bike:'Cyclist',tourists:'Tourists',photo:'Photo stop',gull:'Seagull',
  rotate:'In order', shuffle:'Shuffle', original:'Original', nylon:'Nylon', instrumental:'Instrumental',
  left:'Left step',right:'Right step',jump:'Jump',land:'Landing',gear:'Gear',marker:'Marker',medal:'Medal',title:'Title',
  split:'Split time',bronze:'Bronze',silver:'Silver',gold:'Gold',celebration:'Celebration',unlock:'Route unlock',
  run:'Running',walk:'Walking',idle:'Idle',finish:'Finish',
  fixed:'Fixed',random:'Random',sequence:'Sequence',
}
const routeOptions = [
  ['city','City','From Hopper’s Hands to California & Larkin.'],
  ['full','Full run','Finish City in both directions to unlock this run from California & Larkin to Battery Spencer.'],
  ['bay','City to Bay','From California & Larkin to the Bay Bridge.'],
  ['waterfront','Waterfront','Finish City to Bay in either direction to unlock the run from the Bay Bridge to Hopper’s Hands.'],
  ['both','Bridge to Bridge','Finish Waterfront in either direction to unlock the run from the Bay Bridge to Battery Spencer.'],
]

// Only resolve named definitions in the app's own schema. Imported setups are data.
const prepared = new WeakSet()
function prepareWorldSchema(schema) {
  if (prepared.has(schema)) return
  const game = schema.properties.config.properties.game.properties
  const audio = game.audio.properties
  const frame = game.motions.items.properties.clips.items.properties.frames.items
  for (const section of [audio.ambience,audio.effects,audio.sources,frame.properties.pose]) {
    for (const [key,rule] of Object.entries(section.properties)) {
      if (!rule.$ref) continue
      const name = rule.$ref.match(/^#\/\$defs\/(\w+)$/)?.[1]
      if (!name || !Object.hasOwn(schema.$defs,name)) throw new Error('Reload World to refresh its settings.')
      section.properties[key] = schema.$defs[name]
    }
  }
  prepared.add(schema)
}

function musicLink(value,rule) {
  if (typeof value!=='string' || value.length>rule.maxLength || /\s|%(?![a-f\d]{2})/i.test(value) ||
      !new RegExp(rule.pattern,'u').test(value)) return false
  try {
    const url = new URL(value)
    return url.protocol==='https:' && !url.username && !url.password && !url.search && !url.hash &&
      url.hostname.length<=253 && !/\.(local|internal|localhost|test|invalid)$/i.test(url.hostname)
  } catch { return false }
}

function check(value, rule, label, key) {
  if (rule.enum) {
    if (!rule.enum.includes(value)) throw new Error(label+' must be '+rule.enum.join(', ')+'.')
  } else if (Object.hasOwn(rule,'const')) {
    if (value!==rule.const) throw new Error('Choose a version 1 World setup.')
  } else if (rule.type==='object') {
    if (!value || typeof value!=='object' || Array.isArray(value) ||
        (rule.required||[]).some(key=>!Object.hasOwn(value,key)) ||
        Object.keys(value).some(key=>!Object.hasOwn(rule.properties,key)))
      throw new Error('Check '+label+' for missing or unsupported fields. Start with the World starter ZIP.')
    for (const [name,item] of Object.entries(value)) {
      const child = rule.properties[name]
      if (key==='sources') {
        if (!musicLink(item,child)) throw new Error('Use a direct public HTTPS audio link for '+choices[name]+', without sign-in details, query or fragment. Or leave it blank.')
      } else check(item,child,labels[name]||name,name)
    }
  } else if (rule.type==='array') {
    if (!Array.isArray(value) || value.length<rule.minItems || value.length>rule.maxItems)
      throw new Error(label+' needs '+(rule.minItems===rule.maxItems ? String(rule.minItems) : rule.minItems+' to '+rule.maxItems)+' entries.')
    value.forEach((item,i)=>check(item,rule.prefixItems?.[i] ?? rule.items,label+' '+(i+1)))
    if (rule.uniqueItems && new Set(value).size!==value.length)
      throw new Error('Choose each track only once in the playlist.')
  } else if (rule.type==='string') {
    if (typeof value!=='string' || !new RegExp(rule.pattern,'u').test(value) ||
        (rule.maxLength && ([...value].length>rule.maxLength || /[<>]|:\/\/|www\.|(?:javascript|data|mailto|https?|file):/i.test(value))))
      throw new Error(rule.maxLength ? 'Use plain names of 1 to 32 characters, without links, markup, leading spaces or line breaks.' : 'Use six-digit hex colors, like #046750.')
  } else if (rule.type==='boolean') {
    if (typeof value!=='boolean') throw new Error(label+' must be true or false.')
  } else if (!Number.isFinite(value) || (rule.type==='integer' && !Number.isInteger(value)) ||
      value<rule.minimum || value>rule.maximum) {
    throw new Error(label+' must be '+(rule.type==='integer'?'a whole number ':'')+'from '+rule.minimum+' to '+rule.maximum+'.')
  }
}

function checkMotions(motions) {
  if (new Set(motions.map(item=>item.trigger)).size!==motions.length)
    throw new Error('Use each motion trigger once. Group clips for the same action together.')
  for (const {clips} of motions) {
    for (const {name,frames} of clips) {
      if (frames[0].at!==0 || frames.at(-1).at!==1 || frames.some((frame,i)=>i && frame.at<=frames[i-1].at))
        throw new Error('Start '+name+' at 0 and end at 1. Give each frame a later time than the last.')
      const keys = Object.keys(frames[0].pose)
      if (!keys.length || frames.some(({pose})=>Object.keys(pose).length!==keys.length || keys.some(key=>!Object.hasOwn(pose,key))))
        throw new Error('Use the same joints in every pose for '+name+'. Include at least one joint.')
    }
  }
}

// The runner follows the nearest stretch of trail. Two stretches sharing
// the same ground position can skip a turn or leave a checkpoint behind.
function crosses(a,b,c,d) {
  for (const axis of [0,2]) {
    if (Math.max(a[axis],b[axis])<Math.min(c[axis],d[axis]) ||
        Math.max(c[axis],d[axis])<Math.min(a[axis],b[axis])) return false
  }
  const side = (p,q,r) => (q[0]-p[0])*(r[2]-p[2]) - (q[2]-p[2])*(r[0]-p[0])
  return side(a,b,c)*side(a,b,d)<=0 && side(c,d,a)*side(c,d,b)<=0
}

function checkMap({path,width,zones,props}) {
  let length = 0, headingX = 0, headingZ = 0
  for (let i=1;i<path.length;i++) {
    const a = path[i-1], b = path[i]
    const dx = b[0]-a[0], dy = b[1]-a[1], dz = b[2]-a[2]
    const span = Math.hypot(dx,dz)
    if (span<5) throw new Error('Space path points '+i+' and '+(i+1)+' at least 5 meters apart horizontally.')
    if (Math.abs(dy)>0.3*span) throw new Error('Reduce the slope between path points '+i+' and '+(i+1)+' to 30% or less.')
    if ((dx*headingX+dz*headingZ)/span < Math.cos(105*Math.PI/180)-1e-10)
      throw new Error('Smooth the turn at path point '+i+' to 105 degrees or less.')
    headingX = dx/span
    headingZ = dz/span
    length += Math.hypot(span,dy)
    for (let j=1;j<i-1;j++)
      if (crosses(a,b,path[j-1],path[j]))
        throw new Error('Path sections '+j+' and '+i+' intersect. Keep the trail open without loops or crossings.')
  }
  if (length<30 || length>3200) throw new Error('Use a path between 30 and 3,200 meters long.')
  if (zones[0].from!==0 || zones.some((zone,i)=>i && zone.from<=zones[i-1].from))
    throw new Error('Start the first zone at 0 and give each later zone a higher percentage.')
  let objects = 0
  for (const [i,item] of props.entries()) {
    if (Math.abs(item.offset)<width/2)
      throw new Error('Place object '+(i+1)+' at least '+(width/2)+' meters from the center of the path.')
    if ((item.end===undefined)!==(item.count===undefined) || item.end<=item.at)
      throw new Error('To repeat object '+(i+1)+', give it a count and an end percentage higher than its start.')
    objects += item.count ?? 1
  }
  if (objects>500) throw new Error('Use at most 500 objects including repeats.')
}

// Keep supplied values, including zero volume and a shorter playlist.
function fillMissing(data,defaults) {
  for (const [key,value] of Object.entries(defaults)) {
    if (!Object.hasOwn(data,key)) data[key] = structuredClone(value)
    else if (value && typeof value==='object' && !Array.isArray(value)) fillMissing(data[key],value)
  }
}

export function validateWorld(file,schema,defaults) {
  prepareWorldSchema(schema)
  check(file,schema,'World')
  const config = file.config
  if (config.map) checkMap(config.map)
  // A video remix can supply only the rules it changes, such as miles
  // and an empty character list. Validate every supplied field first.
  const g = config.game ??= {}
  fillMissing(g,defaults)
  checkMotions(g.motions)
  // Honor older local-only setups without turning on network access.
  if (g.audio.library==='local') g.audio.library = 'off'
  for (const [key,label] of routeOptions) {
    const route = g.routes[key]
    if (route.gold>=route.silver)
      throw new Error(label+' needs a faster time for gold than for silver.')
  }
  if (g.walkSpeed>g.tiredSpeed || g.tiredSpeed>g.runSpeed)
    throw new Error('Set tired speed between walk speed and run speed.')
  if (g.medals.gold>=g.medals.silver)
    throw new Error('Set a faster time for gold than for silver.')
  if (new Set(g.weather.map(w=>w.time)).size!==g.weather.length)
    throw new Error('Use each time of day only once in the weather cycle.')
  if (g.titles.some((title,i)=>i>0 && title.crossings<=g.titles[i-1].crossings))
    throw new Error('Put titles in order, with more crossings for each new title.')
  return file
}

function node(tag,parent,text) {
  const el = document.createElement(tag)
  if (text!==undefined) el.textContent = text
  parent.append(el)
  return el
}
function button(parent,text,action) {
  const el = node('button',parent,text)
  el.type = 'button'
  el.onclick = action
  return el
}
function group(root,heading,help) {
  const details = node('details',root)
  node('summary',details,heading)
  if (help) node('p',details,help)
  return details
}
function grid(parent) {
  const el = node('div',parent)
  el.className = 'ws-grid'
  return el
}

function field(parent,data,key,rule,path,caption=labels[key]) {
  const label = node('label',parent,caption)
  const input = node(rule.enum?'select':'input',label)
  input.name = path+'.'+key
  if (rule.enum) {
    for (const option of rule.enum) input.add(new Option(choices[option],option))
  } else if (rule.type==='boolean') {
    input.type = 'checkbox'
    input.checked = data[key] ?? rule.default
    label.className = 'ws-check'
    label.prepend(input)
  } else if (rule.type==='string') {
    input.type = rule.maxLength?'text':'color'
  } else {
    input.type = 'number'
    input.min = rule.minimum
    input.max = rule.maximum
    input.step = rule.type==='integer' ? '1' : 'any'
  }
  if (input.type!=='checkbox') {
    input.value = data[key] ?? rule.default
    input.required = true
  }
  input.oninput = () => {
    if (input.type==='checkbox') data[key] = input.checked
    else if (input.type==='number') data[key] = input.valueAsNumber
    else data[key] = input.value
  }
  return input
}

function appearance(parent,look,rule,path) {
  const section = group(parent,'Outfit changes','Choose the pieces and colors this upgrade changes. Leave the others as they are.')
  const pieces = grid(section)
  const colors = grid(section)
  for (const [key,option] of Object.entries(rule.properties)) {
    if (option.type==='boolean') {
      const select = node('select',node('label',pieces,labels[key]))
      select.name = path+'.'+key
      for (const [value,text] of [['','Keep'],['true','Wear'],['false','Remove']])
        select.add(new Option(text,value))
      select.value = String(look[key]??'')
      select.oninput = () => {
        if (select.value==='') delete look[key]
        else look[key] = select.value==='true'
      }
    } else {
      const cell = node('div',colors)
      const label = node('label',cell,labels[key]+' color')
      label.className = 'ws-check'
      const toggle = document.createElement('input')
      toggle.type = 'checkbox'
      label.prepend(toggle)
      toggle.checked = Object.hasOwn(look,key)
      const input = node('input',cell)
      input.name = path+'.'+key
      input.type = 'color'
      input.setAttribute('aria-label',labels[key]+' color')
      input.value = look[key]??'#046750'
      input.disabled = !toggle.checked
      toggle.oninput = () => {
        input.disabled = !toggle.checked
        if (toggle.checked) look[key] = input.value
        else delete look[key]
      }
      input.oninput = () => { look[key] = input.value }
    }
  }
}

function newItem(key,items,defaults) {
  switch (key) {
    case 'weather': return structuredClone(defaults.weather.find(w=>!items.some(item=>item.time===w.time)))
    case 'upgrades': return {name:'New upgrade',price:100,speed:0.25,stamina:0,grip:0,look:{}}
    case 'characters': return {type:'gull',name:'Seagull',color:'#faf9ff',first:4,count:1,seconds:1}
    case 'titles': return {name:'New title',crossings:(items.at(-1)?.crossings||0)+1,celebrate:false}
  }
}

// Each card edits a private draft. Reordering and removing rows never touch a
// saved setup. The player decides whether to keep the draft after preview.
function listSection(parent,key,items,rule,defaults,help,singular) {
  const section = group(parent,labels[key],help)
  const cards = node('div',section)
  const add = button(section,'Add '+singular,()=>{
    items.push(newItem(key,items,defaults))
    redraw(items.length-1)
  })
  const summary = section.querySelector('summary')
  const changed = () => section.dispatchEvent(new Event('input',{bubbles:true}))
  function redraw(open=-1) {
    cards.replaceChildren()
    summary.textContent = labels[key]+' ('+items.length+')'
    add.hidden = items.length>=rule.maxItems
    for (const [i,item] of items.entries()) {
      const card = group(cards,'')
      card.className = 'ws-item'
      const caption = card.querySelector('summary')
      const fields = grid(card)
      const path = 'game.'+key+'.'+i
      for (const [name,option] of Object.entries(rule.items.properties)) {
        if (name==='look') appearance(card,item.look,option,path+'.look')
        else field(fields,item,name,option,path)
      }
      function update() {
        const suffix = key==='upgrades' ? item.price+' points' : key==='titles' ?
          item.crossings+' crossings' : key==='characters' ? 'From crossing '+item.first : item.speed+'× speed'
        caption.textContent = (i+1)+'. '+(key==='weather'?choices[item.time]:item.name||'Untitled')
        node('span',caption,suffix)
      }
      update()
      card.oninput = update
      const actions = node('div',card)
      actions.className = 'ws-row ws-item-actions'
      const move = to => {
        items.splice(to,0,items.splice(i,1)[0])
        redraw(to)
      }
      if (i>0) button(actions,'Move up',()=>move(i-1))
      if (i+1<items.length) button(actions,'Move down',()=>move(i+1))
      if (items.length>rule.minItems) button(actions,'Remove '+singular,()=>{
        items.splice(i,1)
        redraw(Math.min(i,items.length-1))
        if (!items.length) add.focus()
      })
      card.open = open===i
    }
    if (open>=0) cards.children[open].querySelector('summary').focus()
    changed()
  }
  redraw()
  return redraw
}

function routeSettings(root,routes,shape) {
  const section = group(root,'Routes','Run either way. Each finish counts as one crossing. Some routes also require finishing another route.')
  field(section,routes,'quietFirst',shape.quietFirst,'game.routes','Keep the first run in each direction free of obstacles on all routes below')
  for (const [key,title,help] of routeOptions) {
    const box = node('fieldset',section)
    node('legend',box,title)
    node('p',box,help)
    const fields = grid(box)
    const names = {name:'Route name',unlock:'Crossings to unlock',miles:'Miles',gold:'Gold (s)',silver:'Silver (s)'}
    for (const [name,label] of Object.entries(names))
      field(fields,routes[key],name,shape[key].properties[name],'game.routes.'+key,label)
  }
  for (const [key,title,places] of [
    ['landmarks','City landmarks',['Waterfront','Steps','Hilltop']],
    ['bayLandmarks','Bay landmarks',['Park','Pier','Ferry Building','Bay Bridge']],
  ]) {
    const landmarks = node('fieldset',section)
    node('legend',landmarks,title)
    const fields = grid(landmarks)
    for (const [i,label] of places.entries())
      field(fields,routes[key],i,shape[key].items,'game.routes.'+key,label)
  }
}

function playlistFields(parent,tracks,rule) {
  const box = node('fieldset',parent)
  node('legend',box,'Playlist')
  node('p',box,'Play this list in order or shuffle it. To swap tracks, pick one from another slot. Choose None to remove a track.')
  const fields = grid(box)
  const slots = []
  function refresh() {
    slots.forEach((select,i)=>{
      select.value = tracks[i] || ''
      select.disabled = i>tracks.length
      for (const option of select.options) option.disabled = i>=tracks.length && tracks.includes(option.value)
    })
  }
  for (let i=0;i<rule.maxItems;i++) {
    const select = node('select',node('label',fields,'Track '+(i+1)))
    select.name = 'game.audio.playlist.'+i
    if (i>=rule.minItems) select.add(new Option('None',''))
    for (const track of rule.items.enum) select.add(new Option(choices[track],track))
    select.oninput = () => {
      const value = select.value
      if (!value) tracks.splice(i,1)
      else {
        const previous = tracks.indexOf(value)
        if (previous>=0) tracks[previous] = tracks[i]
        tracks[i] = value
      }
      refresh()
    }
    slots.push(select)
  }
  refresh()
}

function audioSettings(root,audio,shape) {
  const section = group(root,'Sound defaults','Your saved listening choices take priority. To hear this mix, open Sound and choose Use setup defaults.')
  section.className = 'ws-audio'
  const levels = grid(section)
  field(levels,audio,'mode',shape.mode,'game.audio','Music mode')
  for (const key of ['musicVolume','effectsVolume']) field(levels,audio,key,shape[key],'game.audio')
  playlistFields(section,audio.playlist,shape.playlist)
  const library = {...shape.library,enum:shape.library.enum.filter(value=>value!=='local')}
  field(section,audio,'library',library,'game.audio','Built-in audio')
  node('p',section,'Music, weather and effects stream from audio.glowbom.com. If the connection drops, you can keep running without sound.')

  const links = group(section,'Music links','Optional. Use direct public HTTPS links to audio files up to 20 MiB. The host must allow browser access (CORS). Leave out private links, redirects and query strings.')
  node('p',links,'Only use tracks you can share. Links go into exports and copied instructions. Players choose whether to allow linked music in Sound. The Godot editor skips custom links.')
  for (const track of Object.keys(shape.sources.properties)) {
    const input = node('input',node('label',links,choices[track]+' link'))
    input.name = 'game.audio.sources.'+track
    input.inputMode = 'url'
    input.autocomplete = 'off'
    input.spellcheck = false
    input.placeholder = 'Use built-in audio setting'
    input.value = audio.sources[track] || ''
    input.oninput = () => {
      if (input.value) audio.sources[track] = input.value
      else delete audio.sources[track]
    }
  }

  node('p',section,'Set any volume to 0 to turn it off. Pitch ranges from 0.5 to 2. Use 1 for the original sound.')
  for (const [title,groupName,keys] of [
    ['Ambience','ambience',['day','sunset','rain']],
    ['Movement','effects',['left','right','jump','land']],
    ['Encounters','effects',['bike','tourists','photo','gull']],
    ['Gear and markers','effects',['gear','marker','split']],
    ['Medals and milestones','effects',['bronze','silver','gold','title','celebration','unlock']],
  ]) {
    const sounds = group(section,title)
    for (const key of keys) {
      const box = node('fieldset',sounds)
      node('legend',box,choices[key])
      const fields = grid(box)
      const options = shape[groupName].properties[key].properties
      for (const [name,rule] of Object.entries(options))
        field(fields,audio[groupName][key],name,rule,'game.audio.'+groupName+'.'+key)
    }
  }
}

function runnerSettings(root,game,shape) {
  const runner = group(root,'Runner','Choose your hero. Follow upgrades lets gear change as you earn it. A fixed accessory overrides the backpack.')
  const animation = group(root,'Animation','Cadence controls how often you step. Change stride and poses here without changing your race speed. A landing bend of 0 keeps the original landing.')
  const movement = group(root,'Jump and movement','Jump height and turn speed use the original value at 1. Gravity changes time in the air. Set the seconds to reach full speed or stop. Use 0 for instant response.')
  const inputs = {}
  function fields(parent,section,keys,heading) {
    const box = heading ? node('fieldset',parent) : parent
    if (heading) node('legend',box,heading)
    const row = grid(box)
    for (const key of keys) {
      const option = shape[section].properties[key]
      const input = field(row,game[section],key,option,'game.'+section)
      inputs[key] = input
      if (option.type==='number') {
        const bounds = node('small',input.parentElement,option.minimum+' to '+option.maximum)
        bounds.id = 'ws-range-'+key
        input.setAttribute('aria-describedby',bounds.id)
      }
    }
  }
  fields(runner,'hero',['model','accessory'])
  fields(runner,'hero',['height','width','headSize'],'Proportions')
  fields(runner,'hero',['skinColor','hairColor','beard','coatColor','accentColor'],'Appearance')
  fields(animation,'animation',['walkCadence','runCadence','stride','armSwing','lean','bounce','idle','tailSwing'])
  fields(animation,'animation',['jumpTuck','landing'],'Jump and landing')
  fields(movement,'movement',['jumpHeight','gravity','turnSpeed','acceleration','braking'])
  const swing = inputs.armSwing.parentElement.firstChild
  let tailSwing = game.animation.tailSwing
  inputs.tailSwing.addEventListener('input',()=>{
    if (inputs.tailSwing.validity.valid) tailSwing = game.animation.tailSwing
  })
  function syncModel() {
    const human = inputs.model.value==='human'
    const animal = ['cat','dragon'].includes(inputs.model.value)
    for (const key of ['skinColor','hairColor','beard']) inputs[key].parentElement.hidden = !human
    inputs.coatColor.parentElement.hidden = human
    inputs.accentColor.parentElement.hidden = human && inputs.accessory.value!=='scarf'
    swing.textContent = animal ? 'Front leg swing' : labels.armSwing
    if (!animal && !inputs.tailSwing.validity.valid) {
      inputs.tailSwing.value = game.animation.tailSwing = tailSwing
    }
    inputs.tailSwing.parentElement.hidden = !animal
  }
  inputs.model.onchange = inputs.accessory.onchange = syncModel
  syncModel()
}

function motionSettings(root,game,rule) {
  const section = group(root,labels.motions,'Choose Try gestures above to preview jump poses on this route. To make your own, open Customize with an agent below and send the instructions with a video.')
  section.className = 'ws-motions'
  const help = node('p',section)
  const model = root.querySelector('[name="game.hero.model"]')
  const groups = node('div',section)
  const advanced = group(section,'Edit motion data','Edit the list of motions and keyframes. Enter [] to restore the original movements.')
  const raw = node('textarea',node('label',advanced,'Custom motions (JSON)'))
  raw.name = 'game.motions'
  raw.spellcheck = false
  raw.rows = 8
  const error = node('p',advanced)
  error.id = 'ws-motions-error'
  error.setAttribute('role','alert')
  raw.setAttribute('aria-describedby',error.id)

  function explain() {
    if (window.worldReducedMotion) {
      help.textContent = 'Reduce Motion is on. You can edit motions, but the runner will skip them during play.'
    } else if (['cat','dragon'].includes(model.value)) {
      help.textContent = 'Choose Human or Robot under Runner to play custom motions. Animals keep their own movements.'
    } else if (!game.motions.length) help.textContent = 'This runner uses the original movements.'
    else help.textContent = game.motions.length>1 ? 'To swap actions, select one from another group.' : ''
  }
  model.addEventListener('change',explain)

  const shape = rule.items.properties
  function draw() {
    explain()
    groups.replaceChildren()
    const rows = game.motions.map((item,i)=>{
      const box = node('fieldset',groups)
      const legend = node('legend',box)
      const summary = node('p',box)
      const fields = grid(box)
      const path = 'game.motions.'+i
      const trigger = field(fields,item,'trigger',shape.trigger,path)
      const mode = field(fields,item,'mode',shape.mode,path)
      const repeat = field(fields,item,'avoidRepeat',shape.avoidRepeat,path)
      const fixed = node('select',node('label',fields,'Motion'))
      fixed.name = path+'.clip'
      const interval = field(fields,item,'interval',shape.interval,path)
      const hint = node('p',box)
      const show = (input,visible)=>{input.parentElement.hidden = input.disabled = !visible}
      function refresh() {
        trigger.value = item.trigger
        legend.textContent = choices[item.trigger]
        const loop = ['walk','run','idle'].includes(item.trigger)
        show(repeat,item.mode==='random' && item.clips.length>1)
        show(fixed,item.mode==='fixed' && item.clips.length>1)
        show(interval,loop)
        if (!loop) interval.value = item.interval ?? shape.interval.default
        hint.textContent = loop ? 'Use 0 to loop or set a pause of up to 120 seconds between motions.' :
          item.trigger==='jump' ? 'Each motion fits the time in the air.' : ''
      }
      function list() {
        summary.textContent = item.clips.map(clip=>clip.name).join(' · ')
        fixed.replaceChildren()
        item.clips.forEach((clip,j)=>fixed.add(new Option(clip.name,String(j))))
      }
      fixed.oninput = () => {
        // Fixed playback uses the first clip. Keep all other clips for later.
        item.clips.unshift(...item.clips.splice(fixed.selectedIndex,1))
        list()
      }
      trigger.oninput = () => {
        const other = game.motions.find(group=>group.trigger===trigger.value)
        if (other) other.trigger = item.trigger
        item.trigger = trigger.value
        rows.forEach(update=>update())
      }
      mode.addEventListener('input',refresh)
      interval.oninput = () => {
        if (interval.validity.valid) item.interval = interval.valueAsNumber
      }
      list()
      refresh()
      return refresh
    })
  }

  // The form and the JSON editor share one draft. Never overwrite a partial
  // JSON edit with values from the last valid controls.
  const sync = () => {raw.value = JSON.stringify(game.motions,null,2)}
  groups.oninput = sync
  raw.oninput = () => {
    let message = ''
    try {
      const motions = JSON.parse(raw.value)
      check(motions,rule,labels.motions)
      checkMotions(motions)
      game.motions = motions
      draw()
    } catch (e) {
      message = e instanceof SyntaxError ? 'Check the JSON for custom motions.' : e.message
      for (const box of groups.children) box.disabled = true
    }
    raw.setCustomValidity(message)
    raw.setAttribute('aria-invalid',String(!!message))
    error.textContent = message
  }
  draw()
  sync()
}

export function editGame(root,game,rule,defaults,map) {
  root.replaceChildren()
  const shape = rule.properties
  runnerSettings(root,game,shape)
  motionSettings(root,game,shape.motions)
  if (!map) routeSettings(root,game.routes,shape.routes.properties)
  audioSettings(root,game.audio,shape.audio.properties)
  const pace = group(root,'Pace and stamina','Speeds are in meters per second. Recovery sets how many seconds of stamina return each second you walk.')
  const speeds = grid(pace)
  for (const key of ['walkSpeed','runSpeed','tiredSpeed','stamina','recovery','miles'])
    field(speeds,game,key,shape[key],'game',map && key==='miles' ? 'Miles per run' : labels[key])
  const scope = map ? 'These medal times apply in both directions.' : 'These medal times apply to the bridge. Edit the others in Routes.'
  const rewards = group(root,'Medals and points',scope+' Every finish earns points, with a bonus for each second under that route’s silver time.')
  for (const key of ['medals','points']) {
    const fields = grid(rewards)
    for (const [name,option] of Object.entries(shape[key].properties))
      field(fields,game[key],name,option,'game.'+key)
  }
  const harder = group(root,'Difficulty','Each crossing lowers both medal times. A floor of 0.74 keeps them at or above 74% of their starting values. Set the character limit to 0 for a quiet route.')
  const limits = grid(harder)
  for (const [name,option] of Object.entries(shape.difficulty.properties))
    field(limits,game.difficulty,name,option,'game.difficulty',name==='seconds'?'Seconds off per crossing':labels[name])
  const weather = listSection(root,'weather',game.weather,shape.weather,defaults,
    'The first run starts at your chosen time of day if it appears here. Otherwise it starts with the first entry. The cycle repeats in order. Speed is a multiplier. Grip ranges from 0 to 1.','weather')
  listSection(root,'upgrades',game.upgrades,shape.upgrades,defaults,
    'Set each price in points and the amounts it adds to speed, stamina and grip. Choose outfit changes inside each upgrade.','upgrade')
  listSection(root,'characters',game.characters,shape.characters,defaults,
    'Choose who appears, when they first show up and how many seconds each encounter costs. You can use the same kind more than once.','character')
  listSection(root,'titles',game.titles,shape.titles,defaults,
    'List titles in order from the fewest crossings to the most. Turn on the celebration card for special milestones.','title')
  return time => {
    if (!game.weather.some(item=>item.time===time) && game.weather.length<shape.weather.maxItems) {
      game.weather.push(structuredClone(defaults.weather.find(item=>item.time===time)))
      weather()
    }
  }
}
