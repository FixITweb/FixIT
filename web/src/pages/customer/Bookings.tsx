import { useState } from 'react'
import { Link } from 'react-router'
import { AnimatePresence, motion } from 'motion/react'
import clsx from 'clsx'
import { toast } from 'sonner'
import { CalendarClock, CalendarX2, Check, Phone, Star, Trash2 } from 'lucide-react'
import { useBookings, useCancelBooking, useRateWorker } from '../../lib/queries'
import type { Booking } from '../../lib/types'
import { dateTime, displayName, money, timeAgo } from '../../lib/format'
import { Avatar, Button, EmptyState, ErrorState, PageHeader, Segmented, Skeleton, StatusBadge, Textarea } from '../../components/ui/primitives'
import { ConfirmDialog, Modal } from '../../components/ui/Modal'

type Tab = 'active' | 'completed' | 'declined'

export default function Bookings() {
  const { data, isPending, isError, error, refetch } = useBookings()
  const [tab, setTab] = useState<Tab>('active')
  const [cancelling, setCancelling] = useState<Booking | null>(null)
  const [rating, setRating] = useState<Booking | null>(null)
  const cancel = useCancelBooking()

  const groups = {
    active: data?.filter((b) => b.status === 'pending' || b.status === 'accepted') ?? [],
    completed: data?.filter((b) => b.status === 'completed') ?? [],
    declined: data?.filter((b) => b.status === 'rejected') ?? [],
  }
  const list = groups[tab]
  const toRate = groups.completed.filter((b) => !b.is_rated).length

  return (
    <div>
      <PageHeader title="My bookings" subtitle="Track requests, call your technician and leave reviews." />
      <Segmented
        value={tab}
        onChange={setTab}
        options={[
          { value: 'active', label: 'Active', count: groups.active.length },
          { value: 'completed', label: 'Completed', count: toRate },
          { value: 'declined', label: 'Declined' },
        ]}
      />

      <div className="mt-6">
        {isError ? (
          <ErrorState message={error.message} onRetry={() => refetch()} />
        ) : isPending ? (
          <div className="space-y-4">
            {[0, 1, 2].map((i) => (
              <Skeleton key={i} className="h-40" />
            ))}
          </div>
        ) : !list.length ? (
          <EmptyState
            icon={<CalendarX2 className="size-8" />}
            title={tab === 'active' ? 'No active bookings' : tab === 'completed' ? 'No completed jobs yet' : 'Nothing declined'}
            body={tab === 'active' ? 'Find a technician and book in a few taps.' : undefined}
            action={
              tab === 'active' && (
                <Link to="/explore">
                  <Button>Explore services</Button>
                </Link>
              )
            }
          />
        ) : (
          <motion.ul layout className="space-y-4">
            <AnimatePresence mode="popLayout">
              {list.map((b) => (
                <BookingCard key={b.id} booking={b} onCancel={() => setCancelling(b)} onRate={() => setRating(b)} />
              ))}
            </AnimatePresence>
          </motion.ul>
        )}
      </div>

      <ConfirmDialog
        open={!!cancelling}
        onClose={() => setCancelling(null)}
        title={cancelling?.status === 'rejected' ? 'Remove this booking?' : 'Cancel this booking?'}
        body={`${cancelling?.service.title ?? ''} — the technician will no longer see this request.`}
        confirmLabel={cancelling?.status === 'rejected' ? 'Remove' : 'Cancel booking'}
        danger
        loading={cancel.isPending}
        onConfirm={() => {
          if (!cancelling) return
          const b = cancelling
          setCancelling(null)
          cancel.mutate(b.id, {
            onSuccess: () => toast.success('Booking cancelled'),
            onError: (e) => toast.error(e.message),
          })
        }}
      />
      <RateModal booking={rating} onClose={() => setRating(null)} />
    </div>
  )
}

const STEPS = ['Requested', 'Accepted', 'Completed'] as const

function Timeline({ status }: { status: Booking['status'] }) {
  const reached = status === 'completed' ? 3 : status === 'accepted' ? 2 : 1
  if (status === 'rejected') return null
  return (
    <ol className="flex items-center gap-2" aria-label="Progress">
      {STEPS.map((s, i) => {
        const done = i < reached
        return (
          <li key={s} className="flex flex-1 items-center gap-2">
            <span
              className={clsx(
                'grid size-6 shrink-0 place-items-center rounded-full text-[11px] font-bold transition',
                done ? 'bg-brand text-brand-ink' : 'bg-surface-3 text-muted',
              )}
            >
              {done ? <Check className="size-3.5" strokeWidth={3} /> : i + 1}
            </span>
            <span className={clsx('hidden text-xs font-semibold sm:inline', done ? 'text-ink' : 'text-muted')}>{s}</span>
            {i < STEPS.length - 1 && (
              <span className="h-0.5 flex-1 overflow-hidden rounded-full bg-surface-3">
                <motion.span
                  className="block h-full bg-brand"
                  initial={{ width: 0 }}
                  animate={{ width: i + 1 < reached ? '100%' : '0%' }}
                  transition={{ duration: 0.6, delay: 0.1 }}
                />
              </span>
            )}
          </li>
        )
      })}
    </ol>
  )
}

