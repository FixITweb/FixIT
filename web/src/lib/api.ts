/**
 * Small fetch client for the FixIT Django API.
 *
 * Same session rules as the Flutter app's ApiClient: tokens live in local
 * storage; on a 401 it refreshes once (shared by every request that failed at
 * the same moment) and retries; if the refresh fails the session ends.
 */

const RAW_BASE = import.meta.env.VITE_API_BASE_URL || 'http://127.0.0.1:8000/api/'
export const API_BASE = RAW_BASE.endsWith('/') ? RAW_BASE : RAW_BASE + '/'

const ACCESS = 'fixit-access'
const REFRESH = 'fixit-refresh'
export const SESSION_ENDED = 'fixit:session-ended'

export const tokens = {
  get access() {
    return localStorage.getItem(ACCESS)
  },
  get refresh() {
    return localStorage.getItem(REFRESH)
  },
  save(access: string, refresh?: string) {
    localStorage.setItem(ACCESS, access)
    if (refresh) localStorage.setItem(REFRESH, refresh)
  },
  clear() {
    localStorage.removeItem(ACCESS)
    localStorage.removeItem(REFRESH)
  },
}

export class ApiError extends Error {
  status: number
  data: unknown
  fieldErrors: Record<string, string>

  constructor(status: number, data: unknown) {
    super(friendlyMessage(status, data))
    this.status = status
    this.data = data
    this.fieldErrors = fieldErrorsOf(data)
  }
}

const FIELD_LABELS: Record<string, string> = {
  username: 'Username',
  password: 'Password',
  phone_number: 'Phone',
  latitude: 'Location',
  longitude: 'Location',
  price: 'Price',
  budget: 'Budget',
  title: 'Title',
  category: 'Category',
  description: 'Description',
}

function fieldErrorsOf(data: unknown): Record<string, string> {
  const out: Record<string, string> = {}
  if (data && typeof data === 'object' && !Array.isArray(data)) {
    for (const [key, value] of Object.entries(data as Record<string, unknown>)) {
      if (['error', 'message', 'detail', 'status'].includes(key)) continue
      const first = Array.isArray(value) ? value[0] : value
      if (typeof first === 'string') out[key] = first
    }
  }
  return out
}

/** One short sentence a person can act on, from any DRF error shape. */
export function friendlyMessage(status: number, data: unknown): string {
  if (status === 0) return "Can't reach FixIT. Check your connection and try again."
  if (status === 429) return 'Too many attempts. Please wait a minute and try again.'
  if (data && typeof data === 'object' && !Array.isArray(data)) {
    const d = data as Record<string, unknown>
    for (const key of ['error', 'detail', 'message']) {
      if (typeof d[key] === 'string') return d[key] as string
    }
    const fields = fieldErrorsOf(data)
    const [key, msg] = Object.entries(fields)[0] ?? []
    if (key && msg) {
      const label = FIELD_LABELS[key]
      if (key === 'non_field_errors' || !label) return msg
      return `${label}: ${msg.charAt(0).toLowerCase()}${msg.slice(1)}`
    }
  }
  if (status === 401) return 'Your session has ended. Please log in again.'
  if (status === 403) return "You don't have access to that."
  if (status === 404) return "We couldn't find that."
  if (status >= 500) return 'Something went wrong on our side. Please try again.'
  return 'Something went wrong. Please try again.'
}

let refreshing: Promise<boolean> | null = null

async function refreshTokens(): Promise<boolean> {
  const refresh = tokens.refresh
  if (!refresh) return false
  try {
    const res = await fetch(API_BASE + 'auth/refresh/', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ refresh }),
    })
    if (!res.ok) return false
    const data = await res.json()
    tokens.save(data.access, data.refresh)
    return true
  } catch {
    return false
  }
}

function refreshOnce() {
  return (refreshing ??= refreshTokens().finally(() => {
    refreshing = null
  }))
}

export interface RequestOptions {
  method?: 'GET' | 'POST' | 'PUT' | 'PATCH' | 'DELETE'
  body?: unknown
  query?: Record<string, string | number | boolean | undefined | null>
  auth?: boolean
  signal?: AbortSignal
  /** Return headers too (ratings send their average in headers). */
  withHeaders?: boolean
}

export function buildUrl(path: string, query?: RequestOptions['query']) {
  const url = new URL(path.replace(/^\//, ''), API_BASE)
  for (const [k, v] of Object.entries(query ?? {})) {
    if (v !== undefined && v !== null && v !== '') url.searchParams.set(k, String(v))
  }
  return url.toString()
}

async function send(path: string, opts: RequestOptions, retried = false): Promise<Response> {
  const headers: Record<string, string> = { Accept: 'application/json' }
  if (opts.body !== undefined) headers['Content-Type'] = 'application/json'
  const useAuth = opts.auth !== false && !!tokens.access
  if (useAuth) headers.Authorization = `Bearer ${tokens.access}`

  let res: Response
  try {
    res = await fetch(buildUrl(path, opts.query), {
      method: opts.method ?? 'GET',
      headers,
      body: opts.body !== undefined ? JSON.stringify(opts.body) : undefined,
      signal: opts.signal,
    })
  } catch (e) {
    if ((e as Error).name === 'AbortError') throw e
    throw new ApiError(0, null)
  }

  if (res.status === 401 && useAuth && !retried) {
    if (await refreshOnce()) return send(path, opts, true)
    tokens.clear()
    window.dispatchEvent(new Event(SESSION_ENDED))
  }
  return res
}

export async function api<T>(path: string, opts: RequestOptions = {}): Promise<T> {
  const res = await send(path, opts)
  const text = await res.text()
  let data: unknown = null
  if (text) {
    try {
      data = JSON.parse(text)
    } catch {
      data = null // e.g. an HTML error page from a proxy
    }
  }
  if (!res.ok) throw new ApiError(res.status, data)
  return data as T
}

export async function apiWithHeaders<T>(path: string, opts: RequestOptions = {}) {
  const res = await send(path, opts)
  const data = res.status === 204 ? null : await res.json().catch(() => null)
  if (!res.ok) throw new ApiError(res.status, data)
  return { data: data as T, headers: res.headers }
}
