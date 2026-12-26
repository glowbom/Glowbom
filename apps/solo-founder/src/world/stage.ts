import * as T from 'three'
import { createBay } from './bay'
import { createFounder } from './founder'
import { createOffice, pickedAction } from './office'
import type { XYZ } from './shapes'
import type { Action, Company } from '../company'

export type Shot = 'title' | 'story' | 'won' | 'lost' | 'office' | 'desk' | 'side' | Action
export interface View {
  shot: Shot
  company?: Company
  reduced: boolean
  interactive: boolean
  onPick: (action: Action) => void
}

const shots: Record<Shot, [XYZ, XYZ, number]> = {
  title: [[-2.52, 1.98, 1.36], [-.45, 1.49, -.5], 40],
  desk: [[-1.84, 1.92, 1.83], [-.04, 1.18, -.43], 44],
  office: [[-1.12, 3.09, 3.56], [.01, .81, -.26], 46],
  side: [[2.69, 1.93, .12], [0, 1.04, -.4], 50],
  build: [[-1.68, 1.93, 1.26], [-.12, 1.26, -.68], 40],
  pitch: [[1.97, 1.76, -.969], [.04, 1.248, -.29], 45],
  story: [[1.935, 1.58, -.992], [.04, 1.303, -.29], 39],
  won: [[1.31, 1.69, 1.84], [.573, 1.252, -.482], 44],
  lost: [[-1.75, 1.56, .888], [-.17, 1.255, -.375], 41],
  scale: [[-.24, 1.78, 1.56], [1.55, .89, -.92], 41],
  work: [[-.72, 1.94, 1.49], [-1.63, .93, -.47], 44],
}
const { damp, clamp } = T.MathUtils
const amber = new T.Color(0xffb16a), blue = new T.Color(0x99bcff)

