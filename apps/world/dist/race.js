const byId = id => document.getElementById(id)
const weather = {day:'Day', sunset:'Sunset', rain:'Rainy Night'}
const rank = {gold:'Gold', silver:'Silver', bronze:'Bronze'}
const two = n => String(n).padStart(2,'0')
export function clock(seconds,live=false) {
  const ticks = Math.round(seconds*100)
  const fraction = live ? Math.floor(ticks/10)%10 : two(ticks%100)
  return Math.floor(ticks/6000)+':'+two(Math.floor(ticks/100)%60)+'.'+fraction
}

const kind = course => course.replace(/Back$/,'')
function distance(records,game) {
  const miles = Number(records.reduce((total,record)=>
    total+(game.routes[kind(record.course)]?.miles ?? game.miles),0).toFixed(2))
  return miles.toLocaleString('en-US')+(miles===1?' mile':' miles')
}

const trophy = `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round" aria-hidden="true">
  <path d="M8 11 3 2h6l3 6 3-6h6l-5 9"/><circle cx="12" cy="15.5" r="6.5"/>
  <path fill="currentColor" stroke="none" d="m12 11.4 1.2 2.6 2.9.4-2.1 2 .5 2.8-2.5-1.3-2.5 1.3.5-2.8-2.1-2 2.9-.4z"/>
</svg>`
// All markup is static. Imported names and saved results only enter text nodes.
const medal = custom => `<svg class="race-medal" viewBox="0 0 100 116" fill="none" aria-hidden="true">
  <path fill="#d84b32" d="M12 4h29l26 48H38z"/><path fill="#ffeabd" d="M19 4h6l25 48h-6z"/>
  <path fill="#1d807a" d="M88 4H59L33 52h29z"/><path fill="#fff2c9" d="M81 4h-6L50 52h6z"/>
  <rect x="34" y="28" width="32" height="16" rx="5" stroke="var(--rim)" stroke-width="4"/>
  <circle cx="50" cy="74" r="40" fill="var(--shadow)"/>
  <circle cx="50" cy="71" r="40" fill="var(--rim)" stroke="var(--shine)" stroke-width="2"/>
  <circle cx="50" cy="71" r="34" fill="var(--coin)" stroke="var(--shadow)" stroke-width="2"/>
  <path d="M17 71a33 33 0 0 1 61-18L27 94A33 33 0 0 1 17 71" fill="white" opacity=".25"/>
  <g stroke="var(--shadow)" stroke-linecap="round" stroke-width="2.5">
    ${custom
      ? '<path d="M25 84l15-22 9 12 11-16 15 26zm10-15 6 2 4-2m9-2 6 3 5-3"/>'
      : '<path d="M24 82h52M34 88V61m32 27V61M24 73l10-10q16 19 32 0l10 10"/><path d="M28 69v12m12-12v12m6-9v9m8-9v9m6-12v12m12-12v12" stroke-width="1.4"/>'}
  </g>
  <path d="m50 44 2.3 6 6.4.4-4.9 4.1 1.6 6.2-5.4-3.5-5.4 3.5 1.6-6.2-4.9-4.1 6.4-.4zM38 90q12 7 24 0-12 13-24 0" fill="var(--shadow)"/>
</svg>`

