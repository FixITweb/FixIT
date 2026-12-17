import { useNavigate } from 'react-router'
import { AnimatePresence, motion } from 'motion/react'
import clsx from 'clsx'
import { BellOff, CalendarCheck, CalendarX2, CheckCheck, PartyPopper, Sparkles } from 'lucide-react'
import { useAuth } from '../lib/auth'
import { useMarkRead, useNotifications } from '../lib/queries'
import type { Notification } from '../lib/types'
import { timeAgo } from '../lib/format'
import { Button, EmptyState, ErrorState, PageHeader, Skeleton } from '../components/ui/primitives'

function look(n: Notification) {
  const m = n.message.toLowerCase()
  if (m.includes('accepted')) return { icon: CalendarCheck, cls: 'bg-sky-500/12 text-sky-600', title: 'Booking accepted' }
  if (m.includes('completed')) return { icon: PartyPopper, cls: 'bg-emerald-500/12 text-emerald-600', title: 'Job completed' }
  if (m.includes('rejected')) return { icon: CalendarX2, cls: 'bg-rose-500/12 text-rose-600', title: 'Booking declined' }
  if (m.includes('new booking')) return { icon: CalendarCheck, cls: 'bg-amber-500/12 text-amber-600', title: 'New booking request' }
  return { icon: Sparkles, cls: 'bg-brand-soft text-brand', title: 'Match found' }
}

export default function Notifications() {
  const { user } = useAuth()
  const navigate = useNavigate()
  const { data, isPending, isError, error, refetch } = useNotifications()
  const mark = useMarkRead()
  const unread = data?.filter((n) => !n.is_read).length ?? 0

  function open(n: Notification) {
    if (!n.is_read) mark.mutate(n.id)
    const m = n.message.toLowerCase()
    if (user?.role === 'worker') navigate('/worker/jobs')
    else if (m.startsWith('booking')) navigate('/bookings')
    else if (n.service_id) navigate(`/services/${n.service_id}`)
  }

  return (
    <div className="mx-auto max-w-3xl">
      <PageHeader
        title="Notifications"
        subtitle={unread ? `${unread} unread` : "You're all caught up"}
        actions={
          unread > 0 && (
            <Button variant="outline" size="sm" onClick={() => mark.mutate('all')} icon={<CheckCheck className="size-4" />}>
              Mark all read
            </Button>
          )
        }
      />
      {isError ? (
        <ErrorState message={error.message} onRetry={() => refetch()} />
      ) : isPending ? (
        <div className="space-y-3">
          {[0, 1, 2, 3].map((i) => (
            <Skeleton key={i} className="h-20" />
          ))}
        </div>
      ) : !data.length ? (
        <EmptyState icon={<BellOff className="size-8" />} title="No notifications yet" body="Booking updates and request matches will show up here." />
      ) : (
        <ul className="card divide-y divide-line overflow-hidden">
          <AnimatePresence initial={false}>
            {data.map((n, i) => {
              const { icon: Icon, cls, title } = look(n)
              return (
                <motion.li key={n.id} initial={{ opacity: 0 }} animate={{ opacity: 1 }} transition={{ delay: Math.min(i, 10) * 0.03 }}>
                  <button
                    onClick={() => open(n)}
                    className={clsx('flex w-full items-start gap-4 px-5 py-4 text-left transition hover:bg-surface-2', !n.is_read && 'bg-brand-soft/30')}
                  >
                    <span className={clsx('grid size-11 shrink-0 place-items-center rounded-2xl', cls)}>
                      <Icon className="size-5" />
                    </span>
                    <span className="min-w-0 flex-1">
                      <span className="flex items-center gap-2">
                        <span className="font-bold">{title}</span>
                        {!n.is_read && <span className="size-2 rounded-full bg-brand" aria-label="Unread" />}
                      </span>
                      <span className="block truncate text-sm text-muted">
                        {n.service_title ? `${n.service_title} · ` : ''}
                        {n.message}
                      </span>
                    </span>
                    <span className="shrink-0 text-xs text-muted">{timeAgo(n.created_at)}</span>
                  </button>
                </motion.li>
              )
            })}
          </AnimatePresence>
        </ul>
      )}
    </div>
  )
}
