import * as T from 'three'
import type { Action, Company } from '../company'
import { batch, bitmap, box, curve, glow, group, halo, lightMap, oval, round, shadow, solid, type XYZ } from './shapes'
import { awards } from './awards'
import { codeScreen } from './screen'

const midnight = 0x171730, slate = 0x32334f, walnut = 0x8b4c38, cream = 0xffe5bb
const sea = 0x45989a, brass = 0xf19542
const bookColors = [0x4859a8, 0xd56844, 0x3f9b9f, 0xf6b745, 0xb84866, 0x535593]
const pi = Math.PI

function wood(color: number) {
  const map = bitmap(1024, 512, ctx => {
    ctx.fillStyle = '#fff4e8'
    ctx.fillRect(0, 0, 1024, 512)
    for (let i = 0; i < 3600; i++) {
      ctx.strokeStyle = i % 2 ? '#61261916' : '#fff9fa40'
      ctx.lineWidth = Math.random() * 2
      const x = Math.random() * 1400 - 400, y = Math.random() * 512
      ctx.beginPath()
      ctx.moveTo(x, y)
      ctx.quadraticCurveTo(x + 220, y + Math.random() * 9, x + 410, y)
      ctx.stroke()
    }
  })
  return new T.MeshStandardMaterial({ color, map, roughness: .6 })
}

function plant(parent: T.Group, xyz: XYZ, size: number, pot: number) {
  const p = group(parent, ...xyz)
  p.scale.setScalar(size)
  round(p, pot, [0, .109, 0], .142, .218, .103)
  round(p, pot, [0, .211, 0], .154, .044)
  round(p, walnut, [0, .235, 0], .134, .008)
  for (let i = 0; i < 15; i++) {
    const angle = i * 2.399
    const height = .23 + .41 * (i / 15) + Math.sin(i * 16) * .055
    const reach = .35 - i * .017
    const leaf = group(p, 0, .23, 0, angle)
    curve(leaf, 0x25634b, [[0, 0, 0], [reach * .25, height * .46, 0], [reach * .7, height * .8, 0]], .008)
    const blade = oval(leaf, [0x239179, 0x4abd75, 0x19705e, 0x86be65][i % 4],
      [reach * .66, height * .77, 0], [.182, .037, .083])
    blade.rotation.z = .1 + .057 * i
    blade.rotation.x = Math.sin(i) * .47
  }
}

function books(parent: T.Group, xyz: XYZ, n: number) {
  for (let i = 0; i < n; i++) {
    const h = .21 + .065 * Math.sin(2.1 * i)
    const x = xyz[0] + i * .061
    box(parent, bookColors[i % bookColors.length], [x, xyz[1] + h / 2, xyz[2]], [.058, h, .17], .007)
    box(parent, cream, [x, xyz[1] + h * .74, xyz[2] + .086], [.046, .012, .002])
  }
}