// Draw the headlands once for the results banner. Reuse the artwork when
// someone saves a postcard, without including the game canvas or private data.
function panorama(canvas,config) {
  canvas.width = 1200
  canvas.height = 540
  const c = canvas.getContext('2d')
  const sky = c.createLinearGradient(0,0,0,540)
  const colors = ['#123352','#296081','#f9ac7c','#fbd08f','#327888','#0e405c']
  colors.forEach((v,i)=>sky.addColorStop([0,.3,.57,.67,.68,1][i],v))
  c.fillStyle = sky
  c.fillRect(0,0,1200,540)
  c.fillStyle = '#fff1be'
  c.beginPath()
  c.arc(810,270,97,0,Math.PI*2)
  c.fill()
  function path(d,ink) {
    c.fillStyle = ink
    c.fill(new Path2D(d))
  }
  function stroke(d,ink,width) {
    c.lineWidth = width
    c.strokeStyle = ink
    c.stroke(new Path2D(d))
  }
  path('M0 330Q180 240 310 320T560 315Q640 290 800 340Q1050 285 1200 330V368H0Z','#ac7370')
  path('M0 360Q200 270 390 337T784 352Q1020 370 1200 325V369H0Z','#765a68')
  if (config.map) {
    // Draw the imported route, looking down on its bends from above. Use
    // its longest dimension for the width, even for north-south walks.
    const route = config.map.path.map(([x,,z])=>[x,z])
    const bounds = axis=>{
      const values = route.map(p=>p[axis])
      return [Math.min(...values),Math.max(...values)]
    }
    const [minX,maxX] = bounds(0), [minZ,maxZ] = bounds(1)
    const rotate = maxZ-minZ > maxX-minX
    const scale = Math.min(960/Math.max(maxX-minX,maxZ-minZ),280/(Math.min(maxX-minX,maxZ-minZ)||1))
    const points = route.map(([x,z])=>{
      const dx = (x-(minX+maxX)/2)*scale, dz = (z-(minZ+maxZ)/2)*scale
      return rotate ? [600-dz,300+dx] : [600+dx,300+dz]
    })
    path('M0 370Q180 258 310 348T645 361Q780 275 990 344Q1110 300 1200 374V540H0Z','#264559')
    path('M0 420Q180 386 320 435T840 418Q1070 356 1200 397V540H0Z','#0e2c43')
    const line = new Path2D()
    for (const [x,y] of points) line.lineTo(x,y)
    c.lineJoin = c.lineCap = 'round'
    for (const [width,ink] of [[25,'#123352'],[12,'#ffe296']]) {
      c.lineWidth = width
      c.strokeStyle = ink
      c.stroke(line)
    }
    for (const [x,y] of [points[0],points.at(-1)]) {
      c.beginPath()
      c.arc(x,y,21,0,Math.PI*2)
      c.fillStyle = '#fff8e5'
      c.fill()
      c.strokeStyle = '#123352'
      c.lineWidth = 10
      c.stroke()
    }
    return
  }
  c.fillStyle = '#435169'
  for (let i=0;i<36;i++) {
    const h = 15+8*Math.sin(2.1*i)+30*Math.exp(-((i-18)**2)/38)
    c.fillRect(185+9*i,366-h,10,h+3)
  }
  path('M315 351l6-65 7 65M348 356v-54q8-26 16 0v54Z','#435169')
  for (let i=0;i<88;i++) {
    c.fillStyle = i%3?'#ffdd974d':'#fdb482aa'
    c.fillRect(810+Math.sin(45*i)*(86+i),370+1.93*i,10+42*(i%7)/7,1+i%3)
  }
  const ink = '#8f322d'
  const pillar = (x,y,size)=>{
    c.save()
    c.translate(x,y)
    c.scale(size,size)
    path('M-61 360-45 2h14l-6 358zm122 0L45 2H31l6 358z',ink)
    for (const h of [9,66,130,198,277]) c.fillRect(-42,h,84,14)
    stroke('M-55 310-43 1M41 4l11 308','#ff9360',4)
    c.restore()
  }
  stroke('M-20 360Q275 358 544 242Q745 358 992 78Q1110 197 1220 218',ink,6)
  for (let x=0;x<1210;x+=18) {
    const t = x<544 ? (x+20)/564 : x<992 ? (x-544)/448 : (x-992)/228
    const y = x<544 ? 360-118*t*t : x<992 ? 242+232*t-396*t*t : 78+238*t-98*t*t
    stroke('M'+x+' '+y+'V'+(369-0.029*x),ink,2)
  }
  pillar(544,240,.41)
  pillar(992,75,1)
  path('M0 362 1200 326V353L0 373Z','#682533')
  stroke('M0 362 1200 326','#ff865e',7)
  path('M0 328Q176 312 354 386L420 424 0 454ZM1200 396L1140 403 1090 433 970 459 882 540H1200Z','#173c54')
  path('M0 384Q160 388 325 455T620 540H0ZM1200 458Q1060 443 916 540H1200Z','#0e2c43')
}

