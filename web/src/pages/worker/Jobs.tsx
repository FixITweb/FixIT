import { useState } from 'react'
import { AnimatePresence, motion } from 'motion/react'
import { toast } from 'sonner'
import { BriefcaseBusiness, CalendarClock, Check, MapPin, Phone, X } from 'lucide-react'
import { useBookings, useUpdateBookingStatus } from '../../lib/queries'
import type { Booking, BookingStatus } from '../../lib/types'
import { dateTime, displayName, money, timeAgo } from '../../lib/format'
import { Avatar, Button, EmptyState, ErrorState, PageHeader, Segmented, Skeleton, StatusBadge } from '../../components/ui/primitives'
import { ConfirmDialog } from '../../components/ui/Modal'

type Tab = 'pending' | 'accepted' | 'completed' | 'rejected'

export default function Jobs() {
  const { data, isPending, isError, error, refetch } = useBookings()
  const [tab, setTab] = useState<Tab>('pending')
  const [confirm, setConfirm] = useState<{ b: Booking; status: BookingStatus } | null>(null)
  const update = useUpdateBookingStatus()
  const by = (s: Tab) => data?.filter((b) => b.status === s) ?? []
  const list = by(tab)

  const go = (b: Booking, status: BookingStatus) =>
    update.mutate(
      { id: b.id, status },
      {
        onSuccess: () =>
          toast.success(
            status === 'accepted' ? 'Job accepted. The customer can now see your number.' : status === 'completed' ? 'Marked complete — nice work!' : 'Job declined',
          ),
        onError: (e) => toast.error(e.message),
      },
    )

  return (
    <div>
      <PageHeader title="Jobs" subtitle="Accept new requests, call customers and mark work complete." />
      <Segmented
        value={tab}
        onChange={setTab}
        options={[
          { value: 'pending', label: 'New', count: by('pending').length },
          { value: 'accepted', label: 'In progress', count: by('accepted').length },
          { value: 'completed', label: 'Completed' },
          { value: 'rejected', label: 'Declined' },
        ]}
      />
      <div className="mt-6">
        {isError ? (
          <ErrorState message={error.message} onRetry={() => refetch()} />
        ) : isPending ? (
          <div className="grid gap-4 md:grid-cols-2">
            {[0, 1, 2, 3].map((i) => (
              <Skeleton key={i} className="h-48" />
            ))}
          </div>
        ) : !list.length ? (
          <EmptyState
            icon={<BriefcaseBusiness className="size-8" />}
            title={tab === 'pending' ? 'No new requests' : 'Nothing here yet'}
            body={tab === 'pending' ? "When customers book your services, you'll see them here." : undefined}
          />
        ) : (
          <motion.ul layout className="grid gap-4 md:grid-cols-2">
            <AnimatePresence mode="popLayout">
              {list.map((b) => {
                const customer = displayName(b.customer)
                return (
                  <motion.li
                    key={b.id}
                    layout
                    initial={{ opacity: 0, y: 12 }}
                    animate={{ opacity: 1, y: 0 }}
                    exit={{ opacity: 0, scale: 0.95 }}
                    className="card flex min-w-0 flex-col p-5"
                  >
                    <div className="flex items-start justify-between gap-3">
                      <div className="flex min-w-0 items-center gap-3">
                        <Avatar name={customer} size={44} />
                        <div className="min-w-0">
                          <p className="truncate font-bold capitalize">{customer}</p>
                          <p className="text-xs text-muted">Requested {timeAgo(b.created_at)}</p>
                        </div>
                      </div>
                      <StatusBadge status={b.status} />
                    </div>
                    <div className="mt-4 rounded-xl bg-surface-2 p-3.5">
                      <div className="flex items-center justify-between gap-2">
                        <p className="truncate font-semibold">{b.service.title}</p>
                        <p className="font-display font-bold">{money(b.service.price)}</p>
                      </div>
                      {b.scheduled_for && (
                        <p className="mt-2 flex items-center gap-1.5 text-sm font-semibold text-brand">
                          <CalendarClock className="size-4" /> {dateTime(b.scheduled_for)}
                        </p>
                      )}
                      {b.note && <p className="mt-2 text-sm text-muted">“{b.note}”</p>}
                    </div>
                    <div className="mt-auto flex flex-wrap items-center gap-2 pt-4">
                      {b.customerPhone && (b.status === 'accepted' || b.status === 'pending') && (
                        <a href={`tel:${b.customerPhone}`}>
                          <Button size="sm" variant="outline" icon={<Phone className="size-4" />}>
                            {b.customerPhone}
                          </Button>
                        </a>
                      )}
                      {b.customer.latitude != null && b.customer.longitude != null && b.status === 'accepted' && (
                        <a href={`https://www.google.com/maps/dir/?api=1&destination=${b.customer.latitude},${b.customer.longitude}`} target="_blank" rel="noreferrer">
                          <Button size="sm" variant="outline" icon={<MapPin className="size-4" />}>
                            Directions
                          </Button>
                        </a>
                      )}
                      <span className="flex-1" />
                      {b.status === 'pending' && (
                        <>
                          <Button size="sm" variant="ghost" onClick={() => go(b, 'rejected')} icon={<X className="size-4" />}>
                            Decline
                          </Button>
                          <Button size="sm" onClick={() => go(b, 'accepted')} icon={<Check className="size-4" />}>
                            Accept
                          </Button>
                        </>
                      )}
                      {b.status === 'accepted' && (
                        <>
                          <Button size="sm" variant="ghost" onClick={() => setConfirm({ b, status: 'rejected' })}>
                            Cancel job
                          </Button>
                          <Button size="sm" onClick={() => setConfirm({ b, status: 'completed' })} icon={<Check className="size-4" />}>
                            Mark complete
                          </Button>
                        </>
                      )}
                    </div>
                  </motion.li>
                )
              })}
            </AnimatePresence>
          </motion.ul>
        )}
      </div>
      <ConfirmDialog
        open={!!confirm}
        onClose={() => setConfirm(null)}
        title={confirm?.status === 'completed' ? 'Mark this job complete?' : 'Cancel this accepted job?'}
        body={
          confirm?.status === 'completed'
            ? 'The customer will be asked to rate your work. This can’t be undone.'
            : 'The customer will be told the job was declined. This can’t be undone.'
        }
        confirmLabel={confirm?.status === 'completed' ? 'Mark complete' : 'Cancel job'}
        danger={confirm?.status === 'rejected'}
        onConfirm={() => {
          if (confirm) go(confirm.b, confirm.status)
          setConfirm(null)
        }}
      />
    </div>
  )
}
