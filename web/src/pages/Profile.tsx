import { lazy, Suspense, useState, type FormEvent } from 'react'
import { toast } from 'sonner'
import { LocateFixed, LogOut, Mail, Moon, Phone, Sun } from 'lucide-react'
import { ApiError } from '../lib/api'
import { useAuth } from '../lib/auth'
import { ADDIS_ABABA, currentPosition } from '../lib/location'
import { useUpdateProfile } from '../lib/queries'
import { useTheme } from '../lib/theme'
import { displayName } from '../lib/format'
import { Avatar, Button, Input, PageHeader, Skeleton } from '../components/ui/primitives'

const LocationPicker = lazy(() => import('../components/ui/Map').then((m) => ({ default: m.LocationPicker })))

export default function Profile() {
  const { user, setUser, logout } = useAuth()
  const { theme, toggle } = useTheme()
  const update = useUpdateProfile()
  const [f, setF] = useState({
    first_name: user?.first_name ?? '',
    last_name: user?.last_name ?? '',
    email: user?.email ?? '',
    phone_number: user?.phone_number ?? '',
  })
  const [pos, setPos] = useState<[number, number]>(
    user?.latitude != null && user?.longitude != null ? [user.latitude, user.longitude] : ADDIS_ABABA,
  )
  const [errors, setErrors] = useState<Record<string, string>>({})
  if (!user) return null
  const name = displayName(user)
  const locationChanged = pos[0] !== user.latitude || pos[1] !== user.longitude

  async function save(e?: FormEvent) {
    e?.preventDefault()
    setErrors({})
    try {
      const updated = await update.mutateAsync({ ...f, latitude: pos[0], longitude: pos[1] })
      setUser(updated)
      toast.success('Profile saved')
    } catch (err) {
      if (err instanceof ApiError) setErrors(err.fieldErrors)
      toast.error((err as Error).message)
    }
  }

  return (
    <div className="mx-auto max-w-4xl">
      <PageHeader title="Profile" subtitle="Your details and preferences." />
      <div className="grid gap-6 lg:grid-cols-[280px_1fr]">
        <aside className="space-y-4">
          <div className="card flex flex-col items-center p-6 text-center">
            <Avatar name={name} size={84} />
            <p className="mt-4 text-xl font-bold capitalize">{name}</p>
            <p className="text-sm text-muted">@{user.username}</p>
            <span className="mt-3 rounded-full bg-brand-soft px-3 py-1 text-xs font-bold text-brand">
              {user.role === 'worker' ? 'Technician' : 'Customer'}
            </span>
            <p className="mt-4 text-xs text-muted">Member since {new Date(user.created_at).toLocaleDateString(undefined, { month: 'long', year: 'numeric' })}</p>
          </div>
          <div className="card divide-y divide-line">
            <button onClick={toggle} className="flex w-full items-center gap-3 px-5 py-4 text-left font-semibold hover:bg-surface-2">
              {theme === 'dark' ? <Sun className="size-5 text-brand" /> : <Moon className="size-5 text-brand" />}
              {theme === 'dark' ? 'Light mode' : 'Dark mode'}
            </button>
            <button onClick={logout} className="flex w-full items-center gap-3 px-5 py-4 text-left font-semibold text-danger hover:bg-danger/5">
              <LogOut className="size-5" /> Log out
            </button>
          </div>
        </aside>

        <form onSubmit={save} className="space-y-6">
          <section className="card space-y-5 p-6">
            <h2 className="text-lg font-bold">Personal details</h2>
            <div className="grid gap-5 sm:grid-cols-2">
              <Input label="First name" value={f.first_name} onChange={(e) => setF({ ...f, first_name: e.target.value })} error={errors.first_name} autoComplete="given-name" />
              <Input label="Last name" value={f.last_name} onChange={(e) => setF({ ...f, last_name: e.target.value })} error={errors.last_name} autoComplete="family-name" />
            </div>
            <Input label="Email" type="email" icon={<Mail className="size-[18px]" />} value={f.email} onChange={(e) => setF({ ...f, email: e.target.value })} error={errors.email} autoComplete="email" />
            <Input
              label="Phone"
              type="tel"
              icon={<Phone className="size-[18px]" />}
              value={f.phone_number}
              onChange={(e) => setF({ ...f, phone_number: e.target.value })}
              error={errors.phone_number}
              hint={user.role === 'worker' ? 'Customers see this once you accept their booking.' : 'Shared only with technicians you book.'}
              autoComplete="tel"
            />
          </section>

          <section className="card space-y-4 p-6">
            <div className="flex flex-wrap items-center justify-between gap-3">
              <div>
                <h2 className="text-lg font-bold">Your location</h2>
                <p className="text-sm text-muted">Used to show distances. Click the map or drag the pin.</p>
              </div>
              <Button
                type="button"
                variant="outline"
                size="sm"
                icon={<LocateFixed className="size-4" />}
                onClick={() =>
                  currentPosition()
                    .then(setPos)
                    .catch((e: Error) => toast.error(e.message))
                }
              >
                Use my location
              </Button>
            </div>
            <Suspense fallback={<Skeleton className="h-64" />}>
              <LocationPicker value={pos} onChange={setPos} />
            </Suspense>
            {errors.latitude && <p className="text-sm text-danger">{errors.latitude}</p>}
          </section>

          <div className="flex items-center justify-end gap-3">
            {locationChanged && <span className="text-sm text-muted">Location changed</span>}
            <Button type="submit" size="lg" loading={update.isPending}>
              Save changes
            </Button>
          </div>
        </form>
      </div>
    </div>
  )
}
