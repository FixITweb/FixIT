import { useState, type FormEvent } from 'react'
import { useSearchParams } from 'react-router'
import { AnimatePresence, motion } from 'motion/react'
import { toast } from 'sonner'
import { ClipboardList, Plus, Trash2 } from 'lucide-react'
import { ApiError } from '../../lib/api'
import { useCategories, useCreateRequest, useDeleteRequest, useRequests } from '../../lib/queries'
import { money, timeAgo } from '../../lib/format'
import { Button, CategoryChip, EmptyState, ErrorState, Input, PageHeader, Skeleton, Textarea } from '../../components/ui/primitives'
import { Modal } from '../../components/ui/Modal'

const statusInfo = {
  waiting: { label: 'Looking for a match', cls: 'bg-amber-500/12 text-amber-700 dark:text-amber-300' },
  matched: { label: 'Match found — check notifications', cls: 'bg-emerald-500/12 text-emerald-700 dark:text-emerald-300' },
  completed: { label: 'Completed', cls: 'bg-surface-3 text-muted' },
}

export default function Requests() {
  const [params, setParams] = useSearchParams()
  const { data, isPending, isError, error, refetch } = useRequests()
  const del = useDeleteRequest()
  const open = params.get('new') === '1'
  const setOpen = (v: boolean) => setParams(v ? { new: '1' } : {}, { replace: true })

  return (
    <div>
      <PageHeader
        title="My requests"
        subtitle="Can't find what you need? Post it — we'll notify you when a technician offers it."
        actions={
          <Button onClick={() => setOpen(true)} icon={<Plus className="size-4" />}>
            New request
          </Button>
        }
      />
      {isError ? (
        <ErrorState message={error.message} onRetry={() => refetch()} />
      ) : isPending ? (
        <div className="grid gap-4 md:grid-cols-2">
          {[0, 1].map((i) => (
            <Skeleton key={i} className="h-40" />
          ))}
        </div>
      ) : !data.length ? (
        <EmptyState
          icon={<ClipboardList className="size-8" />}
          title="No requests yet"
          body="Describe the job and your budget. When a matching service appears, you'll get a notification."
          action={<Button onClick={() => setOpen(true)}>Post your first request</Button>}
        />
      ) : (
        <motion.div layout className="grid gap-4 md:grid-cols-2">
          <AnimatePresence mode="popLayout">
            {data.map((r) => (
              <motion.article
                key={r.id}
                layout
                initial={{ opacity: 0, y: 12 }}
                animate={{ opacity: 1, y: 0 }}
                exit={{ opacity: 0, scale: 0.95 }}
                className="card flex min-w-0 flex-col p-5"
              >
                <div className="flex items-start justify-between gap-3">
                  <h3 className="text-lg font-bold">{r.title}</h3>
                  <span className="font-display text-lg font-bold whitespace-nowrap">{money(r.budget)}</span>
                </div>
                <p className="mt-1.5 line-clamp-3 text-sm text-muted">{r.description}</p>
                <div className="mt-auto flex flex-wrap items-center justify-between gap-2 pt-4">
                  <div className="flex flex-wrap items-center gap-2">
                    <CategoryChip category={r.category} />
                    <span className={`rounded-full px-2.5 py-1 text-xs font-semibold ${statusInfo[r.status].cls}`}>{statusInfo[r.status].label}</span>
                  </div>
                  <div className="flex items-center gap-1">
                    <span className="text-xs text-muted">{timeAgo(r.created_at)}</span>
                    <Button
                      variant="ghost"
                      size="icon"
                      aria-label={`Delete request ${r.title}`}
                      onClick={() => del.mutate(r.id, { onSuccess: () => toast.success('Request deleted'), onError: (e) => toast.error(e.message) })}
                    >
                      <Trash2 className="size-4" />
                    </Button>
                  </div>
                </div>
              </motion.article>
            ))}
          </AnimatePresence>
        </motion.div>
      )}
      <NewRequestModal open={open} onClose={() => setOpen(false)} />
    </div>
  )
}

function NewRequestModal({ open, onClose }: { open: boolean; onClose: () => void }) {
  const create = useCreateRequest()
  const { data: categories } = useCategories()
  const empty = { title: '', description: '', category: '', budget: '' }
  const [f, setF] = useState(empty)
  const [errors, setErrors] = useState<Record<string, string>>({})

  async function submit(e: FormEvent) {
    e.preventDefault()
    const errs: Record<string, string> = {}
    if (!f.title.trim()) errs.title = 'Give it a short title.'
    if (!f.description.trim()) errs.description = 'Describe what needs doing.'
    if (!f.category.trim()) errs.category = 'Pick or type a category.'
    if (f.budget === '' || Number(f.budget) < 0) errs.budget = 'Enter your budget.'
    setErrors(errs)
    if (Object.keys(errs).length) return
    try {
      const r = await create.mutateAsync({ ...f, budget: Number(f.budget) })
      toast.success(r.status === 'matched' ? 'Posted — we already found a match! Check notifications.' : "Posted. We'll notify you when a match appears.")
      setF(empty)
      onClose()
    } catch (err) {
      if (err instanceof ApiError && Object.keys(err.fieldErrors).length) setErrors(err.fieldErrors)
      else toast.error((err as Error).message)
    }
  }

  return (
    <Modal open={open} onClose={onClose} title="Post a request" description="Tell technicians what you need.">
      <form onSubmit={submit} className="space-y-4" noValidate>
        <Input label="Title" placeholder="e.g. Fix leaking bathroom pipe" value={f.title} onChange={(e) => setF({ ...f, title: e.target.value })} error={errors.title} maxLength={255} />
        <Textarea label="Details" placeholder="What's wrong, where, any brand or model…" value={f.description} onChange={(e) => setF({ ...f, description: e.target.value })} error={errors.description} />
        <div className="grid gap-4 sm:grid-cols-2">
          <div>
            <Input label="Category" list="req-categories" placeholder="Plumbing" value={f.category} onChange={(e) => setF({ ...f, category: e.target.value })} error={errors.category} maxLength={100} />
            <datalist id="req-categories">
              {categories?.map((c) => <option key={c} value={c} />)}
            </datalist>
          </div>
          <Input label="Budget" type="number" min={0} inputMode="decimal" placeholder="20" value={f.budget} onChange={(e) => setF({ ...f, budget: e.target.value })} error={errors.budget} />
        </div>
        <div className="flex justify-end gap-2 pt-2">
          <Button type="button" variant="ghost" onClick={onClose}>
            Cancel
          </Button>
          <Button type="submit" loading={create.isPending}>
            Post request
          </Button>
        </div>
      </form>
    </Modal>
  )
}