function architecture(parent: T.Group, light: T.Texture) {
  const trim = 0x312239
  const plank = wood(0xac6652)
  for (let i = 0; i < 35; i++) box(parent, plank, [0, -.075, -1.64 + i * .25], [6.2, .15, .248], .004)
  box(parent, 0x453250, [-3.07, 1.8, 2.16], [.16, 3.6, 8.01])
  box(parent, 0x56384c, [-2.22, 1.8, -1.76], [1.7, 3.6, .16])
  box(parent, 0x573950, [0, .21, -1.76], [6.1, .42, .16])
  box(parent, trim, [0, .43, -1.72], [6.1, .12, .24])
  box(parent, trim, [0, 3.45, -1.72], [6.1, .3, .23])
  for (const x of [-1.39, -.62, .49]) {
    box(parent, trim, [x, 1.85, -1.73], [.079, 3.05, .13], .008)
    box(parent, walnut, [x + .041, 1.85, -1.733], [.012, 3.05, .13])
  }
  box(parent, 0x473149, [3.03, .21, 2.49], [.16, .42, 8.64])
  box(parent, trim, [3, .43, 2.49], [.24, .12, 8.64])
  for (const z of [-.53, 1.2, 2.94]) box(parent, trim, [3, 1.9, z], [.12, 3.08, .075])
  box(parent, trim, [3, 3.45, .95], [.21, .3, 5.5])
  // String lights strung across the corner glass.
  const cord = group(parent.parent!)
  const path = new T.CatmullRomCurve3([
    new T.Vector3(-1.5, 2.96, -1.57), new T.Vector3(-.57, 2.46, -1.56),
    new T.Vector3(.76, 2.82, -1.56), new T.Vector3(1.95, 2.69, -1.58),
    new T.Vector3(2.94, 3.08, -1.62), new T.Vector3(2.88, 2.76, -.13),
    new T.Vector3(2.89, 3.17, 1.18),
  ])
  solid(cord, new T.TubeGeometry(path, 96, .009, 6), midnight, [0, 0, 0])
  const bulb = glow(0xffe7a0)
  for (let i = 0; i < 27; i++) {
    const { x, y, z } = path.getPointAt(i / 27)
    round(cord, slate, [x, y - .034, z], .016, .069)
    oval(cord, bulb, [x, y - .083, z], [.036, .046, .036])
    halo(cord, light, 0xff9734, [x, y - .083, z], .32, .68)
  }
  batch(cord)
  cord.traverse(child => { child.castShadow = false })
  // A cork board, a low sideboard and two wood-framed prints on the return wall.
  const wall = group(parent, -2.97, 0, 1.42, pi / 2)
  box(wall, walnut, [0, 1.61, 0], [1.91, 1.13, .054], .025)
  box(wall, 0xc98a59, [0, 1.61, .03], [1.82, 1.04, .018])
  for (let i = 0; i < 11; i++) {
    const row = i < 6 ? .19 : -.19
    const note = group(wall, -.688 + i % 6 * .263, 1.61 + row + .06 * Math.sin(5 * i), .048)
    note.rotation.z = Math.sin(i * .82) * .138
    box(note, [0xffce58, cream, 0x6abdb3, 0xff8669][i % 4], [0, 0, 0], [.217, .232, .006])
    oval(note, 0xb03d41, [0, .094, .008], [.016, .016, .009])
    for (let line = 0; line < 3; line++)
      box(note, slate, [-.014, .049 - line * .041, .004], [.109 + .043 * Math.sin(i + line), .009, .001])
  }
  box(wall, 0x552e36, [0, .324, .253], [2.14, .641, .53], .035)
  for (let i = -1; i <= 1; i++) {
    box(wall, walnut, [i * .696, .324, .534], [.67, .56, .045], .012)
    box(wall, brass, [i * .696, .497, .556], [.19, .027, .038], .008)
  }
  books(wall, [-.72, .645, .299], 9)
  plant(wall, [.78, .647, .26], .77, sea)
  for (let i = 0; i < 2; i++) {
    const print = group(wall, -1.802 - i * 1.13, 1.49, .01)
    box(print, walnut, [0, 0, 0], [.927, 1.234, .062], .013)
    box(print, cream, [0, 0, .035], [.84, 1.15, .01])
    box(print, i ? 0x265678 : 0x5f417a, [0, 0, .042], [.742, 1.056, .005])
    round(print, i ? cream : brass, [.092, .182, .05], .17, .008).rotation.x = pi / 2
    for (let j = 0; j < 5; j++)
      box(print, [0xcd555c, 0x933159, 0x604166, 0x3c3561, slate][j], [0, -.063 - j * .097, .06 + .007 * j], [.742, .134, .006])
  }
  const cabinet = group(parent, -2.27, 0, -1.38)
  box(cabinet, 0x39283f, [0, 1.48, -.22], [1.41, 2.96, .1])
  for (const s of [-1, 1]) box(cabinet, walnut, [s * .681, 1.47, 0], [.055, 2.94, .48])
  for (let i = 0; i < 6; i++) box(cabinet, walnut, [0, .2 + i * .53, 0], [1.4, .053, .48])
  books(cabinet, [.18, 2.35, .064], 7)
  books(cabinet, [.03, .76, .06], 9)
  books(cabinet, [-.45, 1.82, .021], 5)
  for (const x of [-.32, .31]) box(cabinet, 0x3a405e, [x, .42, 0], [.58, .389, .42], .04)
  plant(cabinet, [.28, 1.82, .08], .68, cream)
  plant(cabinet, [-.44, 2.35, 0], .73, sea)
  for (const y of [.69, 1.75, 2.81]) box(cabinet, glow(0xffc684), [0, y, .13], [1.22, .018, .03])
  const rug = group(parent, 0, .011, .48)
  for (let i = 0; i < 4; i++) {
    box(rug, [0x322853, 0xe49773, 0x483578, 0x373867][i], [0, i * .002, 0], [3.45 - i * .14, .016, 2.66 - i * .14], .01)
  }
  shadow(parent, light, [0, .032, -.52], 4.6, 3.8)
  shadow(parent, light, [0, .034, 0], 1.61, 1.56)
}

