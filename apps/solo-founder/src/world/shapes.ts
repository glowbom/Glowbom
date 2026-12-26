import * as T from 'three'
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js'
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js'

export type XYZ = [number, number, number]
type Paint = number | T.Material

export function bitmap(width: number, height: number, paint: (ctx: CanvasRenderingContext2D) => void) {
  const canvas = document.createElement('canvas')
  canvas.width = width
  canvas.height = height
  paint(canvas.getContext('2d')!)
  const map = new T.CanvasTexture(canvas)
  map.colorSpace = T.SRGBColorSpace
  map.anisotropy = 4
  return map
}

export function glow(color: number) {
  return new T.MeshBasicMaterial({ color })
}

export function solid(parent: T.Object3D, shape: T.BufferGeometry, color: Paint, xyz: XYZ) {
  const mat = typeof color === 'number' ? new T.MeshStandardMaterial({ color, roughness: .74 }) : color
  const mesh = new T.Mesh(shape, mat)
  mesh.position.set(...xyz)
  mesh.receiveShadow = mesh.castShadow = !(mat instanceof T.MeshBasicMaterial)
  parent.add(mesh)
  return mesh
}

export function box(parent: T.Object3D, color: Paint, xyz: XYZ, dims: XYZ, radius = 0) {
  const geo = radius ? new RoundedBoxGeometry(...dims, 2, radius) : new T.BoxGeometry(...dims)
  return solid(parent, geo, color, xyz)
}

export function oval(parent: T.Object3D, color: Paint, xyz: XYZ, size: XYZ) {
  const mesh = solid(parent, new T.SphereGeometry(1, 16, 12), color, xyz)
  mesh.scale.set(...size)
  return mesh
}

export function round(parent: T.Object3D, color: Paint, xyz: XYZ, top: number, height: number, bottom = top) {
  return solid(parent, new T.CylinderGeometry(top, bottom, height, 32), color, xyz)
}

export function curve(parent: T.Object3D, color: Paint, points: XYZ[], width: number) {
  const path = new T.CatmullRomCurve3(points.map(p => new T.Vector3(...p)))
  return solid(parent, new T.TubeGeometry(path, points.length * 5, width, 8), color, [0, 0, 0])
}

export function group(parent: T.Object3D, x = 0, y = 0, z = 0, yaw = 0) {
  const child = new T.Group()
  child.position.set(x, y, z)
  child.rotation.y = yaw
  parent.add(child)
  return child
}

// The many tiny, stationary details in each prop can share one draw call.
export function batch(parent: T.Group) {
  const parts: T.BufferGeometry[] = []
  const remove: T.Mesh[] = []
  parent.updateWorldMatrix(true, true)
  const inverse = parent.matrixWorld.clone().invert()
  parent.traverse(mesh => {
    if (!(mesh instanceof T.Mesh && mesh.material instanceof T.MeshStandardMaterial) || mesh.material.map) return
    const part = mesh.geometry.index ? mesh.geometry.toNonIndexed() : mesh.geometry
    part.applyMatrix4(new T.Matrix4().multiplyMatrices(inverse, mesh.matrixWorld))
    const colors = new Float32Array(part.attributes.position.count * 3)
    for (let i = 0; i < colors.length; i += 3) mesh.material.color.toArray(colors, i)
    part.setAttribute('color', new T.BufferAttribute(colors, 3))
    part.deleteAttribute('uv')
    parts.push(part)
    remove.push(mesh)
  })
  if (!parts.length) return
  for (const mesh of remove) {
    mesh.removeFromParent()
    mesh.geometry.dispose()
    if (!Array.isArray(mesh.material)) mesh.material.dispose()
  }
  solid(parent, mergeGeometries(parts), new T.MeshStandardMaterial({ vertexColors: true, roughness: .75 }), [0, 0, 0])
}

export function lightMap() {
  return bitmap(128, 128, ctx => {
    const gradient = ctx.createRadialGradient(64, 64, 0, 64, 64, 64)
    for (const [p, a] of [[0, 1], [.18, .66], [.42, .29], [.73, .075], [1, 0]])
      gradient.addColorStop(p, 'rgba(255,255,255,' + a + ')')
    ctx.fillStyle = gradient
    ctx.fillRect(0, 0, 128, 128)
  })
}

export function halo(parent: T.Object3D, map: T.Texture, color: number, xyz: XYZ, diameter: number, opacity: number) {
  const sprite = new T.Sprite(new T.SpriteMaterial({
    map, color, transparent: true, opacity, blending: T.AdditiveBlending, depthWrite: false,
  }))
  sprite.position.set(...xyz)
  sprite.scale.setScalar(diameter)
  parent.add(sprite)
  return sprite
}

export function shadow(parent: T.Object3D, map: T.Texture, xyz: XYZ, width: number, depth: number, opacity = .75) {
  const material = new T.MeshBasicMaterial({ color: 0x100d24, map, transparent: true, depthWrite: false, opacity })
  solid(parent, new T.PlaneGeometry(width, depth), material, xyz).rotation.x = -Math.PI / 2
}
