import { useEffect, useRef } from 'react'
import { Link } from 'react-router'
import { animate, motion, useInView } from 'motion/react'
import { toast } from 'sonner'
import { ArrowRight, BriefcaseBusiness, CalendarClock, CheckCircle2, Inbox, Plus, Star, Wallet, X } from 'lucide-react'
import { useAuth } from '../../lib/auth'
import { useBookings, useDashboard, useUpdateBookingStatus } from '../../lib/queries'
import { dateTime, displayName, money, timeAgo } from '../../lib/format'
import { Avatar, Button, ErrorState, Skeleton } from '../../components/ui/primitives'

function CountUp({ value, format = (n: number) => Math.round(n).toLocaleString() }: { value: number; format?: (n: number) => string }) {
  const ref = useRef<HTMLSpanElement>(null)
  const inView = useInView(ref, { once: true })
  useEffect(() => {
    if (!inView || !ref.current) return
    const node = ref.current
    const controls = animate(0, value, { duration: 1.1, ease: [0.22, 1, 0.36, 1], onUpdate: (v) => (node.textContent = format(v)) })
    return () => controls.stop()
  }, [inView, value]) // eslint-disable-line react-hooks/exhaustive-deps
  return <span ref={ref}>{format(0)}</span>
}

export default function Dashboard() {
  const { user } = useAuth()
  const { data: d, isPending, isError, error, refetch } = useDashboard()
  const { data: bookings } = useBookings()
  const update = useUpdateBookingStatus()
  const pending = bookings?.filter((b) => b.status === 'pending') ?? []
  const upcoming = bookings?.filter((b) => b.status === 'accepted') ?? []

  if (isError) return <ErrorState message={error.message} onRetry={() => refetch()} />

  const stats = d
    ? [
        { label: 'Total earnings', value: d.total_earnings, fmt: (n: number) => money(Math.round(n)), icon: Wallet, tone: 'from-teal-500 to-emerald-500' },
        { label: 'Active jobs', value: d.active_bookings, icon: BriefcaseBusiness, tone: 'from-sky-500 to-indigo-500' },
        { label: 'Completed', value: d.completed_bookings, icon: CheckCircle2, tone: 'from-emerald-500 to-lime-500' },
        { label: 'Rating', value: d.rating, fmt: (n: number) => (d.total_ratings ? n.toFixed(1) : '—'), icon: Star, tone: 'from-amber-400 to-orange-500', sub: `${d.total_ratings} reviews` },
      ]
    : []

  const total = d ? d.pending_bookings + d.accepted_bookings + d.completed_bookings + d.rejected_bookings : 0
  const bars = d
    ? [
        { label: 'Pending', n: d.pending_bookings, cls: 'bg-amber-500' },
        { label: 'Accepted', n: d.accepted_bookings, cls: 'bg-sky-500' },
        { label: 'Completed', n: d.completed_bookings, cls: 'bg-emerald-500' },
        { label: 'Declined', n: d.rejected_bookings, cls: 'bg-rose-500' },
      ]
    : []

  const respond = (id: number, status: 'accepted' | 'rejected') =>
    update.mutate(
      { id, status },
      {
        onSuccess: () => toast.success(status === 'accepted' ? 'Accepted — the customer can now call you.' : 'Request declined'),
        onError: (e) => toast.error(e.message),
      },
    )

  return (
    <div>
      <div className="mb-8 flex flex-wrap items-end justify-between gap-4">
        <div>
          <p className="text-sm font-semibold text-brand">Technician dashboard</p>
          <h1 className="mt-1 text-[30px] font-bold sm:text-[36px]">Hello, {user ? displayName(user).split(' ')[0] : ''}</h1>
          <p className="mt-1 text-muted">
            {pending.length ? `You have ${pending.length} new request${pending.length > 1 ? 's' : ''} waiting.` : 'No new requests right now.'}
          </p>
        </div>
        <Link to="/worker/services?new=1">
          <Button icon={<Plus className="size-4" />}>Add service</Button>
        </Link>
      </div>

      <div className="grid grid-cols-2 gap-4 lg:grid-cols-4">
        {isPending
          ? [0, 1, 2, 3].map((i) => <Skeleton key={i} className="h-36" />)
          : stats.map((s, i) => (
              <motion.div
                key={s.label}
                initial={{ opacity: 0, y: 16 }}
                animate={{ opacity: 1, y: 0 }}
                transition={{ delay: i * 0.06 }}
                className="card relative overflow-hidden p-5"
              >
                <div className={`absolute -top-8 -right-8 size-24 rounded-full bg-gradient-to-br ${s.tone} opacity-15 blur-xl`} />
                <span className={`grid size-10 place-items-center rounded-xl bg-gradient-to-br ${s.tone} text-white`}>
                  <s.icon className="size-5" />
                </span>
                <p className="mt-4 font-display text-[28px] leading-none font-bold">
                  <CountUp value={s.value} format={s.fmt} />
                </p>
                <p className="mt-1.5 text-sm text-muted">
                  {s.label}
                  {s.sub && <span className="block text-xs">{s.sub}</span>}
                </p>
              </motion.div>
            ))}
      </div>

      <div className="mt-6 grid gap-6 lg:grid-cols-[1.4fr_1fr]">
        <section className="card p-6">
          <div className="flex items-center justify-between">
            <h2 className="text-lg font-bold">New requests</h2>
            <Link to="/worker/jobs" className="inline-flex items-center gap-1 text-sm font-semibold text-brand hover:underline">
              All jobs <ArrowRight className="size-4" />
            </Link>
          </div>
          {!pending.length ? (
            <div className="flex flex-col items-center py-10 text-center text-muted">
              <Inbox className="size-10 text-line" />
              <p className="mt-3 text-sm">New booking requests will appear here.</p>
            </div>
          ) : (
            <ul className="mt-4 space-y-3">
              {pending.slice(0, 4).map((b) => (
                <motion.li key={b.id} layout className="flex flex-wrap items-center gap-3 rounded-2xl border border-line p-4">
                  <Avatar name={displayName(b.customer)} size={40} />
                  <div className="min-w-[9rem] flex-1">
                    <p className="font-semibold">{b.service.title}</p>
                    <p className="truncate text-sm text-muted capitalize">
                      {displayName(b.customer)} · {b.scheduled_for ? dateTime(b.scheduled_for) : timeAgo(b.created_at)}
                    </p>
                  </div>
                  <div className="flex gap-2">
                    <Button size="sm" variant="ghost" onClick={() => respond(b.id, 'rejected')} aria-label="Decline" icon={<X className="size-4" />} />
                    <Button size="sm" onClick={() => respond(b.id, 'accepted')}>
                      Accept
                    </Button>
                  </div>
                </motion.li>
              ))}
            </ul>
          )}
        </section>

        <section className="space-y-6">
          <div className="card p-6">
            <h2 className="text-lg font-bold">Jobs overview</h2>
            <div className="mt-4 flex h-3 overflow-hidden rounded-full bg-surface-3">
              {bars.map((b) =>
                b.n ? (
                  <motion.span key={b.label} className={b.cls} initial={{ width: 0 }} animate={{ width: `${(b.n / total) * 100}%` }} transition={{ duration: 0.8 }} />
                ) : null,
              )}
            </div>
            <ul className="mt-4 grid grid-cols-2 gap-2 text-sm">
              {bars.map((b) => (
                <li key={b.label} className="flex items-center gap-2">
                  <span className={`size-2.5 rounded-full ${b.cls}`} />
                  <span className="text-muted">{b.label}</span>
                  <span className="ml-auto font-bold">{b.n}</span>
                </li>
              ))}
            </ul>
          </div>
          <div className="card p-6">
            <h2 className="flex items-center gap-2 text-lg font-bold">
              <CalendarClock className="size-5 text-brand" /> Up next
            </h2>
            {!upcoming.length ? (
              <p className="mt-2 text-sm text-muted">No accepted jobs scheduled.</p>
            ) : (
              <ul className="mt-3 space-y-2">
                {upcoming.slice(0, 3).map((b) => (
                  <li key={b.id} className="flex items-center justify-between gap-2 text-sm">
                    <span className="truncate font-semibold">{b.service.title}</span>
                    <span className="shrink-0 text-muted">{b.scheduled_for ? dateTime(b.scheduled_for) : 'Time not set'}</span>
                  </li>
                ))}
              </ul>
            )}
          </div>
        </section>
      </div>
    </div>
  )
}
