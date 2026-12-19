import { afterEach, describe, expect, it, vi } from 'vitest'
import { api, ApiError, friendlyMessage, SESSION_ENDED, tokens } from './api'

const json = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })

afterEach(() => vi.restoreAllMocks())

describe('friendlyMessage', () => {
  it('uses the server sentence when there is one', () => {
    expect(friendlyMessage(400, { error: 'Only customers can book' })).toBe('Only customers can book')
    expect(friendlyMessage(401, { detail: 'Token expired' })).toBe('Token expired')
  })

  it('labels the first field error', () => {
    expect(friendlyMessage(400, { price: ['Ensure this value is greater than or equal to 0.'] })).toBe(
      'Price: ensure this value is greater than or equal to 0.',
    )
  })

  it('has plain fallbacks', () => {
    expect(friendlyMessage(0, null)).toMatch(/Can't reach FixIT/)
    expect(friendlyMessage(429, null)).toMatch(/Too many attempts/)
    expect(friendlyMessage(500, '<html>')).toMatch(/our side/)
  })
})

describe('api', () => {
  it('sends the bearer token and parses JSON', async () => {
    tokens.save('A1', 'R1')
    const fetchMock = vi.spyOn(globalThis, 'fetch').mockResolvedValue(json(200, [{ id: 1 }]))
    const data = await api<{ id: number }[]>('services/', { query: { sort: 'rating', empty: '' } })
    expect(data).toEqual([{ id: 1 }])
    const [url, init] = fetchMock.mock.calls[0]
    expect(String(url)).toContain('services/?sort=rating')
    expect(String(url)).not.toContain('empty')
    expect((init?.headers as Record<string, string>).Authorization).toBe('Bearer A1')
  })

  it('refreshes once on 401 and retries with the new token', async () => {
    tokens.save('old', 'R1')
    const fetchMock = vi
      .spyOn(globalThis, 'fetch')
      .mockResolvedValueOnce(json(401, { detail: 'expired' }))
      .mockResolvedValueOnce(json(200, { access: 'new', refresh: 'R2' }))
      .mockResolvedValueOnce(json(200, { ok: true }))
    await expect(api('bookings/')).resolves.toEqual({ ok: true })
    expect(fetchMock).toHaveBeenCalledTimes(3)
    expect(tokens.access).toBe('new')
    expect(tokens.refresh).toBe('R2')
    expect((fetchMock.mock.calls[2][1]?.headers as Record<string, string>).Authorization).toBe('Bearer new')
  })

  it('ends the session when the refresh fails', async () => {
    tokens.save('old', 'R1')
    vi.spyOn(globalThis, 'fetch')
      .mockResolvedValueOnce(json(401, { detail: 'expired' }))
      .mockResolvedValueOnce(json(401, { detail: 'bad refresh' }))
    const ended = vi.fn()
    window.addEventListener(SESSION_ENDED, ended)
    await expect(api('bookings/')).rejects.toBeInstanceOf(ApiError)
    expect(ended).toHaveBeenCalled()
    expect(tokens.access).toBeNull()
    window.removeEventListener(SESSION_ENDED, ended)
  })

  it('turns network failures into a friendly ApiError', async () => {
    vi.spyOn(globalThis, 'fetch').mockRejectedValue(new TypeError('Failed to fetch'))
    const err = (await api("categories/").catch((e) => e)) as ApiError
    expect(err).toBeInstanceOf(ApiError)
    expect(err.status).toBe(0)
  })

  it('exposes field errors for forms', async () => {
    vi.spyOn(globalThis, 'fetch').mockResolvedValue(json(400, { username: ['A user with that username already exists.'] }))
    const err = (await api('auth/register/', { method: 'POST', body: {} }).catch((e) => e)) as ApiError
    expect(err.fieldErrors.username).toMatch(/already exists/)
  })
})
