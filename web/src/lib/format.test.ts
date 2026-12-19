import { describe, expect, it } from 'vitest'
import { displayName, distance, initials, money, rating, timeAgo } from './format'

describe('format', () => {
  it('formats money without needless decimals', () => {
    expect(money(15)).toBe('$15')
    expect(money(12.5)).toBe('$12.50')
    expect(money(null)).toBe('$0')
  })

  it('formats distances for people, not machines', () => {
    expect(distance(0.42)).toBe('400 m')
    expect(distance(0.01)).toBe('50 m')
    expect(distance(3.14)).toBe('3.1 km')
    expect(distance(27.6)).toBe('28 km')
    expect(distance(null)).toBeNull()
    expect(distance(Number.NaN)).toBeNull()
  })

  it('shows "New" for unrated services', () => {
    expect(rating(0)).toBe('New')
    expect(rating(4.666)).toBe('4.7')
  })

  it('prefers real names over usernames', () => {
    expect(displayName({ username: 'abebe_k', first_name: 'Abebe', last_name: 'Kebede' })).toBe('Abebe Kebede')
    expect(displayName({ username: 'abebe_k' })).toBe('abebe k')
    expect(initials('Abebe Kebede')).toBe('AK')
  })

  it('describes relative times', () => {
    const now = Date.parse('2026-12-17T12:00:00Z')
    expect(timeAgo('2026-12-17T11:59:30Z', now)).toBe('just now')
    expect(timeAgo('2026-12-17T09:00:00Z', now)).toMatch(/3 hours ago/)
    expect(timeAgo(null, now)).toBe('')
  })
})
