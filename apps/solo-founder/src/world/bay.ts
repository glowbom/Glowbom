import * as THREE from 'three'

// The skyline is painted once. Coordinates below are in a 1,000-unit-high
// view with overscan for the camera, including the narrow portrait crop.
const left = -980, top = -400, width = 4096, height = 1792
const right = left + width, bottom = top + height
const sunX = 1280, sunY = 238, shore = 420

function paintBay() {
  const canvas = document.createElement('canvas')
  canvas.width = width
  canvas.height = height
  const ctx = canvas.getContext('2d', { alpha: false })!
  ctx.translate(-left, -top)
  let seed = 8635
  const random = () => ((seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0) / 4294967296)
  const range = (a: number, b: number) => a + random() * (b - a)

  type Paint = CanvasGradient | string
  function fill(color: Paint, x: number, y: number, w: number, h: number) {
    ctx.fillStyle = color
    ctx.fillRect(x, y, w, h)
  }
  function line(color: Paint, size: number, ...xy: number[]) {
    ctx.beginPath()
    for (let i = 0; i < xy.length; i += 2) ctx.lineTo(xy[i], xy[i + 1])
    ctx.strokeStyle = color
    ctx.lineWidth = size
    ctx.stroke()
  }
  function vertical(y1: number, y2: number, ...colors: string[]) {
    const gradient = ctx.createLinearGradient(0, y1, 0, y2)
    colors.forEach((color, i) => gradient.addColorStop(i / (colors.length - 1), color))
    return gradient
  }
  function glow(x: number, y: number, size: number, color: string) {
    const halo = ctx.createRadialGradient(x, y, 0, x, y, size)
    halo.addColorStop(0, color)
    halo.addColorStop(1, color.slice(0, 7) + '00')
    fill(halo, x - size, y - size, 2 * size, 2 * size)
  }
  function bulb(x: number, y: number, size: number, color = '#ff903b') {
    glow(x, y, size * 4.5, color + 'ae')
    fill('#fffbd1', x - size / 2, y - size / 2, size, size)
  }

  // Long banks of clouds with fine lit edges and wisps blown off the tops.
  function cloud(x: number, y: number, w: number, h: number, color: string) {
    const shade = vertical(y - h, y, color, color + 'df', '#ff8d80be')
    const puffs = Array.from({ length: 21 }, () => ({
      t: random(), r: range(.035, .125), size: range(.11, 1)
    }))
    for (let i = 0; i < w; i++) {
      const t = i / w
      let depth = 0
      for (const puff of puffs) {
        const d = (t - puff.t) / puff.r
        if (Math.abs(d) < 1) depth = Math.max(depth, puff.size * Math.sqrt(1 - d * d))
      }
      const fade = Math.sin(t * Math.PI) ** .5
      const dy = y + (.5 - t) * h * .25 + fade * h * .028 * (Math.sin(i / 33) + .5 * Math.sin(i / 9))
      const topY = dy - h * fade * (.12 + depth + .015 * Math.sin(i / 6) + .007 * random())
      fill(shade, x + i, topY, 1, dy - topY)
      fill('#ffba81ad', x + i, dy, 1, fade * 2)
      if (h > 30) {
        const light = 1 - Math.min(1, Math.abs(x + i - sunX) / 580)
        fill('#ffb8757b', x + i, topY, 1, light * 4)
        const band = Math.sin(i * .008) + Math.sin(i * .035) * .5
        fill('#ff97a129', x + i, Math.max(topY, dy - h * (.22 + .12 * band)), 1, h * .12)
      }
    }
    for (let i = 0; i < w / 7; i++) {
      const t = random()
      const dy = y + (.5 - t) * h * .25 + h * range(-.23, .21)
      ctx.fillStyle = random() < .45 ? '#ffbf8c7a' : '#ec7c8682'
      ctx.beginPath()
      ctx.ellipse(x + t * w, dy, range(6, w / 8), range(.2, 1.3), -.028, 0, Math.PI * 2)
      ctx.fill()
    }
  }

  fill(vertical(top, shore, '#172346', '#273168', '#4f519a', '#7765b5', '#d888ad', '#ff986d', '#ffde84'),
    left, top, width, shore - top)
  for (let i = 0; i < 380; i++) {
    const y = range(-320, 130)
    const x = range(left, right)
    fill('#fff1e373', x, y, 1.5, 1.5)
  }
  for (let i = 0; i < 50; i++) {
    const y = range(-200, 335)
    const x = range(left, right)
    cloud(Math.floor(x), y, range(80, 420), range(2, 20), y < 125 ? '#9263a8' : '#ef758a')
  }
  cloud(-820, 181, 970, 157, '#433973')
  cloud(50, 213, 490, 39, '#b36393')
  cloud(225, 122, 855, 108, '#604890')
  cloud(535, 175, 518, 47, '#95538f')
  cloud(795, 237, 369, 32, '#ed6682')
  cloud(1370, 174, 598, 76, '#ab5598')
  cloud(1515, 92, 829, 159, '#514187')
  cloud(2055, 270, 919, 96, '#984c86')

  // Successive ridgelines flatten and lose contrast in the sunset haze.
  for (const [i, color] of ['#f29786', '#c9738a', '#925489', '#664679'].entries()) {
    const ridge = vertical(300, shore, color, color, '#ffa481')
    for (let x = left; x < right; x++) {
      const t = x + i * 753
      const y = 332 + i * 22 + 13 * Math.cos(t / 152) + 9 * Math.sin(t / 71)
        + 5 * Math.sin(t / 19) + 2 * Math.sin(t / 8) + range(-1, 1)
      fill(ridge, x, y, 1, shore - y)
    }
  }
  for (let i = 0; i < 1250; i++) {
    const x = range(left, right), y = range(401, 420)
    fill('#774275b3', x, y, range(3, 13), shore - y)
    fill('#ffd78c', x, y + 3, 2, 1)
  }
  ctx.globalCompositeOperation = 'screen'
  glow(sunX, sunY, 615, '#ff7b26d9')
  glow(sunX, sunY, 271, '#ffaa27f2')
  glow(sunX, sunY, 150, '#ffd550')
  ctx.globalCompositeOperation = 'source-over'
  ctx.beginPath()
  ctx.arc(sunX, sunY, 53, 0, Math.PI * 2)
  ctx.fillStyle = '#ffffde'
  ctx.fill()
  for (let i = 0; i < 28; i++) {
    fill('#ffcb7769', range(1080, 1470), range(272, 340), range(32, 157), range(.4, 3))
  }

  // Reflected sky, streaks of wind, and the sun path on the bay.
  fill(vertical(shore, 960, '#fa9f91', '#826399', '#4a4c86', '#283969', '#171f44'), left, shore, width, bottom)
  for (let i = 0; i < 10000; i++) {
    const x = range(left, right)
    const y = shore + 560 * random() ** 2
    fill(i % 2 ? '#ffe8bb24' : '#492f721f', x, y, range(2, 49), range(.5, 2))
  }
  ctx.save()
  ctx.beginPath()
  ctx.rect(left, shore, width, 500)
  ctx.clip()
  glow(sunX, shore, 415, '#ffc4589f')
  ctx.restore()
  for (let i = 0; i < 2000; i++) {
    const y = shore + 412 * random() ** 2
    const x = sunX + (random() + random() + random() - 1.5) * (103 + .28 * (y - shore))
    ctx.globalAlpha = range(.15, .95) * (1 - (y - shore) / 412)
    fill('#fff9bd', x, y, range(1, 39), range(1, 3))
  }
  ctx.globalAlpha = 1
  for (const [x, y] of [[1441, 538], [997, 602], [1710, 575], [1212, 490], [1747, 635]]) {
    line('#ffc99791', 1, x - 44, y + 3, x, y, x - 35, y + 10)
    fill('#544272', x - 12, y - 4, 17, 5)
    fill('#ffe2b5', x - 10, y - 7, 9, 4)
    bulb(x - 4, y - 7, 1.5)
  }

  // Two rows of suspension cables meet paired steel towers. Converging
  // trusses, light strings and deck edges share the same vanishing point.
  const span = 448, west = 1096, east = west + span
  const road = (x: number) => 436 + (x - west) * .087
  const scale = (x: number) => .55 + (x - west) * .45 / span
  const cableY = (x: number) => {
    const t = (x - west) / span
    return road(x) - scale(x) * 315 + (t > 0 && t < 1
      ? 736 * t * (1 - t)
      : 295 * scale(x) * (1 - Math.max(0, 1 - Math.max(-t * 1.85, t - 1)) ** 2))
  }
  const steel = '#453767'
  for (const side of [-1, 1]) {
    for (let x = 893; x < east + span; x += 10 * scale(x)) {
      const s = scale(x), offset = side * s * 25
      line('#724267b0', .9 * s, x + offset, cableY(x), x + offset, road(x) + side * 6 * s)
    }
    for (let x = 890; x < east + span; x += 3) {
      const s = scale(x), offset = side * s * 25
      line(steel, 3.4 * s, x + offset, cableY(x), x + offset + 3.4, cableY(x + 3))
    }
    for (let x = 895; x < east + span; x += 11 * scale(x)) {
      const s = scale(x)
      bulb(x + side * s * 25, cableY(x), 3.5 * s)
    }
  }
  for (const center of [west, east]) {
    const s = scale(center)
    ctx.save()
    ctx.translate(center, road(center))
    ctx.scale(s, s)
    for (const x of [-25, 25]) {
      fill(steel, x - 6, -321, 12, 457)
      fill('#fc946b', x - (center < sunX ? -2 : 6), -321, 4, 457)
      fill('#272956', x - 8, -311, 3, 444)
      bulb(x, -322, 4.2, '#ff350c')
    }
    for (let y = -310; y < 76; y += 61) {
      line(steel, 7, -25, y, 25, y)
      line('#fc9269', 1.5, -25, y - 4, 25, y - 4)
      line(steel, 4.5, -22, y, 22, y + 61, 22, y, -22, y + 61)
      line('#ffc18e', 1, -22, y - 1, 22, y + 60)
    }
    fill('#312e61', -42, 130, 84, 17)
    fill('#ed916e', -42, 130, 84, 3)
    for (let x = -39; x < 40; x += 10) bulb(x, 132, 2.6)
    for (let i = 0; i < 123; i++) {
      fill(i % 5 ? '#2e256034' : '#ffa67782', range(-44, 30), range(147, 285), range(7, 36), 2)
    }
    ctx.restore()
  }
  for (let x = 893; x < east + span; x++) {
    const s = scale(x)
    fill('#f48860', x, road(x) - 9 * s, 1, 18 * s)
    fill(steel, x, road(x) + 9 * s, 1, 7 * s)
    fill(steel, x, road(x) + 31 * s, 1, 5 * s)
  }
  for (let x = 894; x < east + span; x += 21 * scale(x)) {
    const s = scale(x), y = road(x)
    line(steel, 3 * s, x, y + 33 * s, x + 10 * s, y + 12 * s, x + 22 * s, y + 36 * s)
    bulb(x, y - 9 * s, 3 * s)
    bulb(x + 7 * s, y + 8 * s, 3 * s)
  }
  for (let i = 0; i < 130; i++) {
    const x = range(907, east + span), s = scale(x)
    fill(i % 2 ? '#fff9a8' : '#d0434e', x, road(x) + (i % 2 ? -4 : 2) * s, range(3, 12) * s, s * 3)
  }
  ctx.globalCompositeOperation = 'screen'
  glow(sunX, 345, 234, '#ffb85254')
  ctx.globalCompositeOperation = 'source-over'

  // Buildings deepen towards the camera, with one side catching the sunset.
  function building(x: number, y: number, w: number, base: number, shade: string, pitch: number) {
    const side = w * (.27 + .13 * Math.sin(x))
    const front = x > sunX ? x + side : x
    const face = x > sunX ? x : x + w - side
    fill(shade, x, y, w, base - y)
    fill(vertical(y, base, '#e8868a37', '#2f305920', '#181c4a36'), x, y, w, base - y)
    fill(vertical(y, base, '#ffb378c1', '#ca557186', '#69387736'), face, y, side, base - y)
    fill(shade, x + w / 4, y - w * .12, w / 2, w * .13)
    if (random() < .22) {
      const mast = range(.21, .59) * w
      line(shade, pitch / 4, x + w / 3, y - mast, x + w / 3, y)
      bulb(x + w / 3, y - mast, pitch * .25, '#ff3f46')
    }
    const strips = random() < .33
    for (let v = y + pitch * .65; v < Math.min(base, y + 650); v += pitch) {
      const lit = random() < .17
      for (let u = front + pitch / 2; u < front + w - side - pitch * .55; u += pitch * .89) {
        const color = random() < (lit ? .76 : .17) ? random() < .46 ? '#ffb76b' : '#ffeaac' : '#efd9ff32'
        fill(color, u, v, pitch * (strips ? .78 : .46), pitch * (strips ? .21 : .48))
      }
      fill('#3e254c69', face, v, side, pitch * (strips ? .15 : .32))
    }
    fill('#ffbe9466', x, y, w, 1.5)
  }
  const hues = ['#895582', '#644879', '#4a407a', '#343568', '#232d58', '#161f42']
  for (const [layer, shade] of hues.entries()) {
    const base = 512 + layer * 99, pitch = 3 + layer * 1.7
    for (let x = left; x < right;) {
      const w = range(4.5, 10) * pitch
      const distance = Math.abs(x - sunX)
      const y = base - range(30, 110 + 41 * layer) - Math.sin(x / 44) * 42 - Math.min(115, Math.max(0, distance - 335) * .29)
      if (distance >= 305 - layer * 59 && (layer > 1 || x < sunX || distance > 533)) {
        building(x, y, w, layer === 5 ? bottom : base + 120, shade, pitch)
      }
      x += w + range(-4, 4)
    }
    if (layer === 1) {
      building(896, 394, 62, 626, shade, 4)
      building(880, 427, 42, 646, shade, 4)
      // Transamerica Pyramid and its two short wings.
      const x = 827
      building(x - 37, 327, 74, 687, shade, 5)
      for (let y = 165; y < 674; y += 1) {
        const half = (y - 165) * .142
        fill('#544072', x - half, y, 2 * half, 1)
        fill('#f38a6d', x + half * .12, y, half * .88, 1)
        if (y > 240 && y % 5 < 2) fill('#ffd289bf', x - half, y, 2 * half, 1)
      }
      bulb(x, 165, 2.5)
      ctx.globalCompositeOperation = 'screen'
      glow(925, 411, 476, '#f36d764e')
      ctx.globalCompositeOperation = 'source-over'
    }
  }
  return canvas
}

