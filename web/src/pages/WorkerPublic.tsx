import { useNavigate, useParams } from 'react-router'
import { ArrowLeft, BadgeCheck, CalendarDays, Star, Wrench } from 'lucide-react'
import { useRatings, useWorker } from '../lib/queries'
import { displayName, rating, timeAgo } from '../lib/format'
import { ServiceCard } from '../components/ServiceCard'
import { Avatar, ErrorState, Skeleton, Stars } from '../components/ui/primitives'

export default function WorkerPublic() {
  const id = Number(useParams().id)
  const navigate = useNavigate()
  const { data: w, isPending, isError, error, refetch } = useWorker(id)
  const { data: reviews } = useRatings(id)

  if (isError) return <ErrorState message={error.message} onRetry={() => refetch()} />
  if (isPending) return <Skeleton className="h-64 rounded-3xl" />

  const name = displayName(w)
  const stats = [
    { icon: Star, label: 'Rating', value: rating(w.rating) },
    { icon: BadgeCheck, label: 'Jobs done', value: w.completed_jobs },
    { icon: Wrench, label: 'Services', value: w.services.length },
    { icon: CalendarDays, label: 'Member', value: new Date(w.member_since).getFullYear() },
  ]

  return (
    <div>
      <button onClick={() => navigate(-1)} className="mb-4 inline-flex items-center gap-1.5 text-sm font-semibold text-muted hover:text-ink">
        <ArrowLeft className="size-4" /> Back
      </button>
      <section className="card relative overflow-hidden p-6 sm:p-8">
        <div className="hero-glow absolute inset-0" />
        <div className="relative flex flex-col gap-6 sm:flex-row sm:items-center">
          <Avatar name={name} size={88} className="ring-4 ring-surface" />
          <div className="flex-1">
            <h1 className="text-3xl font-bold capitalize">{name}</h1>
            <p className="mt-1 text-muted">@{w.username} · Technician on FixIT</p>
            {w.total_ratings > 0 && (
              <div className="mt-2 flex items-center gap-2">
                <Stars value={w.rating} />
                <span className="text-sm font-semibold">
                  {w.rating.toFixed(1)} · {w.total_ratings} review{w.total_ratings === 1 ? '' : 's'}
                </span>
              </div>
            )}
          </div>
        </div>
        <div className="relative mt-6 grid grid-cols-2 gap-3 sm:grid-cols-4">
          {stats.map(({ icon: Icon, label, value }) => (
            <div key={label} className="rounded-2xl bg-surface-2 p-4">
              <Icon className="size-5 text-brand" />
              <p className="mt-2 font-display text-2xl font-bold">{value}</p>
              <p className="text-xs text-muted">{label}</p>
            </div>
          ))}
        </div>
      </section>

      <h2 className="mt-10 mb-4 text-xl font-bold">Services</h2>
      <div className="grid gap-5 sm:grid-cols-2 xl:grid-cols-3">
        {w.services.map((s, i) => (
          <ServiceCard key={s.id} service={s} index={i} />
        ))}
      </div>

      {!!reviews?.ratings.length && (
        <>
          <h2 className="mt-10 mb-4 text-xl font-bold">What customers say</h2>
          <div className="grid gap-4 md:grid-cols-2">
            {reviews.ratings.map((r) => (
              <figure key={r.id} className="card p-5">
                <Stars value={r.rating} />
                <blockquote className="mt-3 text-[15px]">{r.review || <span className="text-muted italic">No written review</span>}</blockquote>
                <figcaption className="mt-4 flex items-center gap-2 text-sm text-muted">
                  <Avatar name={r.customer_name} size={26} />
                  <span className="font-semibold text-ink capitalize">{r.customer_name.replace(/_/g, ' ')}</span> · {timeAgo(r.created_at)}
                </figcaption>
              </figure>
            ))}
          </div>
        </>
      )}
    </div>
  )
}
