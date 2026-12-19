import { lazy, Suspense, useState, type FormEvent } from 'react'
import { Link, useNavigate, useParams } from 'react-router'
import { motion } from 'motion/react'
import { toast } from 'sonner'
import { ArrowLeft, CalendarClock, ChevronRight, MapPin, MessageSquareText, ShieldCheck, Star } from 'lucide-react'
import { useAuth } from '../lib/auth'
import { useBookings, useCreateBooking, useRatings, useService } from '../lib/queries'
import { categoryHue, displayName, distance, money, rating, timeAgo } from '../lib/format'
import { Avatar, Button, CategoryChip, ErrorState, Input, Skeleton, Stars, Textarea } from '../components/ui/primitives'
import { Modal } from '../components/ui/Modal'

const ServicesMap = lazy(() => import('../components/ui/Map').then((m) => ({ default: m.ServicesMap })))

export default function ServiceDetail() {
  const id = Number(useParams().id)
  const navigate = useNavigate()
  const { user } = useAuth()
  const { data: service, isPending, isError, error, refetch } = useService(id)
  const { data: reviews } = useRatings(service?.worker.id ?? 0)
  const { data: bookings } = useBookings()
  const [bookOpen, setBookOpen] = useState(false)

  if (isError) return <ErrorState message={error.message} onRetry={() => refetch()} />
  if (isPending || !service)
    return (
      <div className="space-y-5">
        <Skeleton className="h-56 rounded-3xl" />
        <Skeleton className="h-8 w-2/3" />
        <Skeleton className="h-24" />
      </div>
    )

  const hue = categoryHue(service.category)
  const worker = displayName(service.worker)
  const isCustomer = user?.role === 'customer'
  const active = bookings?.find((b) => b.service.id === service.id && (b.status === 'pending' || b.status === 'accepted'))

  return (
    <div>
      <button onClick={() => navigate(-1)} className="mb-4 inline-flex items-center gap-1.5 text-sm font-semibold text-muted hover:text-ink">
        <ArrowLeft className="size-4" /> Back
      </button>

      <motion.div
        initial={{ opacity: 0, scale: 0.98 }}
        animate={{ opacity: 1, scale: 1 }}
        className="relative overflow-hidden rounded-3xl p-6 text-white sm:p-10"
        style={{ background: `linear-gradient(135deg, oklch(0.62 0.11 ${hue}) 0%, oklch(0.42 0.1 ${hue + 35}) 100%)` }}
      >
        <div className="grid-dots absolute inset-0 opacity-30 mix-blend-overlay" />
        <span className="absolute -right-6 -bottom-14 font-display text-[200px] leading-none font-bold text-white/10">
          {service.category.slice(0, 2).toUpperCase()}
        </span>
        <div className="relative">
          <span className="rounded-full bg-black/20 px-3 py-1 text-xs font-semibold backdrop-blur">{service.category}</span>
          <h1 className="mt-4 max-w-2xl text-[30px] leading-tight font-bold sm:text-[42px]">{service.title}</h1>
          <div className="mt-4 flex flex-wrap items-center gap-x-5 gap-y-2 text-sm text-white/85">
            <span className="inline-flex items-center gap-1.5">
              <Star className="size-4 text-amber-300" fill="currentColor" strokeWidth={0} />
              <strong className="text-white">{rating(service.rating)}</strong>
              {reviews && reviews.total > 0 && <span>({reviews.total} reviews)</span>}
            </span>
            {distance(service.distance) && (
              <span className="inline-flex items-center gap-1.5">
                <MapPin className="size-4" /> {distance(service.distance)} away
              </span>
            )}
            <span>Listed {timeAgo(service.created_at)}</span>
          </div>
        </div>
      </motion.div>

      <div className="mt-6 grid gap-6 lg:grid-cols-[1fr_360px]">
        <div className="space-y-6">
          <section className="card p-6">
            <h2 className="text-lg font-bold">About this service</h2>
            <p className="mt-3 leading-relaxed whitespace-pre-line text-muted">{service.description}</p>
          </section>

          <section className="card overflow-hidden p-2">
            <Suspense fallback={<Skeleton className="h-72" />}>
              <ServicesMap services={[service]} className="h-72" />
            </Suspense>
          </section>

          <section className="card p-6">
            <div className="flex items-center justify-between">
              <h2 className="text-lg font-bold">Reviews</h2>
              {reviews && reviews.total > 0 && (
                <div className="flex items-center gap-2">
                  <Stars value={reviews.average} />
                  <span className="text-sm font-bold">{reviews.average.toFixed(1)}</span>
                </div>
              )}
            </div>
            {!reviews?.ratings.length ? (
              <p className="mt-3 text-sm text-muted">No reviews yet. Reviews come only from customers who completed a job.</p>
            ) : (
              <ul className="mt-4 divide-y divide-line">
                {reviews.ratings.slice(0, 5).map((r) => (
                  <li key={r.id} className="flex gap-3 py-4">
                    <Avatar name={r.customer_name} size={36} />
                    <div className="min-w-0 flex-1">
                      <div className="flex flex-wrap items-center gap-x-2">
                        <p className="font-semibold capitalize">{r.customer_name.replace(/_/g, ' ')}</p>
                        <Stars value={r.rating} size={12} />
                        <span className="text-xs text-muted">{timeAgo(r.created_at)}</span>
                      </div>
                      {r.review && <p className="mt-1 text-[15px] text-muted">{r.review}</p>}
                    </div>
                  </li>
                ))}
              </ul>
            )}
          </section>
        </div>

        <aside className="space-y-4 lg:sticky lg:top-24 lg:self-start">
          <div className="card p-6">
            <p className="text-sm text-muted">Starting from</p>
            <p className="font-display text-4xl font-bold">{money(service.price)}</p>
            <p className="mt-1 text-xs text-muted">Final price agreed with the technician. Pay them directly.</p>
            {isCustomer &&
              (active ? (
                <Link to="/bookings">
                  <Button variant="secondary" size="lg" className="mt-5 w-full">
                    You've booked this · {active.status}
                  </Button>
                </Link>
              ) : (
                <Button size="lg" className="mt-5 w-full" onClick={() => setBookOpen(true)} icon={<CalendarClock className="size-5" />}>
                  Book now
                </Button>
              ))}
            <ul className="mt-5 space-y-2.5 text-sm text-muted">
              <li className="flex items-center gap-2.5">
                <ShieldCheck className="size-4 text-brand" /> Free to cancel until accepted
              </li>
              <li className="flex items-center gap-2.5">
                <MessageSquareText className="size-4 text-brand" /> Phone shared once accepted
              </li>
            </ul>
          </div>

          <Link to={`/workers/${service.worker.id}`} className="card group flex items-center gap-3 p-4 transition hover:shadow-lift">
            <Avatar name={worker} size={48} />
            <div className="min-w-0 flex-1">
              <p className="truncate font-bold capitalize">{worker}</p>
              <p className="text-sm text-muted">View profile & all services</p>
            </div>
            <ChevronRight className="size-5 text-muted transition group-hover:translate-x-0.5" />
          </Link>
          <CategoryChip category={service.category} />
        </aside>
      </div>

      <BookModal open={bookOpen} onClose={() => setBookOpen(false)} serviceId={service.id} title={service.title} worker={worker} />
    </div>
  )
}

