import * as T from 'three'
import { batch, box, curve, glow, group, oval, round } from './shapes'
import type { Company } from '../company'

const gold = 0xf7ac37
const trim = 0xffe9a1
const navy = 0x211f40

// The last award sits on the desk. Its silhouette faces the end camera.
function unicorn(parent: T.Group) {
  round(parent, navy, [0, .056, 0], .234, .101, .273)
  round(parent, gold, [0, .114, 0], .224, .018)
  oval(parent, gold, [0, .425, 0], [.164, .218, .164]).rotation.z = .3
  oval(parent, gold, [-.015, .621, 0], [.217, .206, .178])
  oval(parent, trim, [-.176, .543, 0], [.135, .104, .141])
  for (const side of [-1, 1]) {
    round(parent, gold, [.023, .826, side * .096], .009, .21, .072).rotation.x = side * .32
    oval(parent, navy, [-.112, .638, side * .151], [.027, .035, .017])
    oval(parent, trim, [-.122, .649, side * .165], [.01, .013, .007])
    oval(parent, 0xa95826, [-.264, .559, side * .104], [.019, .014, .012])
    round(parent, gold, [-.058, .239, side * .08], .059, .216, .042)
    round(parent, trim, [-.058, .155, side * .08], .053, .054)
  }
  const mane = [0xff686e, 0xfd8b4d, gold, 0x45cfb4, 0x6184eb, 0x9858dd]
  for (let i = 0; i < mane.length; i++) {
    const x = .079 + Math.sin(i * .53) * .105
    oval(parent, mane[i], [x, .781 - .064 * i, 0], [.093, .104, .111])
  }
  round(parent, trim, [-.182, .883, 0], .003, .334, .074).rotation.z = .49
  batch(parent)
}

function cup(parent: T.Group, color: number) {
  box(parent, navy, [0, .026, 0], [.171, .052, .149], .009)
  round(parent, color, [0, .099, 0], .028, .124)
  round(parent, color, [0, .185, 0], .095, .121, .043)
  round(parent, trim, [0, .248, 0], .103, .012)
  for (const s of [-1, 1]) {
    curve(parent, color, [[s * .082, .216, 0], [s * .129, .208, 0], [s * .115, .144, 0], [s * .042, .142, 0]], .011)
  }
  batch(parent)
}

export function awards(scene: T.Scene) {
  const trophies = [0xef9455, 0xb1c9ff, gold, 0x51eadf].map((color, i) => {
    const stand = group(scene, -2.743 + i * .304, 1.287, -1.289)
    cup(stand, color)
    return stand
  })
  const trophy = group(scene, 1.176, .781, -.637, .765)
  unicorn(trophy)
  trophy.scale.setScalar(.85)

  const ribbons = new T.InstancedMesh(new T.PlaneGeometry(.023, .054), glow(0xffffff), 132)
  ribbons.material.side = T.DoubleSide
  ribbons.frustumCulled = false
  const dummy = new T.Object3D()
  for (let i = 0; i < ribbons.count; i++) {
    ribbons.setColorAt(i, new T.Color([0xffcb44, 0xff7179, 0xfff2cc, 0x8993ff, 0x52dfca][i % 5]))
  }
  scene.add(ribbons)
  return (time: number, c?: Company) => {
    trophies.forEach((stand, i) => { stand.visible = (c?.milestones ?? 0) > i })
    ribbons.visible = trophy.visible = c?.status === 'won'
    if (!ribbons.visible) return
    for (let i = 0; i < ribbons.count; i++) {
      const phase = time + i * 15.11
      dummy.position.set(.12 + 1.95 * Math.sin(i * 5.23) + Math.cos(phase) * .24,
        2.9 - (time * .83 + i * .317) % 3, -.66 + .83 * Math.cos(i * 7.43))
      dummy.rotation.set(phase * 2.5, phase * 3.2, phase)
      dummy.updateMatrix()
      ribbons.setMatrixAt(i, dummy.matrix)
    }
    ribbons.instanceMatrix.needsUpdate = true
  }
}
