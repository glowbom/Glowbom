import * as THREE from 'three'
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js'
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js'

type Point = [number, number, number]
type Activity = 'idle' | 'build' | 'pitch' | 'rest'
const tau = Math.PI * 2
const sides = [-1, 1]
const ink = 0x14192c, shell = 0x28304a, trim = 0x465270, rubber = 0x101321
const gold = 0xffb018, hem = 0xe78910, honey = 0xffc035, crease = 0xbb590c
const skin = 0xfca874, hair = 0x321d28, chestnut = 0x482934, highlight = 0x593335

// Batch the colored primitives for each moving part into one mesh.
class Sculpt {
  private parts: THREE.BufferGeometry[] = []

  private add(geometry: THREE.BufferGeometry, color: number) {
    const g = geometry.index ? geometry.toNonIndexed() : geometry
    const colors = new Float32Array(g.getAttribute('position').count * 3)
    const tint = new THREE.Color(color)
    for (let i = 0; i < colors.length; i += 3) tint.toArray(colors, i)
    g.setAttribute('color', new THREE.BufferAttribute(colors, 3))
    g.deleteAttribute('uv')
    this.parts.push(g)
  }

  oval(color: number, center: Point, radii: Point, pitch = 0, roll = 0, yaw = 0) {
    const segments = Math.max(...radii) < .09 ? 12 : 28
    const g = new THREE.SphereGeometry(1, segments, segments * .75)
    this.add(g.scale(...radii).rotateX(pitch).rotateZ(roll).rotateY(yaw).translate(...center), color)
  }

  pad(color: number, center: Point, size: Point, radius: number, pitch = 0, yaw = 0) {
    const g = new RoundedBoxGeometry(...size, 2, radius)
    this.add(g.rotateX(pitch).rotateY(yaw).translate(...center), color)
  }

  disc(color: number, center: Point, radius: number, height: number, tilt = 0, yaw = 0) {
    const g = new THREE.CylinderGeometry(radius, radius, height, 32)
    this.add(g.rotateZ(tilt).rotateY(yaw).translate(...center), color)
  }

  // Offsetting from the centerline gives each lock of hair and sleeve its taper.
  sweep(color: number, points: Point[], radii: number | number[]) {
    const curve = new THREE.CatmullRomCurve3(points.map(p => new THREE.Vector3(...p)))
    const steps = points.length * 4, slices = 12
    const g = new THREE.TubeGeometry(curve, steps, 1, slices)
    const position = g.getAttribute('position'), normal = g.getAttribute('normal')
    const v = new THREE.Vector3()
    for (let i = 0; i <= steps; i++) {
      const p = curve.getPointAt(i / steps)
      let radius: number
      if (typeof radii === 'number') radius = radii
      else {
        const t = i / steps * (radii.length - 1), a = Math.floor(t)
        radius = THREE.MathUtils.lerp(radii[a], radii[a + 1] ?? radii[a], t - a)
      }
      for (let j = 0; j <= slices; j++) {
        const idx = i * (slices + 1) + j
        v.fromBufferAttribute(normal, idx).multiplyScalar(radius).add(p)
        position.setXYZ(idx, v.x, v.y, v.z)
      }
    }
    if (typeof radii !== 'number') {
      g.computeVertexNormals()
      // The UV seam on a tube doubles the first vertex of every ring.
      const end = new THREE.Vector3()
      for (let i = 0; i <= steps; i++) {
        const idx = i * (slices + 1)
        end.fromBufferAttribute(normal, idx + slices)
        v.fromBufferAttribute(normal, idx).add(end).normalize()
        normal.setXYZ(idx, v.x, v.y, v.z)
        normal.setXYZ(idx + slices, v.x, v.y, v.z)
      }
    }
    this.add(g, color)
  }

  bake(material: THREE.Material) {
    const mesh = new THREE.Mesh(mergeGeometries(this.parts), material)
    mesh.castShadow = mesh.receiveShadow = true
    return mesh
  }
}