function downloadCard(art,config,title,records) {
  const card = document.createElement('canvas')
  card.width = card.height = 1200
  const c = card.getContext('2d')
  c.fillStyle = '#123352'
  c.fillRect(0,0,1200,1200)
  c.drawImage(art,0,330)
  c.fillStyle = '#0e2c43'
  c.fillRect(0,870,1200,330)
  c.textAlign = 'center'
  const print = (text,y,size,ink)=>{
    c.fillStyle = ink
    c.font = 'bold '+size+'px system-ui,sans-serif'
    c.fillText(text,600,y,1080)
  }
  print('G L O W B O M    /    W O R L D',121,34,'#ffda83')
  print(title.name,275,103,'#fff8e5')
  print(config.map ? config.district : 'Golden Gate Bridge  ·  San Francisco',358,43,'#fff8e5')
  print(distance(records.slice(0,title.crossings),config.game),1004,94,'#ffda83')
  print(title.crossings+(title.crossings===1?' crossing':' crossings')+' completed',1085,42,'#fff8e5')
  const link = document.createElement('a')
  link.href = card.toDataURL('image/png')
  link.download = 'Glowbom-World-'+title.crossings+'.png'
  link.click()
}

function choices(id,caption) {
  return `<div class="race-route" id="race-${id}-wrap" hidden>
    <label for="race-${id}">${caption}</label>
    <select id="race-${id}" aria-describedby="race-${id}-details"></select>
    <p id="race-${id}-details" aria-live="polite"></p>
  </div>`
}

function benefits(item) {
  if (!item) return ''
  return [
    item.speed && '+'+item.speed+' m/s speed',
    item.stamina && '+'+item.stamina+' s sprint',
    item.grip && '+'+Math.round(item.grip*100)+'% grip'
  ].filter(Boolean).join(' · ')
}