export function createStage(canvas: HTMLCanvasElement, getView: () => View) {
  const renderer = new T.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' })
  renderer.shadowMap.enabled = true
  renderer.shadowMap.type = T.PCFSoftShadowMap
  renderer.shadowMap.autoUpdate = false
  const scene = new T.Scene()
  const bay = createBay(scene)
  const founder = createFounder()
  scene.add(founder.group)
  const office = createOffice(scene)
  const ambient = new T.HemisphereLight(0xffedf8, 0xb492ff, 1.24)
  const sun = new T.DirectionalLight(amber, 4.2)
  sun.position.set(4.45, 3.7, -4.35)
  sun.castShadow = true
  sun.shadow.mapSize.set(1536, 1536)
  Object.assign(sun.shadow.camera, { left: -3, right: 3, top: 3, bottom: -3, near: .1, far: 14 })
  sun.shadow.normalBias = .009
  sun.shadow.bias = -.00016
  const fill = new T.DirectionalLight(0x9b9cfc, .72)
  fill.position.set(-2, 4, 2)
  const glow = new T.PointLight(0x6dcaff, 1.36, 1.74)
  glow.position.set(-.33, 1.26, -.814)
  const bounce = new T.PointLight(0xff8742, 3.1, 3.9)
  bounce.position.set(1.55, 1.87, -.42)
  scene.add(ambient, sun, glow, bounce, fill)

  const camera = new T.PerspectiveCamera(40, 1, .035, 40)
  const orbit = new T.Spherical()
  const aim = new T.Vector3(), goal = new T.Vector3(), target = new T.Vector3()
  let lastShot: Shot | undefined, yaw = 0, pitch = 0, zoom = 0, shift = 0, night = 0
  let grab: { x: number, y: number, turned: boolean } | undefined
  let width = 0, height = 0, previous = 0, time = 0, shadowTime = -1
  let previousView: View | undefined, dirty = true
  const point = new T.Vector2()
  function pick(e: PointerEvent) {
    point.set(e.clientX / width * 2 - 1, 1 - e.clientY / height * 2)
    return pickedAction(scene, camera, point)
  }
  canvas.onpointerdown = e => {
    if (e.button !== 0) return
    grab = { x: e.clientX, y: e.clientY, turned: false }
    canvas.setPointerCapture(e.pointerId)
  }
  canvas.onpointermove = e => {
    if (!grab) {
      canvas.style.cursor = getView().interactive && pick(e) ? 'pointer' : 'grab'
      return
    }
    const dx = e.clientX - grab.x, dy = e.clientY - grab.y
    if (!grab.turned && Math.hypot(dx, dy) < 4) return
    grab = { x: e.clientX, y: e.clientY, turned: true }
    canvas.style.cursor = 'grabbing'
    const title = getView().shot === 'title'
    yaw = clamp(yaw - dx / width * 2.5, title ? -.36 : -.8, title ? .58 : .91)
    pitch = clamp(pitch + dy / height * 1.5, -.17, .64)
    dirty = true
  }
  canvas.onpointerup = e => {
    if (grab && !grab.turned && getView().interactive) {
      const action = pick(e)
      if (action) getView().onPick(action)
    }
    canvas.style.cursor = 'grab'
    grab = undefined
  }
  canvas.onpointercancel = () => { grab = undefined }
  function reset() { yaw = pitch = zoom = 0; dirty = true }
  canvas.ondblclick = reset
  canvas.onwheel = e => {
    if (e.ctrlKey) return
    zoom = clamp(zoom + e.deltaY * .00055, -.27, .16)
    dirty = true
  }

  function render(now: number) {
    const view = getView()
    const { company, shot, reduced } = view
    if (document.hidden) return
    const resized = canvas.clientWidth !== width || canvas.clientHeight !== height
    if (resized) {
      width = Math.max(1, canvas.clientWidth)
      height = Math.max(1, canvas.clientHeight)
      renderer.setPixelRatio(Math.min(window.devicePixelRatio, 1.75, Math.sqrt(3_000_000 / (width * height))))
      renderer.setSize(width, height, false)
      camera.aspect = width / height
    }
    if (view === previousView && !resized && !dirty && (reduced || now - previous < 1000 / 60 - .6)) return
    const dt = Math.min(.08, (now - previous) / 1000)
    if (!reduced) time += dt
    previous = now
    const snap = reduced || !previousView
    if (lastShot !== shot) reset()
    previousView = view
    lastShot = shot
    dirty = false
    const [from, to, fov] = shots[shot]
    const aspect = camera.aspect, title = shot === 'title', portrait = aspect < .93
    target.set(...to)
    goal.set(...from).sub(target)
    if (portrait && title) {
      target.set(-.15, 1.47, -.28)
      goal.set(-2.21, .52, 1.72)
    }
    const polar = new T.Spherical().setFromVector3(goal)
    polar.theta = clamp(polar.theta + yaw + .016 * Math.sin(time * .35), -1.33, 2.04)
    polar.phi = clamp(polar.phi - pitch, .54, 1.55)
    polar.radius *= 1 + zoom + .009 * Math.sin(time * .53)
    // Sweep around the founder between shots. A straight line from the desk
    // to the pitch camera would take the lens through the chair.
    const alpha = snap ? 1 : 1 - Math.exp(-dt * 5.2)
    const story = shot === 'story' || shot === 'won' || shot === 'lost'
    if (portrait && story) {
      target.y = 1
      if (shot === 'won') target.x = 1.09
    }
    orbit.radius = T.MathUtils.lerp(orbit.radius, polar.radius, alpha)
    orbit.phi = T.MathUtils.lerp(orbit.phi, polar.phi, alpha)
    orbit.theta = T.MathUtils.lerp(orbit.theta, polar.theta, alpha)
    aim.lerp(target, alpha)
    goal.setFromSpherical(orbit).add(aim)
    goal.x = clamp(goal.x, -2.91, 2.88)
    goal.z = Math.max(-1.49, goal.z)
    if (!reduced) goal.y += .016 * Math.cos(time * .67)
    camera.position.copy(goal)
    camera.lookAt(aim)
    const horizontal = portrait ? 0 : title ? .079 : shot === 'story' ? -.16 : story ? .171 : 0
    shift = T.MathUtils.lerp(shift, horizontal, alpha)
    let angle = fov
    if (title) angle = portrait ? 53 : clamp(40 * 1.63 / aspect, 37, 58)
    else if (portrait) angle = shot === 'office' ? 61 : 57
    camera.fov = T.MathUtils.lerp(camera.fov, angle, alpha)
    camera.setViewOffset(width, height, -width * shift, 0, width, height)
    const dusk = shot === 'won' ? 0 : shot === 'lost' ? 1 : company ? [0, .37, 1, .69][(company.week - 1) % 4] : 0
    night = snap ? dusk : damp(night, dusk, 2.25, dt)
    sun.color.copy(amber).lerp(blue, night)
    sun.intensity = 5.52 - 3.86 * night
    ambient.intensity = .78 - .36 * night
    bounce.intensity = 4.64 - 3.98 * night
    const direction = aim.clone().sub(camera.position).normalize()
    bay.update(time, aspect, Math.atan2(direction.x, -direction.z) - .84, Math.asin(direction.y) + .177, night)
    founder.dusk.value = night
    founder.update(time, shot === 'pitch' || shot === 'story' ? 'pitch' : shot === 'build' || shot === 'work' ? 'build' :
      company?.status === 'lost' ? 'rest' : 'idle')
    office(time, company)
    if (time - shadowTime > .1 || reduced) {
      renderer.shadowMap.needsUpdate = true
      shadowTime = time
    }
    renderer.render(scene, camera)
  }
  render(performance.now())
  renderer.setAnimationLoop(render)
  return {
    reset,
    dispose() {
      renderer.setAnimationLoop(null)
      canvas.onpointercancel = canvas.onpointerdown = canvas.onpointermove = canvas.onpointerup = null
      canvas.ondblclick = canvas.onwheel = null
      bay.dispose()
      scene.traverse(o => {
        if (o instanceof T.Mesh || o instanceof T.Sprite || o instanceof T.Points) {
          o.geometry.dispose()
          o.material.map?.dispose()
          o.material.dispose()
        }
      })
      sun.shadow.dispose()
      renderer.dispose()
    },
  }
}