function BookingCard({ booking: b, onCancel, onRate }: { booking: Booking; onCancel: () => void; onRate: () => void }) {
  const worker = displayName(b.service.worker)
  return (
    <motion.li
      layout
      initial={{ opacity: 0, y: 12 }}
      animate={{ opacity: 1, y: 0 }}
      exit={{ opacity: 0, x: -40, transition: { duration: 0.2 } }}
      className="card p-5"
    >
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div className="min-w-0">
          <Link to={`/services/${b.service.id}`} className="text-lg font-bold hover:text-brand">
            {b.service.title}
          </Link>
          <p className="mt-0.5 text-sm text-muted">
            {b.service.category} · booked {timeAgo(b.created_at)}
          </p>
        </div>
        <div className="flex items-center gap-3">
          <span className="font-display text-xl font-bold">{money(b.service.price)}</span>
          <StatusBadge status={b.status} />
        </div>
      </div>

      <div className="mt-4">
        <Timeline status={b.status} />
      </div>

      {(b.note || b.scheduled_for) && (
        <div className="mt-4 space-y-1.5 rounded-xl bg-surface-2 p-3.5 text-sm">
          {b.scheduled_for && (
            <p className="flex items-center gap-2 font-semibold">
              <CalendarClock className="size-4 text-brand" /> {dateTime(b.scheduled_for)}
            </p>
          )}
          {b.note && <p className="text-muted">“{b.note}”</p>}
        </div>
      )}

      <div className="mt-4 flex flex-wrap items-center justify-between gap-3 border-t border-line pt-4">
        <Link to={`/workers/${b.service.worker.id}`} className="flex items-center gap-2.5">
          <Avatar name={worker} size={34} />
          <div>
            <p className="text-sm font-semibold capitalize">{worker}</p>
            <p className="text-xs text-muted">{b.status === 'accepted' && b.workerPhone ? b.workerPhone : 'Technician'}</p>
          </div>
        </Link>
        <div className="flex gap-2">
          {b.status === 'accepted' && b.workerPhone && (
            <a href={`tel:${b.workerPhone}`}>
              <Button size="sm" icon={<Phone className="size-4" />}>
                Call
              </Button>
            </a>
          )}
          {b.status === 'completed' && !b.is_rated && (
            <Button size="sm" onClick={onRate} icon={<Star className="size-4" />}>
              Rate {worker.split(' ')[0]}
            </Button>
          )}
          {b.status === 'completed' && b.is_rated && <span className="text-sm font-semibold text-success">Thanks for rating ✓</span>}
          {(b.status === 'pending' || b.status === 'rejected') && (
            <Button size="sm" variant="danger" onClick={onCancel} icon={<Trash2 className="size-4" />}>
              {b.status === 'pending' ? 'Cancel' : 'Remove'}
            </Button>
          )}
        </div>
      </div>
    </motion.li>
  )
}

const LABELS = ['', 'Poor', 'Fair', 'Good', 'Great', 'Excellent']

function RateModal({ booking, onClose }: { booking: Booking | null; onClose: () => void }) {
  const [stars, setStars] = useState(0)
  const [hover, setHover] = useState(0)
  const [review, setReview] = useState('')
  const rate = useRateWorker()
  const shown = hover || stars

  const close = () => {
    setStars(0)
    setReview('')
    onClose()
  }

  return (
    <Modal open={!!booking} onClose={close} title="How did it go?" description={booking ? `${booking.service.title} with ${displayName(booking.service.worker)}` : ''}>
      <div className="flex flex-col items-center py-2">
        <div className="flex gap-1" onMouseLeave={() => setHover(0)} role="radiogroup" aria-label="Rating">
          {[1, 2, 3, 4, 5].map((i) => (
            <motion.button
              key={i}
              type="button"
              role="radio"
              aria-checked={stars === i}
              aria-label={`${i} star${i > 1 ? 's' : ''}`}
              whileHover={{ scale: 1.15 }}
              whileTap={{ scale: 0.9 }}
              onMouseEnter={() => setHover(i)}
              onClick={() => setStars(i)}
              className="p-1"
            >
              <Star className={clsx('size-10 transition-colors', i <= shown ? 'text-accent' : 'text-line')} fill="currentColor" strokeWidth={0} />
            </motion.button>
          ))}
        </div>
        <p className="mt-2 h-6 font-semibold text-muted">{LABELS[shown]}</p>
      </div>
      <Textarea label="Write a review (optional)" placeholder="What went well? Would you book again?" value={review} onChange={(e) => setReview(e.target.value)} maxLength={2000} />
      <div className="mt-5 flex justify-end gap-2">
        <Button variant="ghost" onClick={close}>
          Later
        </Button>
        <Button
          disabled={!stars}
          loading={rate.isPending}
          onClick={() =>
            booking &&
            rate.mutate(
              { worker_id: booking.service.worker.id, rating: stars, review: review.trim() },
              {
                onSuccess: () => {
                  toast.success('Thanks! Your review helps others choose.')
                  close()
                },
                onError: (e) => toast.error(e.message),
              },
            )
          }
        >
          Submit review
        </Button>
      </div>
    </Modal>
  )
}
