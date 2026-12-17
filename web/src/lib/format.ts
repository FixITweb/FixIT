const CURRENCY = import.meta.env.VITE_CURRENCY_SYMBOL || '$'

export function money(value: number | null | undefined) {
  const n = Number(value ?? 0)
  const digits = Number.isInteger(n) ? 0 : 2
  return `${CURRENCY}${n.toLocaleString(undefined, { minimumFractionDigits: digits, maximumFractionDigits: digits })}`
}

export function distance(km: number | null | undefined) {
  if (km === null || km === undefined || !Number.isFinite(km)) return null
  if (km < 1) return `${Math.max(50, Math.round((km * 1000) / 50) * 50)} m`
  if (km < 10) return `${km.toFixed(1)} km`
  return `${Math.round(km)} km`
}

export function rating(value: number | null | undefined) {
  const n = Number(value ?? 0)
  return n > 0 ? n.toFixed(1) : 'New'
}

const units: [Intl.RelativeTimeFormatUnit, number][] = [
  ['year', 31536000],
  ['month', 2592000],
  ['week', 604800],
  ['day', 86400],
  ['hour', 3600],
  ['minute', 60],
]

export function timeAgo(iso: string | null | undefined, now = Date.now()) {
  if (!iso) return ''
  const seconds = Math.round((new Date(iso).getTime() - now) / 1000)
  const rtf = new Intl.RelativeTimeFormat(undefined, { numeric: 'auto' })
  for (const [unit, size] of units) {
    if (Math.abs(seconds) >= size) return rtf.format(Math.round(seconds / size), unit)
  }
  return 'just now'
}

export function dateTime(iso: string | null | undefined) {
  if (!iso) return ''
  return new Date(iso).toLocaleString(undefined, {
    weekday: 'short',
    month: 'short',
    day: 'numeric',
    hour: 'numeric',
    minute: '2-digit',
  })
}

export function displayName(p: { username: string; first_name?: string; last_name?: string }) {
  const full = [p.first_name, p.last_name].filter(Boolean).join(' ').trim()
  return full || p.username.replace(/_/g, ' ')
}

export function initials(name: string) {
  const parts = name.trim().split(/[\s_]+/).filter(Boolean)
  return ((parts[0]?.[0] ?? '?') + (parts[1]?.[0] ?? '')).toUpperCase()
}

/** A stable, pleasant hue per category so chips and cards are easy to scan. */
export function categoryHue(category: string) {
  let h = 0
  for (const ch of category.toLowerCase()) h = (h * 31 + ch.charCodeAt(0)) % 360
  return h
}
