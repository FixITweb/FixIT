import { useState, type FormEvent, type ReactNode } from 'react'
import { Link, useLocation, useNavigate, useSearchParams } from 'react-router'
import { AnimatePresence, motion } from 'motion/react'
import clsx from 'clsx'
import { toast } from 'sonner'
import { Check, Eye, EyeOff, Home, LocateFixed, Lock, Phone, UserRound, Wrench } from 'lucide-react'
import { ApiError } from '../lib/api'
import { homeFor, useAuth } from '../lib/auth'
import { currentPosition } from '../lib/location'
import type { Role } from '../lib/types'
import { Logo } from '../components/layout/AppShell'
import { Button, Input } from '../components/ui/primitives'

function AuthLayout({ title, subtitle, children }: { title: string; subtitle: ReactNode; children: ReactNode }) {
  return (
    <div className="grid min-h-dvh lg:grid-cols-2">
      <div className="relative hidden overflow-hidden bg-[#0e2a2b] p-12 text-white lg:flex lg:flex-col">
        <div className="pointer-events-none absolute -top-32 -left-32 size-[30rem] rounded-full bg-teal-500/30 blur-3xl" />
        <div className="pointer-events-none absolute -right-20 -bottom-40 size-[26rem] rounded-full bg-emerald-400/20 blur-3xl" />
        <Link to="/" className="relative">
          <Logo light />
        </Link>
        <div className="relative mt-auto max-w-md">
          <motion.h2
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.7 }}
            className="text-[44px] leading-[1.05] font-bold"
          >
            Trusted local repair, on demand.
          </motion.h2>
          <ul className="mt-8 space-y-3 text-white/75">
            {['Rated technicians near you', 'Book in seconds, pay the technician directly', 'Free AI guide for small fixes'].map(
              (t, i) => (
                <motion.li
                  key={t}
                  initial={{ opacity: 0, x: -12 }}
                  animate={{ opacity: 1, x: 0 }}
                  transition={{ delay: 0.3 + i * 0.1 }}
                  className="flex items-center gap-3"
                >
                  <span className="grid size-6 place-items-center rounded-full bg-teal-400/20 text-teal-300">
                    <Check className="size-3.5" strokeWidth={3} />
                  </span>
                  {t}
                </motion.li>
              ),
            )}
          </ul>
        </div>
      </div>
      <div className="flex flex-col px-5 py-8 sm:px-10">
        <Link to="/" className="lg:hidden">
          <Logo />
        </Link>
        <motion.div
          initial={{ opacity: 0, y: 16 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.4 }}
          className="mx-auto my-auto w-full max-w-[420px] py-10"
        >
          <h1 className="text-[32px] font-bold">{title}</h1>
          <p className="mt-2 text-muted">{subtitle}</p>
          <div className="mt-8">{children}</div>
        </motion.div>
      </div>
    </div>
  )
}

function PasswordInput(props: { value: string; onChange: (v: string) => void; error?: string; autoComplete: string; label?: string }) {
  const [show, setShow] = useState(false)
  return (
    <div className="relative">
      <Input
        label={props.label ?? 'Password'}
        type={show ? 'text' : 'password'}
        icon={<Lock className="size-[18px]" />}
        value={props.value}
        onChange={(e) => props.onChange(e.target.value)}
        error={props.error}
        autoComplete={props.autoComplete}
        required
        className="pr-12"
      />
      <button
        type="button"
        onClick={() => setShow((s) => !s)}
        aria-label={show ? 'Hide password' : 'Show password'}
        className="absolute top-[34px] right-2 grid size-9 place-items-center rounded-lg text-muted hover:text-ink"
      >
        {show ? <EyeOff className="size-[18px]" /> : <Eye className="size-[18px]" />}
      </button>
    </div>
  )
}