function desk(parent: T.Scene, light: T.Texture) {
  const table = group(parent)
  box(table, wood(0xf0a364), [0, .733, -.84], [3.16, .094, 1.02], .018)
  box(table, walnut, [0, .669, -.84], [3.09, .048, .98], .013)
  for (const s of [-1, 1]) {
    box(table, 0x4a3342, [s * 1.25, .336, -.87], [.46, .635, .79], .027)
    for (let i = 0; i < 3; i++) {
      box(table, walnut, [s * 1.25, .15 + i * .198, -.455], [.439, .18, .047], .009)
      box(table, brass, [s * 1.25, .182 + i * .198, -.417], [.13, .022, .03], .009)
    }
  }
  // Main display, keyboard and mouse.
  const computer = group(parent)
  computer.userData.action = 'build'
  const display = group(computer, 0, .78, -1.12, -.12)
  box(display, slate, [0, .018, 0], [.43, .036, .265], .016)
  box(display, slate, [0, .22, -.038], [.109, .39, .056], .012)
  box(display, midnight, [0, .524, 0], [1.2, .663, .067], .03)
  const screen = codeScreen()
  solid(display, new T.PlaneGeometry(1.145, .605), screen.material, [0, .528, .035])
  box(display, glow(0x81edff), [.506, .208, .035], [.025, .005, .002])
  for (const [i, color] of [0xf98da0, 0xffca3d, 0x81e4dd].entries()) {
    const note = box(display, color, [-.502 + i * .116, .168 + i * .01, .042], [.102, .117, .007])
    note.rotation.z = Math.sin(i * 4) * .13
  }
  shadow(parent, light, [0, .781, -1.06], 1.72, .55)
  box(computer, 0x333450, [.058, .787, -.63], [1.1, .013, .504], .01)
  box(computer, midnight, [0, .81, -.57], [.59, .033, .197], .012)
  box(computer, glow(0x63c9fe), [0, .827, -.57], [.563, .004, .171])
  for (let j = 0; j < 5; j++) {
    for (let k = 0; k < 16; k++) {
      if (j === 4 && k > 4 && k < 11) continue
      const space = k === 4 && j === 4
      box(computer, k === 0 && j === 0 ? 0xfe7442 : j === 0 || k > 12 ? 0x848cac : 0xded4e9,
        [space ? -.017 : k * .035 - .262, .836, j * .034 - .638], [space ? .241 : .032, .019, .03], .003)
    }
  }
  oval(computer, cream, [.429, .82, -.547], [.054, .035, .078])
  box(computer, midnight, [.429, .852, -.573], [.009, .006, .023])
  batch(computer)
  // Articulated brass and enamel task lamp.
  const lamp = group(table, -1.29, .78, -1.105)
  round(lamp, midnight, [0, .034, 0], .124, .064, .172)
  round(lamp, brass, [0, .066, 0], .08, .014)
  const points: XYZ[] = [[0, .07, 0], [-.131, .516, 0], [.259, .903, 0]]
  for (const z of [-.026, .026]) curve(lamp, slate, points.map(([x,y]) => [x, y, z]), .018)
  for (const p of points) round(lamp, brass, p, .037, .094).rotation.x = pi / 2
  const head = group(lamp, .304, .824, 0)
  head.rotation.z = .48
  head.rotation.x = -.57
  round(head, midnight, [0, -.016, 0], .077, .192, .165)
  round(head, brass, [0, -.115, 0], .166, .013)
  round(head, glow(0xfff7c2), [0, -.123, 0], .155, .009)
  halo(head, light, 0xffad47, [0, -.235, .036], .81, .61)
  const lampLight = new T.PointLight(0xffa84a, 1.51, 1.8, 2)
  lampLight.position.set(0, -.245, 0)
  head.add(lampLight)
  // Notebook, pencil and steaming coffee.
  const journal = group(table, -1.22, .78, -.59, -.18)
  box(journal, sea, [0, .024, 0], [.381, .048, .304], .013)
  box(journal, cream, [0, .049, 0], [.368, .012, .29], .006)
  for (let i = 0; i < 7; i++) box(journal, 0xbe9073, [-.026, .056, -.106 + i * .032], [.225 - .06 * Math.sin(i), .002, .004])
  round(journal, 0xb94132, [.122, .069, .017], .013, .296).rotation.x = pi / 2
  const mug = group(table, -.716, .78, -.684)
  round(mug, 0xf3a63e, [0, .014, 0], .142, .024)
  round(mug, cream, [0, .124, 0], .107, .206, .098)
  round(mug, 0x451e21, [0, .228, 0], .093, .003)
  curve(mug, cream, [[-.083, .195, 0], [-.172, .163, 0], [-.17, .098, 0], [-.088, .062, 0]], .019)
  for (const x of [-.036, .036]) oval(mug, midnight, [x, .144, .096], [.011, .014, .005])
  curve(mug, midnight, [[-.019, .123, .103], [0, .112, .103], [.019, .123, .103]], .005)
  shadow(table, light, [-.716, .781, -.684], .58, .49)
  plant(table, [-.831, .78, -1.189], .645, 0x6c95ac)

  books(table, [.998, .78, -1.092], 8)
  batch(table)
  return screen
}