export function setupRace({send,clearMovement,toast}) {
  const template = document.createElement('template')
  template.innerHTML = `
    <aside id="race-hud" aria-label="Current run" hidden>
      <div class="race-clock"><span id="race-crossing"></span><b role="timer" id="race-time"></b></div>
      <div class="race-energy">
        <label for="race-stamina">Stamina</label>
        <meter id="race-stamina" min="0" max="1" value="1"></meter>
      </div>
      <button id="race-open" aria-haspopup="dialog">${trophy}<span>Medals</span></button>
    </aside>
    <dialog id="race-results" class="race-panel" aria-labelledby="race-title">
      <header class="race-banner">
        <canvas id="race-art" aria-hidden="true"></canvas>
        <div class="race-prize" aria-hidden="true"></div>
        <div class="race-heading">
          <span id="race-place"></span>
          <h2 id="race-title" tabindex="-1" autofocus></h2>
          <span id="race-award"></span>
        </div>
        <button class="race-close" id="race-view" aria-label="View trail" title="View trail">×</button>
        <div id="race-confetti" aria-hidden="true"></div>
      </header>
      <div class="race-body">
        <div class="race-stats">
          <div>Time<strong id="race-finish"></strong></div>
          <div><span id="race-pb">Best</span><strong id="race-best"></strong></div>
          <div>Points<strong id="race-earned"></strong></div>
        </div>
        <p id="race-overall"></p>
        <p id="race-split"></p>
        <button id="race-share" class="race-secondary">Download share card</button>
        <div class="race-balance"><span>Available points</span><strong id="race-balance"></strong></div>
        <div class="race-shop">
          <div role="status">
            <b id="race-item"></b>
            <div id="race-benefits"></div>
            <span id="race-needed"></span>
          </div>
          <button id="race-buy" class="race-secondary"></button>
        </div>
        ${choices('course','Next route')}
        <p id="race-next-info"></p>
        <p id="race-feedback" role="alert"></p>
      </div>
      <footer>
        <button id="race-medals" class="race-secondary">${trophy} Medals</button>
        <button id="race-next" class="race-primary">Next crossing</button>
      </footer>
    </dialog>
    <dialog id="race-wall" class="race-panel" aria-labelledby="race-wall-title">
      <header class="race-wall-top">
        <button class="race-close" id="race-back" aria-label="Close medal wall">×</button>
        <h2 id="race-wall-title" tabindex="-1" autofocus>Medal wall</h2>
        <p id="race-journey"></p>
        <strong id="race-current"></strong>
      </header>
      <div class="race-body">
        <p id="race-goal"></p>
        ${choices('route','Choose a route')}
        <button id="race-change" class="race-secondary" hidden>Start selected route</button>
        <p id="race-unlock"></p>
        <button id="race-explore" class="race-secondary" hidden>Free Run from Fort Mason</button>
        <div id="race-cards"></div>
        <p id="race-targets"></p>
        <p id="race-instructions"></p>
        <div id="race-records"></div>
      </div>
      <footer><button id="race-resume" class="race-primary">Back to trail</button></footer>
    </dialog>
    <dialog id="race-directions" class="race-panel" aria-labelledby="directions-title">
      <header class="race-wall-top">
        <button class="race-close" id="race-close-directions" aria-label="Close directions">×</button>
        <h2 id="directions-title" tabindex="-1" autofocus>Free Run</h2>
        <p>Your race stays paused. Choose a destination and follow the arrow, or steer on your own.</p>
      </header>
      <div class="race-body">
        <button class="race-secondary" data-place="view"></button>
        <button class="race-secondary" data-place="bay"></button>
        <button class="race-secondary" data-place="city"></button>
      </div>
      <footer><button id="race-end-free" class="race-primary">Resume timed run</button></footer>
    </dialog>
    <dialog id="race-discard" class="race-panel" aria-labelledby="race-ask">
      <div class="race-body">
        <h2 id="race-ask"></h2>
        <p>This ends the unfinished run. You keep your completed crossings, best times, points and upgrades.</p>
      </div>
      <footer><button class="race-secondary" id="race-cancel" autofocus>Cancel</button>
      <button class="race-primary" id="race-restart">End run and replay</button></footer>
    </dialog>`
  document.body.insertBefore(template.content, byId('loader'))
  const results = byId('race-results')
  const wall = byId('race-wall')
  const directions = byId('race-directions')
  const explore = byId('race-explore')
  const discard = byId('race-discard')
  const hud = byId('race-hud')
  const launcher = byId('race-open')
  const next = byId('race-next')
  const buy = byId('race-buy')
  const share = byId('race-share')
  const art = byId('race-art')
  const collection = byId('race-medals')
  const set = (id,value)=>{
    const element = byId('race-'+id)
    if (element.textContent!==String(value)) element.textContent = value
  }
  let world, game, data, reviewing, busy, celebration, paths
  let drawn = false
  let performing = false

  function banner() {
    if (!drawn) panorama(art,world)
    drawn = true
  }

  function reset(config,isPreview) {
    world = config
    game = config.game
    drawn = false
    performing = false
    results.querySelector('.race-prize').innerHTML = medal(!!config.map)
    const fort = config.map ? config.landmarks[0] : 'Fort Point'
    const view = config.landmarks[2]
    const street = game.routes.landmarks[2]
    const bay = game.routes.bayLandmarks[3]
    const hands = config.landmarks[0]
    for (const button of directions.querySelectorAll('[data-place]')) {
      button.textContent = config.map ? '' : {view,bay,city:street}[button.dataset.place]
    }
    paths = {bridge:[fort,view],bridgeBack:[view,fort],city:[fort,street],
      cityBack:[street,fort],full:[street,view],fullBack:[view,street],
      bay:[street,bay],bayBack:[bay,street],waterfront:[bay,hands],
      waterfrontBack:[hands,bay],both:[bay,view],bothBack:[view,bay]}
    reviewing = isPreview
    hud.classList.toggle('race-preview',!!isPreview)
    data = null
    hud.hidden = true
    clearTimeout(busy)
    busy = null
    for (const dialog of [discard,wall,results,directions]) dialog.close()
  }
  function show(dialog) {
    if (dialog===results) performing = false
    clearMovement()
    dialog.showModal()
    dialog.scrollTop = 0
  }
  function paused() { return results.open || wall.open || directions.open }
  function save(title) {
    try {
      banner()
      downloadCard(art,world,title,data.records)
    } catch {
      const alert = wall.open ? byId('race-instructions') : byId('race-feedback')
      alert.textContent = 'Could not create this card. Try again in another browser.'
    }
  }
  function shop() {
    const {points,owned,result} = data
    set('balance',points)
    const item = game.upgrades[owned]
    const bought = result.purchased
    const offer = !bought && item
    set('item',bought ? 'Equipped · '+bought : item ? item.name : 'All upgrades equipped')
    set('benefits',offer ? benefits(item) : bought ? benefits(game.upgrades[owned-1]) : '')
    const short = offer ? item.price-points : 0
    set('needed',short>0 ? short+(short===1?' more point needed.':' more points needed.') : '')
    buy.hidden = !offer
    buy.disabled = !offer || points<item.price
    if (offer) buy.textContent = 'Buy · '+item.price+(item.price===1?' pt':' pts')
  }
  function routeName(course) {
    if (world.map) return world.district
    return game.routes[kind(course)]?.name ?? 'Bridge'
  }
  function routeLabel(course) {
    return routeName(course)+' · '+paths[course].join(' → ')
  }
  function routePicker(id,selected) {
    const select = byId('race-'+id)
    const change = byId('race-change')
    const visible = data.allowed.length>2 && (id==='course' || !data.result)
    byId('race-'+id+'-wrap').hidden = !visible
    if (id==='route') change.hidden = !visible
    if (!visible) return
    select.replaceChildren(...data.allowed.map(key=>new Option(routeName(key)+' · '+paths[key][1],key)))
    select.value = selected
    const refresh = ()=>{
      const key = select.value
      const best = data.best[key]
      const first = !best && kind(key)!=='bridge' && game.routes.quietFirst
      const info = [distance([{course:key}],game), data.markerCounts[kind(key)]+' markers']
      if (first) info.push('No obstacles')
      if (best) info.push('Best '+clock(best))
      set(id+'-details',paths[key].join(' → ')+'\n'+info.join(' · '))
      if (id==='route') {
        change.disabled = key===data.course && !data.replay
        change.textContent = change.disabled ? 'Current route' : 'Start selected route'
      }
    }
    select.onchange = refresh
    refresh()
  }
  function finish() {
    const {crossing,finished,replay,result,nextWeather} = data
    banner()
    set('place',(replay?'Replay ':'Crossing ')+crossing+' · '+weather[data.weather])
    set('title',result.title || rank[result.medal]+' medal')
    set('award',result.title ? 'New title · '+rank[result.medal]+' medal' : replay ? 'Replay complete' : distance(data.records,game)+' completed')
    results.dataset.medal = result.medal
    set('finish',clock(result.time))
    const best = data.best[data.course]
    set('pb',result.improved && result.time===best ? 'New best' : 'Route best')
    set('overall',routeLabel(data.course))
    const splits = []
    if (data.mason) splits.push(['Fort Mason',data.mason])
    if (data.split) splits.push(['Fort Point',data.split])
    splits.sort((a,b)=>a[1]-b[1])
    const times = splits.map(([place,time])=>place+' split '+clock(time))
    if (times.length) times.push((times.length===1?'Second leg ':'Final leg ')+clock(result.time-splits.at(-1)[1]))
    set('split',times.join(' · '))
    set('best',clock(best))
    set('earned','+'+result.earned)
    set('feedback','')
    routePicker('course', data.suggested)
    const notice = (result.unlocked || []).map(key=>routeName(key)+' unlocked').join(' · ')
    set('next-info',(notice ? notice+' · ' : '')+'Crossing '+(finished+1)+' · '+weather[nextWeather])
    next.textContent = replay ? 'Continue journey' : 'Next crossing'
    celebration = result.celebrate && game.titles.find(t=>t.celebrate && t.crossings===finished)
    results.classList.toggle('celebration',!!celebration)
    share.hidden = !celebration
    const confetti = byId('race-confetti')
    confetti.replaceChildren()
    if (celebration && !matchMedia('(prefers-reduced-motion: reduce)').matches) {
      for (let i=0;i<42;i++) {
        const piece = document.createElement('i')
        piece.style.left = (i*67%100)+'%'
        piece.style.animationDelay = (i*37%100)/90+'s'
        confetti.append(piece)
      }
    }
    shop()
    if (!performing) show(results)
  }
  function startReplay(number) {
    send('replay',number)
    discard.close()
    wall.close()
    if (!results.open) byId('canvas').focus({preventScroll:true})
  }
  function requestReplay(number) {
    if (!data.result && data.time>0) {
      set('ask','Replay crossing '+number+'?')
      set('restart','End run and replay')
      byId('race-restart').onclick = ()=>startReplay(number)
      show(discard)
    } else startReplay(number)
  }
  function medals() {
    const {finished,points,title,records} = data
    set('journey',distance(records,game)+' · '+points+' points')
    set('current',title)
    const milestone = game.titles.find(t=>t.crossings>finished)
    set('goal',milestone ? milestone.name+' at '+milestone.crossings+(milestone.crossings===1?' crossing.':' crossings.') : '')
    routePicker('route',data.course)
    explore.hidden = !data.allowed.includes('both') || !!data.result
    const hints = []
    // Show the next step on each branch, even if the player mostly runs the bridge.
    const branches = world.map ? [] : [['city','full'],['bay','waterfront','both']]
    for (const branch of branches) {
      const key = branch.find(k=>!data.allowed.includes(k))
      if (!key) continue
      const gates = []
      const {unlock,name} = game.routes[key]
      if (finished<unlock) gates.push('finish '+unlock+' crossings')
      if (key==='full' && (!data.best.city || !data.best.cityBack)) gates.push('run '+routeName('city')+' both ways')
      if (key==='waterfront' || key==='both') {
        const prior = branch[branch.indexOf(key)-1]
        if (!data.best[prior] && !data.best[prior+'Back']) gates.push('complete '+routeName(prior)+' either way')
      }
      hints.push('To unlock '+name+', '+gates.join(' and ')+'.')
    }
    set('unlock',hints.join(' '))
    const cards = byId('race-cards')
    cards.replaceChildren()
    for (const t of game.titles) {
      if (!t.celebrate || t.crossings>finished) continue
      const link = document.createElement('button')
      link.className = 'race-secondary'
      link.textContent = 'Download '+t.name+' card'
      link.onclick = ()=>save(t)
      cards.append(link)
    }
    set('targets','Crossing '+data.crossing+' · '+routeLabel(data.course)+' · Gold '+clock(data.gold)+' · Silver '+clock(data.silver))
    set('instructions',finished ? 'Replay a crossing to improve your medal. Your journey stays at crossing '+(finished+1)+'.' : 'Finish your first crossing to earn a medal and save your best time here.')
    const list = byId('race-records')
    list.replaceChildren()
    records.forEach((record,index)=>{
      if (!record) return
      const card = document.createElement('button')
      card.className = 'race-record'
      card.dataset.medal = record.medal
      card.dataset.replay = index+1
      card.innerHTML = medal(!!world.map)+'<span><b></b><small></small></span><strong>Replay</strong>'
      card.querySelector('b').textContent = 'Crossing '+(index+1)+' · '+routeName(record.course)+' to '+paths[record.course][1]
      card.querySelector('small').textContent = rank[record.medal]+' · '+clock(record.time)
      card.onclick = ()=>requestReplay(index+1)
      list.append(card)
    })
    set('resume',results.open?'Back to results':'Back to trail')
    show(wall)
  }
  function act(command) {
    if (busy) return
    collection.disabled = next.disabled = buy.disabled = true
    set('feedback','')
    busy = setTimeout(()=>{
      busy = null
      shop()
      collection.disabled = next.disabled = false
      set('feedback','No response yet. Try again.')
    },4000)
    send(command)
  }
  function update(value,playing=false) {
    const initial = !data
    const prior = data?.result
    const previousPlace = data?.destination
    data = value
    if (!data || !game) return
    const {result,crossing,replay,time,energy} = data
    hud.hidden = false
    launcher.hidden = !!reviewing && !result
    set('crossing',data.destination?'Free Run':(replay?'Replay ':'Crossing ')+crossing)
    set('time',data.destination?'':clock(time,!result))
    byId('race-stamina').value = energy
    if (initial || !!result!==!!prior || previousPlace!==data.destination) {
      launcher.querySelector('span').textContent = data.destination ? 'Directions' : result ? 'Results' : 'Medals'
      launcher.title = data.destination ? 'Choose a destination or resume your run' : result ? 'Show crossing results' : 'Open medal wall'
      launcher.querySelector('svg').style.display = data.destination ? 'none' : ''
      for (const button of directions.querySelectorAll('[data-place]')) {
        button.setAttribute('aria-pressed',String(button.dataset.place===data.destination))
      }
    }
    if (!prior && !result) return
    if (!prior || !result || prior.purchased!==result.purchased) {
      clearTimeout(busy)
      busy = null
      collection.disabled = next.disabled = false
    }
    if (!result) {
      results.close()
      byId('canvas').focus({preventScroll:true})
    } else if (!prior) {
      // Let an optional finish motion play. Results is available immediately.
      performing = playing
      finish()
    } else if (performing && !playing) {
      show(results)
    } else if (prior.purchased!==result.purchased) {
      shop()
      if (results.open && !wall.open) next.focus({preventScroll:true})
    }
  }

  byId('race-change').onclick = ()=>{
    const key = byId('race-route').value
    const run = ()=>{
      send('course:'+key)
      discard.close()
      wall.close()
      byId('canvas').focus({preventScroll:true})
    }
    if (data.time>0) {
      set('ask','Start '+routeLabel(key)+'?')
      set('restart','End run and switch')
      byId('race-restart').onclick = run
      show(discard)
    } else run()
  }
  next.onclick = ()=>act('next:'+(byId('race-course-wrap').hidden ? data.suggested : byId('race-course').value))
  buy.onclick = ()=>act('buy')
  share.onclick = ()=>save(celebration)
  function navigate(action) {
    send(action)
    directions.close()
    wall.close()
    byId('canvas').focus({preventScroll:true})
  }
  explore.onclick = ()=>navigate('free:bay')
  for (const button of directions.querySelectorAll('[data-place]')) {
    button.onclick = ()=>navigate('free:'+button.dataset.place)
  }
  byId('race-close-directions').onclick = ()=>directions.close()
  byId('race-end-free').onclick = ()=>navigate('resume')
  launcher.onclick = ()=>data.destination ? show(directions) : data.result ? show(results) : medals()
  collection.onclick = medals
  byId('race-view').onclick = ()=>results.close()
  byId('race-back').onclick = byId('race-resume').onclick = ()=>wall.close()
  byId('race-cancel').onclick = ()=>discard.close()
  results.onclose = ()=>{
    if (data?.result && !wall.open && !results.open) {
      launcher.focus({preventScroll:true})
      toast('Open Results to start your next crossing.')
    }
  }
  return {reset,update,paused}
}