export function LoginPage() {
  const { login } = useAuth()
  const navigate = useNavigate()
  const location = useLocation()
  const [username, setUsername] = useState('')
  const [password, setPassword] = useState('')
  const [error, setError] = useState('')
  const [busy, setBusy] = useState(false)

  async function submit(e: FormEvent) {
    e.preventDefault()
    setError('')
    setBusy(true)
    try {
      const user = await login(username, password)
      toast.success(`Welcome back, ${user.first_name || user.username}!`)
      const from = (location.state as { from?: string } | null)?.from
      navigate(from && from !== '/' ? from : homeFor(user.role), { replace: true })
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Something went wrong. Please try again.')
    } finally {
      setBusy(false)
    }
  }

  return (
    <AuthLayout
      title="Welcome back"
      subtitle={
        <>
          New to FixIT?{' '}
          <Link to="/register" className="font-semibold text-brand hover:underline">
            Create an account
          </Link>
        </>
      }
    >
      <form onSubmit={submit} className="space-y-5" noValidate>
        <AnimatePresence>
          {error && (
            <motion.p
              role="alert"
              initial={{ opacity: 0, height: 0 }}
              animate={{ opacity: 1, height: 'auto' }}
              exit={{ opacity: 0, height: 0 }}
              className="rounded-xl bg-danger/10 px-4 py-3 text-sm font-semibold text-danger"
            >
              {error}
            </motion.p>
          )}
        </AnimatePresence>
        <Input
          label="Username"
          icon={<UserRound className="size-[18px]" />}
          value={username}
          onChange={(e) => setUsername(e.target.value)}
          autoComplete="username"
          autoCapitalize="none"
          required
        />
        <PasswordInput value={password} onChange={setPassword} autoComplete="current-password" />
        <Button type="submit" size="lg" className="w-full" loading={busy} disabled={!username || !password}>
          Log in
        </Button>
      </form>
    </AuthLayout>
  )
}

function strength(pw: string) {
  let s = 0
  if (pw.length >= 8) s++
  if (pw.length >= 12) s++
  if (/[A-Z]/.test(pw) && /[a-z]/.test(pw)) s++
  if (/\d/.test(pw)) s++
  if (/[^A-Za-z0-9]/.test(pw)) s++
  return Math.min(4, s)
}
const strengthLabel = ['Too short', 'Weak', 'Fair', 'Good', 'Strong']
const strengthColor = ['bg-danger', 'bg-danger', 'bg-amber-500', 'bg-teal-500', 'bg-emerald-500']

