import { Link, NavLink, Outlet, useLocation } from 'react-router'
import { AnimatePresence, motion } from 'motion/react'
import clsx from 'clsx'
import {
  Bell,
  BriefcaseBusiness,
  CalendarCheck,
  ClipboardList,
  Compass,
  LayoutDashboard,
  LogOut,
  Moon,
  Sparkles,
  Star,
  Sun,
  UserRound,
  Wrench,
} from 'lucide-react'
import { useAuth } from '../../lib/auth'
import { useNotifications } from '../../lib/queries'
import { useTheme } from '../../lib/theme'
import { displayName } from '../../lib/format'
import { Avatar } from '../ui/primitives'

export function Logo({ className, light }: { className?: string; light?: boolean }) {
  return (
    <span className={clsx('inline-flex items-center gap-2.5', className)}>
      <span className="grid size-9 place-items-center rounded-xl bg-gradient-to-br from-teal-400 to-teal-700 text-white shadow-[0_6px_16px_-6px_#0f766e]">
        <Wrench className="size-[18px]" strokeWidth={2.5} />
      </span>
      <span className={clsx('font-display text-[22px] font-bold tracking-tight', light ? 'text-white' : 'text-ink')}>
        Fix<span className={light ? 'text-teal-300' : 'text-brand'}>IT</span>
      </span>
    </span>
  )
}

const customerNav = [
  { to: '/explore', label: 'Explore', icon: Compass },
  { to: '/bookings', label: 'Bookings', icon: CalendarCheck },
  { to: '/requests', label: 'Requests', icon: ClipboardList },
  { to: '/guide', label: 'AI Guide', icon: Sparkles },
  { to: '/profile', label: 'Profile', icon: UserRound },
]

const workerNav = [
  { to: '/worker', label: 'Dashboard', icon: LayoutDashboard, end: true },
  { to: '/worker/jobs', label: 'Jobs', icon: BriefcaseBusiness },
  { to: '/worker/services', label: 'Services', icon: Wrench },
  { to: '/worker/reviews', label: 'Reviews', icon: Star },
  { to: '/profile', label: 'Profile', icon: UserRound },
]

function ThemeButton() {
  const { theme, toggle } = useTheme()
  return (
    <button
      onClick={toggle}
      aria-label={theme === 'dark' ? 'Switch to light mode' : 'Switch to dark mode'}
      className="grid size-10 place-items-center rounded-xl text-muted transition hover:bg-surface-2 hover:text-ink"
    >
      <AnimatePresence mode="wait" initial={false}>
        <motion.span
          key={theme}
          initial={{ rotate: -90, opacity: 0 }}
          animate={{ rotate: 0, opacity: 1 }}
          exit={{ rotate: 90, opacity: 0 }}
          transition={{ duration: 0.18 }}
        >
          {theme === 'dark' ? <Sun className="size-5" /> : <Moon className="size-5" />}
        </motion.span>
      </AnimatePresence>
    </button>
  )
}

function BellButton() {
  const { data } = useNotifications()
  const unread = data?.filter((n) => !n.is_read).length ?? 0
  return (
    <Link
      to="/notifications"
      aria-label={unread ? `Notifications, ${unread} unread` : 'Notifications'}
      className="relative grid size-10 place-items-center rounded-xl text-muted transition hover:bg-surface-2 hover:text-ink"
    >
      <Bell className="size-5" />
      <AnimatePresence>
        {unread > 0 && (
          <motion.span
            initial={{ scale: 0 }}
            animate={{ scale: 1 }}
            exit={{ scale: 0 }}
            className="absolute top-1 right-1 grid h-[18px] min-w-[18px] place-items-center rounded-full bg-danger px-1 text-[10px] font-bold text-white ring-2 ring-surface"
          >
            {unread > 9 ? '9+' : unread}
          </motion.span>
        )}
      </AnimatePresence>
    </Link>
  )
}