function BookModal({ open, onClose, serviceId, title, worker }: { open: boolean; onClose: () => void; serviceId: number; title: string; worker: string }) {
  const navigate = useNavigate()
  const create = useCreateBooking()
  const [note, setNote] = useState('')
  const [when, setWhen] = useState('')
  const minDate = new Date(Date.now() + 30 * 60_000).toISOString().slice(0, 16)

  async function submit(e: FormEvent) {
    e.preventDefault()
    try {
      await create.mutateAsync({
        service_id: serviceId,
        note: note.trim(),
        scheduled_for: when ? new Date(when).toISOString() : null,
      })
      toast.success(`Request sent to ${worker}. You'll be notified when they respond.`)
      onClose()
      navigate('/bookings')
    } catch (err) {
      toast.error((err as Error).message)
    }
  }

  return (
    <Modal open={open} onClose={onClose} title="Book this service" description={title}>
      <form onSubmit={submit} className="space-y-5">
        <Textarea
          label="What's the problem? (optional)"
          placeholder="e.g. The kitchen tap drips and the pipe under the sink leaks."
          value={note}
          onChange={(e) => setNote(e.target.value)}
          maxLength={1000}
          hint="Helps the technician bring the right tools."
        />
        <Input label="Preferred time (optional)" type="datetime-local" min={minDate} value={when} onChange={(e) => setWhen(e.target.value)} />
        <div className="flex justify-end gap-2 pt-2">
          <Button type="button" variant="ghost" onClick={onClose}>
            Cancel
          </Button>
          <Button type="submit" loading={create.isPending}>
            Send booking request
          </Button>
        </div>
      </form>
    </Modal>
  )
}