function chairAndLegs(g: Sculpt) {
  for (let i = 0; i < 5; i++) {
    const a = i * tau / 5, x = Math.sin(a), z = Math.cos(a)
    g.pad(shell, [.175 * x, .118, .175 * z], [.059, .042, .37], .018, .13, a)
    g.disc(rubber, [.343 * x, .046, .343 * z], .045, .058, Math.PI / 2, a)
    g.disc(trim, [.343 * x, .046, .343 * z], .024, .061, Math.PI / 2, a)
  }
  g.disc(ink, [0, .19, 0], .062, .19)
  g.disc(trim, [0, .30, 0], .042, .13)
  g.pad(ink, [0, .36, .01], [.52, .095, .5], .045)
  g.pad(shell, [0, .42, -.018], [.585, .109, .565], .051)
  g.pad(ink, [0, .424, -.018], [.588, .014, .567], .007)
  g.pad(ink, [0, .70, .252], [.565, .449, .113], .056, .14)
  g.pad(shell, [0, .70, .224], [.577, .441, .107], .05, .14)
  g.pad(shell, [0, .48, .27], [.109, .287, .074], .032, .35)
  g.pad(trim, [0, .611, .331], [.086, .043, .017], .008, .14)
  for (const s of sides) {
    g.sweep(shell, [[0, .534, .31], [s * .079, .656, .314], [s * .226, .752, .309], [s * .245, .871, .288]], [.047, .037, .028, .019])
    g.sweep(ink, [[s * .19, .38, 0], [s * .34, .444, 0], [s * .34, .68, -.033]], .026)
    g.pad(shell, [s * .34, .694, -.06], [.086, .049, .32], .024)
    g.pad(ink, [s * .34, .705, -.06], [.089, .038, .32], .019)

    const knee = s * .158, ankle = s * .143
    g.sweep(ink, [[s * .096, .56, .082], [s * .137, .551, -.205], [knee, .521, -.435]], [.097, .114, .098])
    g.oval(ink, [knee, .51, -.428], [.1, .105, .106])
    g.sweep(ink, [[knee, .521, -.432], [knee, .319, -.394], [ankle, .145, -.37]], [.096, .087, .067])
    g.disc(shell, [ankle, .176, -.372], .077, .056)
    g.pad(0xffedd6, [ankle, .047, -.421], [.177, .07, .30], .035, 0, -s * .108)
    g.pad(trim, [ankle, .096, -.418], [.168, .101, .285], .05, 0, -s * .108)
    for (let i = 0; i < 3; i++)
      g.pad(0xffedd6, [ankle, .146, -.494 + i * .026], [.094, .01, .011], .005)
  }
}

function hoodie(g: Sculpt) {
  g.disc(skin, [0, 1.184, -.109], .117, .17)
  g.pad(hem, [0, .635, .001], [.449, .129, .359], .063, -.13)
  g.pad(gold, [0, .858, -.039], [.482, .525, .387], .166, -.163)
  g.oval(gold, [0, 1.027, -.078], [.291, .148, .187], -.12)
  g.oval(hem, [0, .742, -.206], [.16, .078, .039], -.13)

  // The folded hood sits above the low chair back, with a dark inner lining.
  g.oval(hem, [0, 1.026, .122], [.239, .098, .108], .43)
  g.oval(crease, [0, 1.099, .092], [.226, .036, .141], .46)
  g.sweep(honey, [[-.074, 1.105, -.225], [-.243, 1.173, -.044], [-.223, 1.133, .116], [0, 1.054, .211], [.223, 1.133, .116], [.243, 1.173, -.044], [.074, 1.105, -.225]], [.023, .058, .063, .059, .063, .058, .023])
  g.sweep(gold, [[-.232, 1.104, .009], [-.196, 1.018, .132], [0, .973, .185], [.196, 1.018, .132], [.232, 1.104, .009]], [.03, .055, .061, .055, .03])
  for (const s of sides) {
    g.oval(gold, [s * .239, 1.012, -.069], [.101, .126, .118])
    g.sweep(gold, [[s * .235, 1.061, -.074], [s * .292, .966, -.067], [s * .312, .85, -.09]], [.091, .11, .081])
    g.oval(gold, [s * .309, .855, -.095], [.1, .097, .104])
    g.oval(hem, [s * .065, 1.106, -.248], [.016, .016, .015])
    const end = s < 0 ? .925 : .968
    g.sweep(0xffedb6, [[s * .065, 1.107, -.25], [s * .076, 1.035, -.277], [s * .072, end, -.258]], .007)
    g.pad(ink, [s * .072, end, -.258], [.016, .033, .016], .006)
  }
}