function equipment(parent: T.Scene, light: T.Texture) {
  const calls = group(parent, .785, .78, -.86, -.53)
  calls.userData.action = 'pitch'
  box(calls, midnight, [0, .015, 0], [.211, .03, .189], .014)
  const phone = group(calls, 0, .181, 0)
  phone.rotation.x = -.32
  box(phone, slate, [0, 0, 0], [.161, .339, .033], .016)
  box(phone, glow(0x315e93), [0, 0, .018], [.14, .304, .004])
  for (let i = 0; i < 3; i++) box(phone, glow(i % 2 ? 0x93dbff : 0x89ffd9), [i % 2 ? .015 : -.015, .081 - i * .059, .022], [.091, .037, .003])
  batch(calls)

  const rack = group(parent, 2.12, 0, -1.01, -.21)
  rack.userData.action = 'scale'
  box(rack, midnight, [0, .591, 0], [.65, 1.15, .57], .036)
  const lights: T.Mesh[] = []
  for (let row = 0; row < 8; row++) {
    const y = .123 + row * .13
    box(rack, slate, [0, y, .291], [.573, .118, .046], .012)
    for (let j = 0; j < 10; j++) box(rack, midnight, [-.238 + j * .031, y, .315], [.015, .069, .004])
    lights.push(box(rack, glow(0x55fabb), [.197, y, .319], [.1, .02, .007]))
  }
  plant(rack, [0, 1.17, .02], .58, 0xe87643)
  batch(rack)
  shadow(rack, light, [0, .014, 0], 1.6, 1.3)

  const laptop = group(parent, -2.16, 0, -.34, .71)
  laptop.userData.action = 'work'
  box(laptop, walnut, [0, .63, 0], [.964, .081, .71], .039)
  for (const x of [-.376, .376]) for (const z of [-.24, .24])
    round(laptop, walnut, [x, .301, z], .046, .602, .03)
  box(laptop, 0xa6a8bf, [0, .69, .039], [.642, .038, .42], .016)
  for (let j = 0; j < 5; j++) box(laptop, slate, [0, .712, -.108 + j * .046], [.556, .006, .038])
  const lid = group(laptop, 0, .897, -.226)
  lid.rotation.x = -.29
  box(lid, slate, [0, 0, 0], [.642, .409, .025], .012)
  box(lid, glow(0x6c79c9), [0, 0, .016], [.606, .359, .004])
  for (let i = 0; i < 4; i++) box(lid, glow(0xdadfff), [-.097, .103 - i * .052, .021], [.266 + .069 * Math.sin(i), .022, .004])
  box(lid, glow(0xffc272), [.177, .029, .021], [.156, .189, .004])
  batch(laptop)
  return lights
}

