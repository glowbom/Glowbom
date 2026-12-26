import { type Company, isCompany } from './company'

export interface Save {
  id: string
  company: Company
}
const key = 'solo-founder.companies.v1'

export function readSaves(): Save[] {
  try {
    const data: unknown = JSON.parse(localStorage.getItem(key) || '[]')
    if (Array.isArray(data)) {
      return data.filter(s => s && typeof s.id === 'string' && isCompany(s.company))
    }
  } catch {
    // Local storage may be blocked in a private browser.
  }
  return []
}

export function writeSave(save: Save) {
  const saves = [save, ...readSaves().filter(s => s.id !== save.id)]
  try {
    localStorage.setItem(key, JSON.stringify(saves))
    return true
  } catch {
    return false
  }
}

export function newId() {
  // randomUUID is unavailable when playing over a local network on HTTP.
  return crypto.randomUUID?.() ?? crypto.getRandomValues(new Uint32Array(4)).join('-')
}
