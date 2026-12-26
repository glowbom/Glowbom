import * as T from 'three'
import { bitmap } from './shapes'
import type { Company } from '../company'

export function codeScreen() {
  const map = bitmap(1200, 640, () => {})
  const ctx = map.image.getContext('2d') as CanvasRenderingContext2D
  let lastFrame = -1
  let previous: Company | undefined
  function update(time: number, company?: Company) {
    const frame = Math.floor(time * 4)
    if (frame === lastFrame && previous === company) return
    lastFrame = frame
    previous = company
    const rect = (color: string, x: number, y: number, w: number, h: number, r = 3) => {
      ctx.fillStyle = color
      ctx.beginPath()
      ctx.roundRect(x, y, w, h, r)
      ctx.fill()
    }
    rect('#111934', 0, 0, 1200, 640)
    rect('#293255', 0, 0, 1200, 41)
    ;['#ff8462', '#ffcc43', '#67f5b0'].forEach((c, i) => rect(c, 16 + i * 27, 14, 14, 14, 7))
    rect('#222947', 0, 41, 52, 560)
    rect('#4780c6', 0, 608, 1200, 32)
    rect('#1a2747', 52, 41, 180, 567)
    for (let i = 0; i < 6; i++) {
      rect('#7380ac', 12, 63 + 60 * i, 26, 26, 5)
      rect('#222947', 17, 68 + 60 * i, 16, 16)
    }
    const colors = ['#ff9378', '#95a7fb', '#fc7cb9', '#56e2e8', '#a784ff', '#ffd35c', '#79f3b8']
    for (let i = 0; i < 14; i++) {
      const x = i % 4 ? 104 : 71
      rect(colors[i % 7], x, 79 + i * 31, 15, 15)
      rect('#7782ab', x + 24, 81 + i * 31, 40 + 44 * Math.cos(i) ** 2, 11)
    }
    rect('#313b64', 239, 47, 167, 30)
    rect('#4ddaef', 239, 47, 167, 4)
    for (let i = 0; i < 17; i++) {
      const y = 103 + i * 29
      rect('#586499', 248, y, 14, 11)
      if (i === 4 || i === 12) continue
      const offset = i === 0 || i === 5 || i === 16 ? 0 : i % 5 === 3 ? 78 : 41
      let x = 295 + offset
      for (let j = 0; j < 2 + (i * 7) % 5; j++) {
        const w = 33 + ((i + 4) * (j + 9) * 77) % 57
        if (x + w > 766 || (i === 15 && j > frame % 7)) break
        rect(colors[(i * 3 + j * 5) % 7], x, y, w, 13)
        x += w + 13
      }
      if (i === 15 && frame % 2 === 0) rect('#ffffff', x, y - 3, 4, 20)
    }
    rect('#28325b', 790, 65, 384, 517, 16)
    rect('#141f41', 806, 81, 352, 485, 12)
    ctx.fillStyle = '#b8cbff'
    ctx.font = 'bold 23px sans-serif'
    ctx.fillText('Active shops', 839, 137)
    ctx.font = 'bold 56px sans-serif'
    ctx.fillStyle = '#eff8ff'
    ctx.fillText((company?.customers ?? 1248).toLocaleString('en-US'), 839, 203)
    for (let i = 0; i < 5; i++) rect('#333b61', 839, 250 + i * 47, 285, 3)
    ctx.strokeStyle = '#5af4d2'
    ctx.lineWidth = 8
    ctx.lineJoin = 'round'
    ctx.beginPath()
    for (let i = 0; i < 13; i++) {
      ctx.lineTo(843 + i * 23, 432 - i * 14 + Math.sin(i * 2.25) * 22)
    }
    ctx.stroke()
    for (let i = 0; i < 14; i++) {
      const height = 22 + i * 2 + Math.sin(i * 10 + time) * 18
      rect('#6589ff', 839 + i * 21, 526 - height, 14, height)
    }
    map.needsUpdate = true
  }
  update(0)
  return { material: new T.MeshBasicMaterial({ map }), update }
}