function forearm(g: Sculpt, s: number) {
  // Each arm is pivoted at the elbow. Its fingers rest on the keycaps.
  g.sweep(gold, [[0, 0, 0], [-s * .064, .032, -.172], [-s * .124, .029, -.313]], [.092, .101, .087, .085, .067])
  g.oval(honey, [-s * .11, .03, -.267], [.081, .081, .065], -.16, .09)
  g.sweep(hem, [[-s * .121, .028, -.294], [-s * .145, .021, -.353]], [.066, .059])
  g.oval(skin, [-s * .168, .012, -.396], [.065, .042, .075], .211, .067)
  for (let i = 0; i < 4; i++)
    g.oval(skin, [-s * (.146 + i * .026), -.005, -.452 - .011 * Math.sin(i)], [.015, .019, .043], -.389)
  g.oval(skin, [-s * .226, .002, -.406], [.02, .02, .042], -.09)
}

function head(g: Sculpt, eyes: Sculpt, lights: Sculpt) {
  g.oval(skin, [0, .006, -.033], [.263, .25, .251])
  g.oval(0xf28d60, [0, -.061, -.275], [.029, .021, .021])
  g.sweep(hair, [[-.047, -.106, -.253], [0, -.121, -.25], [.049, -.104, -.253]], [.003, .007, .003])
  for (const s of sides) {
    const x = .103 * s
    g.oval(0xf48d67, [.153 * s, -.071, -.222], [.03, .013, .005], -.3, 0, -s * .63)
    g.sweep(hair, [[x - s * .047, .048, -.276], [x, .06, -.259], [x + s * .051, .049, -.233]], [.007, .012, .004])
    eyes.oval(rubber, [x, 0, -.263], [.024, .036, .014], 0, 0, -s * .42)
    eyes.oval(0xfff6dd, [x - .006, .012, -.277 - .003 * s], [.007, .009, .004])
  }

  // Hair is sculpted in two sections on either side of the headphone band.
  g.oval(hair, [0, .094, .034], [.313, .281, .29])
  g.oval(hair, [0, .19, -.077], [.306, .18, .22])
  for (const s of sides) {
    g.sweep(chestnut, [[s * .128, .297, .04], [s * .223, .221, .16], [s * .304, .101, .18]], [.085, .107, .087, .003])
    g.sweep(hair, [[s * .201, .087, .138], [s * .225, -.026, .144], [s * .229, -.163, .118]], [.104, .089, .004])
    g.sweep(chestnut, [[s * .184, .237, -.14], [s * .245, .119, -.171], [s * .24, -.039, -.15]], [.086, .084, .004])
  }
  for (let i = -2; i <= 2; i++) {
    const x = i * .085, z = .247 - i * i * .014
    g.sweep(i % 2 ? hair : chestnut, [[x + .045, .142, z], [x, .032, z], [x - .04, -.175 - .02 * Math.cos(i * 3), z - .085]], [.064, .089, .083, .066, .002])
  }
  g.sweep(chestnut, [[.207, .234, -.069], [.06, .269, -.206], [-.114, .197, -.254], [-.239, .067, -.197]], [.074, .112, .091, .06, .002])
  g.sweep(hair, [[.208, .239, -.088], [.117, .18, -.226], [.069, .079, -.271]], [.077, .081, .003])
  g.sweep(highlight, [[.12, .272, -.184], [-.075, .316, -.166], [-.241, .245, -.133], [-.346, .184, -.112]], [.063, .101, .091, .002])
  g.sweep(chestnut, [[.021, .244, .097], [.12, .291, .151], [.245, .333, .202]], [.1, .082, .002])
  g.sweep(chestnut, [[-.152, .193, .17], [-.069, .265, .208], [.035, .277, .312]], [.087, .068, .003])

  const arch = (height: number): Point[] => Array.from({length: 13}, (_, i) => {
    const a = i * Math.PI / 12
    return [Math.cos(a) * .334, .019 + Math.sin(a) * height, .039]
  })
  g.sweep(rubber, arch(.352), .041)
  g.sweep(shell, arch(.371), .033)
  for (const s of sides) {
    g.oval(rubber, [s * .292, -.005, .014], [.059, .14, .127])
    g.disc(shell, [s * .34, .0, .014], .12, .059, Math.PI / 2)
    g.pad(trim, [s * .343, .115, .028], [.054, .096, .081], .02)
    g.disc(ink, [s * .368, .0, .014], .098, .024, Math.PI / 2)
    lights.disc(0x4beeff, [s * .381, .0, .014], .079, .006, Math.PI / 2)
    g.disc(shell, [s * .385, .0, .014], .068, .009, Math.PI / 2)
    for (let bar = -1; bar <= 1; bar++)
      lights.pad(0x4beeff, [s * .391, 0, .014 + bar * .021], [.005, bar ? .036 : .069, .01], .002)
  }
}

