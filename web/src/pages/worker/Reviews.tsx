import { motion } from 'motion/react'
import { MessageSquareText } from 'lucide-react'
import { useAuth } from '../../lib/auth'
import { useRatings } from '../../lib/queries'
import { timeAgo } from '../../lib/format'
import { Avatar, EmptyState, ErrorState, PageHeader, Skeleton, Stars } from '../../components/ui/primitives'

export default function Reviews() {
  const { user } = useAuth()
  const { data, isPending, isError, error, refetch } = useRatings(user?.id ?? 0)

  if (isError) return <ErrorState message={error.message} onRetry={() => refetch()} />

  const dist = [5, 4, 3, 2, 1].map((star) => ({
    star,
    n: data?.ratings.filter((r) => Math.round(r.rating) === star).length ?? 0,
  }))

  return (
    <div>
      <PageHeader title="Reviews" subtitle="What customers say after a completed job." />
      {isPending ? (
        <Skeleton className="h-48" />
      ) : !data.ratings.length ? (
        <EmptyState icon={<MessageSquareText className="size-8" />} title="No reviews yet" body="Complete jobs and customers will be asked to rate your work." />
      ) : (
        <>
          <section className="card grid gap-8 p-6 sm:grid-cols-[200px_1fr] sm:p-8">
            <div className="text-center sm:text-left">
              <p className="font-display text-6xl font-bold">{data.average.toFixed(1)}</p>
              <Stars value={data.average} size={20} className="mt-2" />
              <p className="mt-2 text-sm text-muted">
                {data.total} review{data.total === 1 ? '' : 's'}
              </p>
            </div>
            <ul className="space-y-2.5">
              {dist.map(({ star, n }) => (
                <li key={star} className="flex items-center gap-3 text-sm">
                  <span className="w-8 font-semibold">{star}★</span>
                  <span className="h-2.5 flex-1 overflow-hidden rounded-full bg-surface-3">
                    <motion.span
                      className="block h-full rounded-full bg-accent"
                      initial={{ width: 0 }}
                      animate={{ width: `${data.total ? (n / data.total) * 100 : 0}%` }}
                      transition={{ duration: 0.8, delay: (5 - star) * 0.06 }}
                    />
                  </span>
                  <span className="w-6 text-right text-muted">{n}</span>
                </li>
              ))}
            </ul>
          </section>
          <div className="mt-6 grid gap-4 md:grid-cols-2">
            {data.ratings.map((r, i) => (
              <motion.figure key={r.id} initial={{ opacity: 0, y: 12 }} animate={{ opacity: 1, y: 0 }} transition={{ delay: Math.min(i, 8) * 0.05 }} className="card p-5">
                <div className="flex items-center justify-between">
                  <Stars value={r.rating} />
                  <span className="text-xs text-muted">{timeAgo(r.created_at)}</span>
                </div>
                <blockquote className="mt-3 text-[15px]">{r.review || <span className="text-muted italic">No written review</span>}</blockquote>
                <figcaption className="mt-4 flex items-center gap-2 text-sm font-semibold capitalize">
                  <Avatar name={r.customer_name} size={26} />
                  {r.customer_name.replace(/_/g, ' ')}
                </figcaption>
              </motion.figure>
            ))}
          </div>
        </>
      )}
    </div>
  )
}