export function AppShell() {
  const { user, logout } = useAuth()
  const location = useLocation()
  const nav = user?.role === 'worker' ? workerNav : customerNav
  const name = user ? displayName(user) : ''

  return (
    <div className="min-h-dvh lg:grid lg:grid-cols-[268px_1fr]">
      {/* Desktop sidebar */}
      <aside className="sticky top-0 hidden h-dvh flex-col border-r border-line bg-surface/70 px-4 py-6 backdrop-blur lg:flex">
        <Link to="/" className="px-2">
          <Logo />
        </Link>
        <nav className="mt-10 flex flex-col gap-1" aria-label="Main">
          {nav.map(({ to, label, icon: Icon, ...rest }) => (
            <NavLink
              key={to}
              to={to}
              end={'end' in rest}
              className={({ isActive }) =>
                clsx(
                  'group relative flex h-11 items-center gap-3 rounded-xl px-3 text-[15px] font-semibold transition',
                  isActive ? 'text-brand' : 'text-muted hover:bg-surface-2 hover:text-ink',
                )
              }
            >
              {({ isActive }) => (
                <>
                  {isActive && (
                    <motion.span
                      layoutId="nav-pill"
                      className="absolute inset-0 rounded-xl bg-brand-soft"
                      transition={{ type: 'spring', stiffness: 500, damping: 38 }}
                    />
                  )}
                  <Icon className="relative size-5" />
                  <span className="relative">{label}</span>
                </>
              )}
            </NavLink>
          ))}
        </nav>
        <div className="mt-auto">
          <div className="card flex items-center gap-3 p-3">
            <Avatar name={name} size={40} />
            <div className="min-w-0 flex-1">
              <p className="truncate text-sm font-bold capitalize">{name}</p>
              <p className="text-xs text-muted">{user?.role === 'worker' ? 'Technician' : 'Customer'}</p>
            </div>
            <button
              onClick={logout}
              aria-label="Log out"
              className="grid size-9 place-items-center rounded-lg text-muted hover:bg-danger/10 hover:text-danger"
            >
              <LogOut className="size-[18px]" />
            </button>
          </div>
        </div>
      </aside>

      <div className="flex min-w-0 flex-col">
        {/* Top bar */}
        <header className="sticky top-0 z-30 border-b border-line/70 bg-bg/80 backdrop-blur-xl">
          <div className="mx-auto flex h-16 max-w-6xl items-center justify-between gap-3 px-4 sm:px-6 lg:px-10">
            <Link to="/" className="lg:hidden">
              <Logo />
            </Link>
            <p className="hidden text-sm text-muted lg:block">
              {greeting()}, <span className="font-semibold text-ink capitalize">{name}</span>
            </p>
            <div className="flex items-center gap-1">
              <ThemeButton />
              <BellButton />
            </div>
          </div>
        </header>

        <main className="mx-auto w-full max-w-6xl flex-1 px-4 pt-6 pb-28 sm:px-6 lg:px-10 lg:pt-10 lg:pb-16">
          <AnimatePresence mode="wait">
            <motion.div
              key={location.pathname}
              initial={{ opacity: 0, y: 10 }}
              animate={{ opacity: 1, y: 0 }}
              exit={{ opacity: 0, y: -6 }}
              transition={{ duration: 0.22, ease: [0.22, 1, 0.36, 1] }}
            >
              <Outlet />
            </motion.div>
          </AnimatePresence>
        </main>
      </div>

      {/* Mobile bottom nav */}
      <nav
        aria-label="Main"
        className="fixed inset-x-3 bottom-3 z-40 flex justify-between rounded-2xl border border-line bg-surface/90 p-1.5 shadow-lift backdrop-blur-xl lg:hidden"
        style={{ marginBottom: 'env(safe-area-inset-bottom)' }}
      >
        {nav.map(({ to, label, icon: Icon, ...rest }) => (
          <NavLink
            key={to}
            to={to}
            end={'end' in rest}
            className={({ isActive }) =>
              clsx(
                'relative flex flex-1 flex-col items-center gap-0.5 rounded-xl py-2 text-[11px] font-semibold transition',
                isActive ? 'text-brand' : 'text-muted',
              )
            }
          >
            {({ isActive }) => (
              <>
                {isActive && (
                  <motion.span
                    layoutId="mobile-pill"
                    className="absolute inset-0 rounded-xl bg-brand-soft"
                    transition={{ type: 'spring', stiffness: 500, damping: 38 }}
                  />
                )}
                <Icon className="relative size-[22px]" />
                <span className="relative">{label}</span>
              </>
            )}
          </NavLink>
        ))}
      </nav>
    </div>
  )
}

function greeting() {
  const h = new Date().getHours()
  return h < 12 ? 'Good morning' : h < 18 ? 'Good afternoon' : 'Good evening'
}