export function createFounder() {
  const group = new THREE.Group()
  const matte = new THREE.MeshStandardMaterial({vertexColors: true, roughness: .79})
  // A warm hair light from the windows softens into moonlight at dusk.
  const dusk = { value: 0 }
  matte.onBeforeCompile = shader => {
    shader.uniforms.dusk = dusk
    shader.fragmentShader = 'uniform float dusk;\n' + shader.fragmentShader.replace(
      '#include <opaque_fragment>',
      `float edge = pow(1.0 - saturate(dot(normal, geometryViewDir)), 3.0);
       vec3 worldNormal = inverseTransformDirection(normal, viewMatrix);
       float rim = smoothstep(-.68, .65, dot(worldNormal, vec3(.47, .74, -.47)));
       vec3 key = mix(vec3(1., .41, .1), vec3(.2, .38, 1.), dusk);
       outgoingLight += key * (edge * rim * .57 + .05 * rim * rim);
       #include <opaque_fragment>`
    )
  }
  const glow = new THREE.MeshBasicMaterial({vertexColors: true})
  const base = new Sculpt(), torso = new Sculpt(), face = new Sculpt(), eyes = new Sculpt(), light = new Sculpt()
  chairAndLegs(base)
  hoodie(torso)
  head(face, eyes, light)
  const body = torso.bake(matte), skull = face.bake(matte), gaze = eyes.bake(matte)
  group.add(base.bake(matte), body)
  body.add(skull)
  skull.position.set(0, 1.449, -.135)
  skull.add(gaze, light.bake(glow))
  gaze.position.y = -.018
  const arms = sides.map(s => {
    const sleeve = new Sculpt()
    forearm(sleeve, s)
    const arm = sleeve.bake(matte)
    arm.position.set(s * .31, .852, -.101)
    arm.rotation.order = 'YXZ'
    group.add(arm)
    return arm
  })

  let lastTime = -1, lean = 0, gesture = 0
  function update(time: number, activity: Activity) {
    const dt = lastTime >= 0 && time > lastTime ? time - lastTime : 1
    lastTime = time
    lean = THREE.MathUtils.damp(lean, activity === 'rest' ? 1 : 0, 5, dt)
    gesture = THREE.MathUtils.damp(gesture, activity === 'pitch' ? 1 : 0, 8, dt)
    const breath = Math.sin(time * 2.1)
    const pulse = Math.sin(time * (activity === 'build' ? 16 : 10))
    const typing = activity === 'build' ? 1 : activity === 'idle' ? THREE.MathUtils.clamp(Math.sin(time * 1.33) + .65, 0, 1) : 0
    const glance = activity === 'idle' ? Math.pow(Math.max(0, Math.sin(time * .81)), 8) : 0
    body.position.y = .004 * breath
    body.rotation.x = .006 * breath + .057 * lean
    skull.rotation.x = -.055 + .018 * breath + .245 * lean + .065 * gesture * Math.sin(time * 4.3) + .011 * pulse * typing - .13 * glance
    skull.rotation.y = .12 + .07 * Math.sin(time * 1.17) - 1.03 * gesture - .29 * lean
    skull.rotation.z = .023 * Math.sin(time * 1.43)
    gaze.scale.y = 1 - .91 * Math.max(lean, Math.pow(Math.max(0, Math.sin(time * 1.87)), 90))
    arms.forEach((arm, i) => {
      const wave = i === 1 ? gesture : 0
      arm.rotation.x = typing * (.021 + .021 * pulse * sides[i]) + wave * (.86 + .12 * Math.sin(time * 5))
      arm.rotation.y = typing * .024 * Math.sin(time * 4 + i) - .88 * wave
    })
  }
  return {group, update, dusk}
}