// Draw the view through the glass at the far plane. The fragment pass keeps
// the sunlight and pinpricks of window light alive as the office gets dark.
export function createBay(scene: THREE.Scene) {
  const texture = new THREE.CanvasTexture(paintBay())
  const uniforms = {
    art: { value: texture },
    crop: { value: new THREE.Vector4() },
    time: { value: 0 },
    night: { value: 0 },
  }
  const material = new THREE.ShaderMaterial({
    uniforms, depthWrite: false, toneMapped: false,
    vertexShader: `
      varying vec2 pos;
      uniform vec4 crop;
      void main() {
        pos = crop.xy + vec2(uv.x, 1. - uv.y) * crop.zw;
        gl_Position = vec4(position.xy, 1., 1.);
      }`,
    fragmentShader: `
      varying vec2 pos;
      uniform sampler2D art;
      uniform float time, night;
      void main() {
        vec2 st = (pos - vec2(${left}., ${top}.)) / vec2(${width}., ${height}.);
        st.y = 1. - st.y;
        vec3 c = texture2D(art, st, .75).rgb;
        float pulse = .86 + .14 * sin(pos.x * .09 + pos.y * .8 + time * 1.8);
        c += smoothstep(410., 494., pos.y) * smoothstep(.79, 1., c.g) * (pulse - .84);

        if (night > .001) {
          vec3 dusk = c * vec3(.16, .27, .58) + c.b * vec3(.02, .06, .08);
          // Isolate the tiny highlights from the broad glow of the horizon.
          vec3 local = texture2D(art, st, 3.25).rgb;
          float hot = dot(c - local, vec3(1.35, 1.8, 0.));
          float lights = smoothstep(.16, .65, hot) * smoothstep(.37, .68, c.r);
          lights *= mix(smoothstep(.61, .88, c.g), 1., smoothstep(360., 470., pos.y));
          dusk += vec3(.90, .61, .20) * lights * pulse;

          float moon = length(pos - vec2(${sunX}., ${sunY}.));
          dusk += vec3(.11, .18, .23) * exp(-.01 * moon);
          dusk = mix(dusk, vec3(.92, .97, 1.), 1. - smoothstep(51., 54., moon));
          if (pos.y < 264.) {
            vec2 cell = pos / 33.;
            float h = fract(sin(dot(floor(cell), vec2(71.639, 19.353))) * 4223.);
            vec2 star = (fract(cell) - .12 - .76 * vec2(h, fract(h * 27.))) * 33.;
            float twinkle = .58 + .28 * sin(h * 170. + time);
            float fade = (1. - smoothstep(120., 264., pos.y)) * smoothstep(76., 169., moon);
            dusk += twinkle * fade * smoothstep(.35, .75, h) / (1. + dot(star, star));
          }
          c = mix(c, dusk, night);
        }

        // Headlights heading into the city.
        float deck = 436. + (pos.x - 1096.) * .087;
        float offset = mod(pos.x + 63. * time, 123.) - 62.;
        float traffic = smoothstep(965., 1010., pos.x) * (1. - smoothstep(1885., 1930., pos.x));
        vec2 car = vec2(.52 * offset, pos.y - deck + 2.);
        c += traffic * vec3(.95, .81, .51) / (2. + .22 * dot(car, car));
        gl_FragColor = sRGBTransferEOTF(vec4(c, 1.));
        #include <colorspace_fragment>
      }`
  })
  const sky = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), material)
  sky.frustumCulled = false
  sky.raycast = () => {}
  // Draw last among opaque objects so the room masks most sky pixels.
  sky.renderOrder = 1000
  scene.add(sky)

  return {
    update(time: number, aspect: number, pan: number, tilt: number, night: number) {
      const viewWidth = Math.min(aspect * 1000, 3000)
      const viewHeight = viewWidth / aspect
      const x = sunX - viewWidth * .72 + Math.tanh(pan) * 970
      const y = sunY - viewHeight * .238 - Math.tanh(tilt * 3) * 388
      uniforms.crop.value.set(THREE.MathUtils.clamp(x, left, right - viewWidth), y, viewWidth, viewHeight)
      uniforms.time.value = time
      uniforms.night.value = night
    },
    dispose() {
      scene.remove(sky)
      sky.geometry.dispose()
      material.dispose()
      texture.dispose()
    }
  }
}