export function RegisterPage() {
  const { register } = useAuth()
  const navigate = useNavigate()
  const [params] = useSearchParams()
  const [role, setRole] = useState<Role>(params.get('role') === 'worker' ? 'worker' : 'customer')
  const [form, setForm] = useState({ first_name: '', username: '', phone_number: '', password: '' })
  const [coords, setCoords] = useState<[number, number] | null>(null)
  const [locating, setLocating] = useState(false)
  const [errors, setErrors] = useState<Record<string, string>>({})
  const [formError, setFormError] = useState('')
  const [busy, setBusy] = useState(false)
  const pwScore = strength(form.password)

  const set = (k: keyof typeof form) => (e: { target: { value: string } }) => {
    setForm((f) => ({ ...f, [k]: e.target.value }))
    setErrors((er) => ({ ...er, [k]: '' }))
  }

  async function locate() {
    setLocating(true)
    try {
      setCoords(await currentPosition())
    } catch (e) {
      toast.error((e as Error).message)
    } finally {
      setLocating(false)
    }
  }

  async function submit(e: FormEvent) {
    e.preventDefault()
    const errs: Record<string, string> = {}
    if (form.username.trim().length < 3) errs.username = 'Use at least 3 characters.'
    if (!/^[\w.@+-]+$/.test(form.username.trim())) errs.username = 'Letters, numbers and . @ + - _ only.'
    if (form.password.length < 8) errs.password = 'Use at least 8 characters.'
    if (role === 'worker' && !form.phone_number.trim()) errs.phone_number = 'Customers need a number to reach you.'
    setErrors(errs)
    if (Object.keys(errs).length) return

    setBusy(true)
    setFormError('')
    try {
      const user = await register({
        ...form,
        role,
        ...(coords ? { latitude: coords[0], longitude: coords[1] } : {}),
      })
      toast.success('Account created. Welcome to FixIT!')
      navigate(user.role === 'worker' ? '/worker/services?new=1' : '/explore', { replace: true })
    } catch (err) {
      if (err instanceof ApiError) {
        setErrors(err.fieldErrors)
        if (!Object.keys(err.fieldErrors).length) setFormError(err.message)
      } else setFormError('Something went wrong. Please try again.')
    } finally {
      setBusy(false)
    }
  }

  return (
    <AuthLayout
      title="Create your account"
      subtitle={
        <>
          Already have one?{' '}
          <Link to="/login" className="font-semibold text-brand hover:underline">
            Log in
          </Link>
        </>
      }
    >
      <form onSubmit={submit} className="space-y-5" noValidate>
        <div role="radiogroup" aria-label="I want to" className="grid grid-cols-2 gap-3">
          {(
            [
              { v: 'customer', t: 'Get things fixed', b: 'Find and book technicians', icon: Home },
              { v: 'worker', t: 'Offer my skills', b: 'Get jobs as a technician', icon: Wrench },
            ] as const
          ).map(({ v, t, b, icon: Icon }) => (
            <button
              key={v}
              type="button"
              role="radio"
              aria-checked={role === v}
              onClick={() => setRole(v)}
              className={clsx(
                'relative rounded-2xl border-2 p-4 text-left transition',
                role === v ? 'border-brand bg-brand-soft/60' : 'border-line hover:border-muted/50',
              )}
            >
              <Icon className={clsx('size-6', role === v ? 'text-brand' : 'text-muted')} />
              <p className="mt-3 font-bold">{t}</p>
              <p className="text-xs text-muted">{b}</p>
              {role === v && (
                <motion.span
                  layoutId="role-check"
                  className="absolute top-3 right-3 grid size-5 place-items-center rounded-full bg-brand text-brand-ink"
                >
                  <Check className="size-3" strokeWidth={3.5} />
                </motion.span>
              )}
            </button>
          ))}
        </div>

        {formError && (
          <p role="alert" className="rounded-xl bg-danger/10 px-4 py-3 text-sm font-semibold text-danger">
            {formError}
          </p>
        )}

        <div className="grid gap-5 sm:grid-cols-2">
          <Input label="First name" value={form.first_name} onChange={set('first_name')} autoComplete="given-name" error={errors.first_name} />
          <Input
            label="Username"
            value={form.username}
            onChange={set('username')}
            autoComplete="username"
            autoCapitalize="none"
            error={errors.username}
            required
          />
        </div>
        <Input
          label={role === 'worker' ? 'Phone number' : 'Phone number (optional)'}
          type="tel"
          icon={<Phone className="size-[18px]" />}
          value={form.phone_number}
          onChange={set('phone_number')}
          autoComplete="tel"
          placeholder="09…"
          error={errors.phone_number}
          hint={role === 'customer' ? 'Shared only with technicians you book.' : undefined}
        />
        <div>
          <PasswordInput value={form.password} onChange={(v) => set('password')({ target: { value: v } })} error={errors.password} autoComplete="new-password" />
          {form.password && (
            <div className="mt-2 flex items-center gap-3">
              <div className="flex flex-1 gap-1">
                {[0, 1, 2, 3].map((i) => (
                  <span key={i} className={clsx('h-1.5 flex-1 rounded-full transition', i < pwScore ? strengthColor[pwScore] : 'bg-surface-3')} />
                ))}
              </div>
              <span className="text-xs font-semibold text-muted">{strengthLabel[pwScore]}</span>
            </div>
          )}
        </div>

        <button
          type="button"
          onClick={locate}
          disabled={locating}
          className={clsx(
            'flex w-full items-center gap-3 rounded-xl border border-dashed px-4 py-3 text-left text-sm transition',
            coords ? 'border-emerald-500/60 bg-emerald-500/8' : 'border-line hover:border-brand hover:bg-brand-soft/30',
          )}
        >
          <LocateFixed className={clsx('size-5', coords ? 'text-emerald-600' : 'text-brand', locating && 'animate-pulse')} />
          <span className="flex-1">
            <span className="block font-semibold">{coords ? 'Location added' : locating ? 'Finding you…' : 'Use my location'}</span>
            <span className="text-xs text-muted">
              {coords ? `${coords[0].toFixed(3)}, ${coords[1].toFixed(3)}` : 'Optional — shows distances to technicians'}
            </span>
          </span>
          {coords && <Check className="size-5 text-emerald-600" />}
        </button>

        <Button type="submit" size="lg" className="w-full" loading={busy}>
          Create account
        </Button>
        <p className="text-center text-xs text-muted">By signing up you agree to use FixIT respectfully and honestly.</p>
      </form>
    </AuthLayout>
  )
}
