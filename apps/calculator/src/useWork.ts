import { useEffect, useState } from 'react'
import type { z } from 'zod'

export type Session = { versionId: string, preview: boolean }

export function useWork<T>(session: Session, schema: z.ZodType<T>, initial: T) {
  const key = 'glowbom.calculator.work.v1.' + session.versionId
  const [loaded] = useState(() => {
    if (session.preview) return { data: initial, blocked: false }
    try {
      const saved = localStorage.getItem(key)
      return { data: saved === null ? initial : schema.parse(JSON.parse(saved)), blocked: false }
    } catch {
      // Keep unreadable work intact and calculations available in memory.
      return { data: initial, blocked: true }
    }
  })
  const [data, setData] = useState<T>(loaded.data)
  const [unsaved, setUnsaved] = useState(loaded.blocked)

  useEffect(() => {
    if (session.preview || loaded.blocked || loaded.data === data) return
    try {
      localStorage.setItem(key, JSON.stringify(data))
      setUnsaved(false)
    } catch {
      setUnsaved(true)
    }
  }, [data, key, session.preview, loaded])

  return [data, setData, unsaved] as const
}