function lounge(parent: T.Group, light: T.Texture) {
  const sofa = group(parent, 2.33, 0, 1.216, -pi / 2)
  shadow(sofa, light, [0, .008, 0], 3.5, 1.9)
  for (const x of [-.92, .92]) for (const z of [-.285, .285])
    round(sofa, walnut, [x, .102, z], .064, .202, .046)
  box(sofa, 0x9d4946, [0, .291, 0], [2.25, .335, .89], .113)
  box(sofa, 0xad4e4c, [0, .582, -.363], [2.24, .769, .202], .079)
  for (const x of [-1, 1]) {
    box(sofa, 0xcf6353, [x, .465, .036], [.245, .526, .883], .086)
    box(sofa, 0xe37456, [x * .438, .488, .062], [.869, .16, .726], .076)
    box(sofa, 0xe37456, [x * .438, .753, -.226], [.869, .515, .219], .102).rotation.x = -.194
    const cushion = box(sofa, x > 0 ? sea : 0xffb543, [x * .652, .756, .033], [.439, .463, .18], .088)
    cushion.rotation.set(-.228, -x * .48, x * .25)
  }
  plant(parent, [2.52, 0, -.117], 1.91, 0x4b5b87)
  plant(parent, [-2.598, 0, .29], 1.09, 0xb34d45)
  plant(parent, [2.4, 0, 2.82], 1.9, cream)
  const coffee = group(parent, 1.01, 0, 1.63)
  round(coffee, walnut, [0, .21, 0], .15, .4, .257)
  round(coffee, 0xdf935a, [0, .432, 0], .456, .055)
  for (let i = 0; i < 3; i++)
    box(coffee, bookColors[i + 1], [.044, .484 + i * .05, -.054], [.26, .05, .353], .012).rotation.y = i * .24
}

export function createOffice(scene: T.Scene) {
  const soft = lightMap()
  const room = group(scene)
  architecture(room, soft)
  lounge(room, soft)
  batch(room)
  const screen = desk(scene, soft)
  const lights = equipment(scene, soft)

  const updateAwards = awards(scene)
  const fern = group(scene)
  plant(fern, [1.366, .78, -.598], .52, cream)
  batch(fern)
  const dust = new T.BufferGeometry()
  dust.setAttribute('position', new T.Float32BufferAttribute(
    Array.from({length: 300}, () => Math.random() * 4 - 2), 3))
  const motes = new T.Points(dust, new T.PointsMaterial({
    map: soft, size: .027, color: 0xffd998, transparent: true, depthWrite: false, opacity: .7, blending: T.AdditiveBlending,
  }))
  scene.add(motes)
  const steam = [0, 1, 2].map(() => halo(scene, soft, 0xffe6c6, [-.716, 1.01, -.684], .1, .16))
  function update(time: number, company?: Company) {
    screen.update(time, company)
    lights.forEach((led, i) => {
      const level = Math.round(Math.log((company?.capacity ?? 500) / 4) / Math.log(5))
      led.visible = i <= level && time * 1.6 % 8 < 7.85 - .05 * i
    })
    updateAwards(time, company)
    fern.visible = company?.status !== 'won'
    motes.position.set(Math.sin(time * .14) * .176, 1.36 + Math.sin(time * .2) * .182, -.5)
    motes.rotation.y = time * .05
    steam.forEach((s, i) => {
      const phase = (time * .45 + i / 3) % 1
      s.position.set(-.716 + Math.sin(10 * phase + i) * phase * .061, 1.024 + phase * .31, -.682)
      s.scale.set(.08 + phase * .05, .23, 1)
      s.material.opacity = .19 * (1 - phase)
    })
  }
  return update
}

export function pickedAction(scene: T.Scene, camera: T.Camera, ndc: T.Vector2) {
  const ray = new T.Raycaster()
  ray.setFromCamera(ndc, camera)
  for (const hit of ray.intersectObjects(scene.children, true)) {
    if (!(hit.object instanceof T.Mesh) || hit.object.material.transparent || !hit.object.visible) continue
    let obj: T.Object3D | null = hit.object
    while (obj) {
      if (obj.userData.action) return obj.userData.action as Action
      obj = obj.parent
    }
    break
  }
}
