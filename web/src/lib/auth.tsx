import { createContext, useCallback, useContext, useEffect, useMemo, useState, type ReactNode } from 'react'
import { useQueryClient } from '@tanstack/react-query'
import { api, SESSION_ENDED, tokens } from './api'
import type { Role, User } from './types'

interface RegisterInput {
  username: string
  password: string
  role: Role
  phone_number?: string
  first_name?: string
  last_name?: string
  latitude?: number
  longitude?: number
}

interface AuthState {
  user: User | null
  /** True until we know whether a saved session is still valid. */
  loading: boolean
  login: (username: string, password: string) => Promise<User>
  register: (input: RegisterInput) => Promise<User>
  logout: () => void
  setUser: (u: User) => void
}

const AuthContext = createContext<AuthState | null>(null)

export function AuthProvider({ children }: { children: ReactNode }) {
  const [user, setUser] = useState<User | null>(null)
  const [loading, setLoading] = useState(() => !!tokens.access)
  const queryClient = useQueryClient()

  useEffect(() => {
    if (!tokens.access) return
    api<User>('auth/profile/')
      .then(setUser)
      .catch(() => tokens.clear())
      .finally(() => setLoading(false))
  }, [])

  const logout = useCallback(() => {
    tokens.clear()
    setUser(null)
    queryClient.clear()
  }, [queryClient])

  useEffect(() => {
    const onEnded = () => {
      setUser(null)
      queryClient.clear()
    }
    window.addEventListener(SESSION_ENDED, onEnded)
    return () => window.removeEventListener(SESSION_ENDED, onEnded)
  }, [queryClient])

  const login = useCallback(async (username: string, password: string) => {
    const res = await api<{ access: string; refresh: string; user?: User }>('auth/login/', {
      method: 'POST',
      body: { username: username.trim(), password },
      auth: false,
    })
    tokens.save(res.access, res.refresh)
    const profile = res.user ?? (await api<User>('auth/profile/'))
    queryClient.clear()
    setUser(profile)
    return profile
  }, [queryClient])

  const register = useCallback(
    async (input: RegisterInput) => {
      await api('auth/register/', { method: 'POST', body: { ...input, username: input.username.trim() }, auth: false })
      return login(input.username, input.password)
    },
    [login],
  )

  const value = useMemo(
    () => ({ user, loading, login, register, logout, setUser }),
    [user, loading, login, register, logout],
  )
  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>
}

export function useAuth() {
  const ctx = useContext(AuthContext)
  if (!ctx) throw new Error('useAuth must be used inside <AuthProvider>')
  return ctx
}

export function homeFor(role: Role | undefined) {
  return role === 'worker' ? '/worker' : '/explore'
}
