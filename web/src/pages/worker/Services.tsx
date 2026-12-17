import { lazy, Suspense, useEffect, useState, type FormEvent } from 'react'
import { Link, useSearchParams } from 'react-router'
import { AnimatePresence, motion } from 'motion/react'
import { toast } from 'sonner'
import { Eye, LocateFixed, Pencil, Plus, Star, Trash2, Wrench } from 'lucide-react'
import { ApiError } from '../../lib/api'
import { useAuth } from '../../lib/auth'
import { ADDIS_ABABA, currentPosition } from '../../lib/location'
import { useCategories, useDeleteService, useMyServices, useSaveService } from '../../lib/queries'
import type { Service } from '../../lib/types'
import { categoryHue, money, rating } from '../../lib/format'
import { Button, EmptyState, ErrorState, Input, PageHeader, Skeleton, Textarea } from '../../components/ui/primitives'
import { ConfirmDialog, Modal } from '../../components/ui/Modal'

const LocationPicker = lazy(() => import('../../components/ui/Map').then((m) => ({ default: m.LocationPicker })))

export default function Services() {
  const [params, setParams] = useSearchParams()
  const { data, isPending, isError, error, refetch } = useMyServices()
  const del = useDeleteService()
  const [editing, setEditing] = useState<Service | null>(null)
  const [deleting, setDeleting] = useState<Service | null>(null)
  const creating = params.get('new') === '1'
  const formOpen = creating || !!editing

  const closeForm = () => {
    setEditing(null)
    if (creating) setParams({}, { replace: true })
  }

  return (
    <div>
      <PageHeader
        title="My services"
        subtitle="What you offer, your prices and where you work."
        actions={
          <Button onClick={() => setParams({ new: '1' })} icon={<Plus className="size-4" />}>
            Add service
          </Button>
        }
      />
      {isError ? (
        <ErrorState message={error.message} onRetry={() => refetch()} />
      ) : isPending ? (
        <div className="grid gap-4 md:grid-cols-2">
          {[0, 1, 2].map((i) => (
            <Skeleton key={i} className="h-44" />
          ))}
        </div>
      ) : !data.length ? (
        <EmptyState
          icon={<Wrench className="size-8" />}
          title="List your first service"
          body="Customers nearby can find and book you as soon as it's listed."
          action={<Button onClick={() => setParams({ new: '1' })}>Add a service</Button>}
        />
      ) : (
        <motion.div layout className="grid gap-4 md:grid-cols-2">
          <AnimatePresence mode="popLayout">
            {data.map((s) => {
              const hue = categoryHue(s.category)
              return (
                <motion.article
                  key={s.id}
                  layout
                  initial={{ opacity: 0, y: 12 }}
                  animate={{ opacity: 1, y: 0 }}
                  exit={{ opacity: 0, scale: 0.95 }}
                  className="card flex min-w-0 overflow-hidden"
                >
                  <div className="w-2 shrink-0" style={{ background: `oklch(0.62 0.12 ${hue})` }} />
                  <div className="flex min-w-0 flex-1 flex-col p-5">
                    <div className="flex items-start justify-between gap-3">
                      <div className="min-w-0">
                        <p className="text-xs font-bold tracking-wide uppercase" style={{ color: `oklch(0.55 0.12 ${hue})` }}>
                          {s.category}
                        </p>
                        <h3 className="mt-1 truncate text-lg font-bold">{s.title}</h3>
                      </div>
                      <p className="font-display text-xl font-bold">{money(s.price)}</p>
                    </div>
                    <p className="mt-1.5 line-clamp-2 text-sm text-muted">{s.description}</p>
                    <div className="mt-auto flex items-center justify-between pt-4">
                      <span className="inline-flex items-center gap-1 text-sm font-semibold">
                        <Star className="size-4 text-accent" fill="currentColor" strokeWidth={0} /> {rating(s.rating)}
                      </span>
                      <div className="flex gap-1">
                        <Link to={`/services/${s.id}`}>
                          <Button variant="ghost" size="icon" aria-label={`Preview ${s.title}`}>
                            <Eye className="size-4" />
                          </Button>
                        </Link>
                        <Button variant="ghost" size="icon" aria-label={`Edit ${s.title}`} onClick={() => setEditing(s)}>
                          <Pencil className="size-4" />
                        </Button>
                        <Button variant="ghost" size="icon" aria-label={`Delete ${s.title}`} onClick={() => setDeleting(s)} className="hover:!text-danger">
                          <Trash2 className="size-4" />
                        </Button>
                      </div>
                    </div>
                  </div>
                </motion.article>
              )
            })}
          </AnimatePresence>
        </motion.div>
      )}

      <ServiceForm open={formOpen} service={editing} onClose={closeForm} />
      <ConfirmDialog
        open={!!deleting}
        onClose={() => setDeleting(null)}
        title="Delete this service?"
        body={`"${deleting?.title}" will be removed from search. Services with active bookings can't be deleted.`}
        confirmLabel="Delete"
        danger
        loading={del.isPending}
        onConfirm={() =>
          deleting &&
          del.mutate(deleting.id, {
            onSuccess: () => {
              toast.success('Service deleted')
              setDeleting(null)
            },
            onError: (e) => {
              toast.error(e.message)
              setDeleting(null)
            },
          })
        }
      />
    </div>
  )
}

function ServiceForm({ open, service, onClose }: { open: boolean; service: Service | null; onClose: () => void }) {
  const { user } = useAuth()
  const save = useSaveService()
  const { data: categories } = useCategories()
  const home: [number, number] = user?.latitude != null && user?.longitude != null ? [user.latitude, user.longitude] : ADDIS_ABABA
  const blank = { title: '', description: '', category: '', price: '' }
  const [f, setF] = useState(blank)
  const [pos, setPos] = useState<[number, number]>(home)
  const [errors, setErrors] = useState<Record<string, string>>({})

  useEffect(() => {
    if (!open) return
    setErrors({})
    if (service) {
      setF({ title: service.title, description: service.description, category: service.category, price: String(service.price) })
      setPos([service.latitude, service.longitude])
    } else {
      setF(blank)
      setPos(home)
    }
  }, [open, service]) // eslint-disable-line react-hooks/exhaustive-deps

  async function submit(e: FormEvent) {
    e.preventDefault()
    const errs: Record<string, string> = {}
    if (!f.title.trim()) errs.title = 'Add a title customers will search for.'
    if (!f.description.trim()) errs.description = 'Describe what you fix.'
    if (!f.category.trim()) errs.category = 'Pick or type a category.'
    if (f.price === '' || Number(f.price) < 0) errs.price = 'Enter a starting price.'
    setErrors(errs)
    if (Object.keys(errs).length) return
    try {
      await save.mutateAsync({
        id: service?.id,
        title: f.title.trim(),
        description: f.description.trim(),
        category: f.category.trim(),
        price: Number(f.price),
        latitude: pos[0],
        longitude: pos[1],
      })
      toast.success(service ? 'Service updated' : 'Service listed — customers nearby can now book you!')
      onClose()
    } catch (err) {
      if (err instanceof ApiError && Object.keys(err.fieldErrors).length) setErrors(err.fieldErrors)
      else toast.error((err as Error).message)
    }
  }

  return (
    <Modal open={open} onClose={onClose} title={service ? 'Edit service' : 'Add a service'} description="Clear titles and fair prices get more bookings." wide>
      <form onSubmit={submit} className="space-y-5" noValidate>
        <div className="grid gap-5 sm:grid-cols-[1fr_160px]">
          <Input label="Title" placeholder="e.g. Kitchen sink & pipe repair" value={f.title} onChange={(e) => setF({ ...f, title: e.target.value })} error={errors.title} maxLength={255} />
          <Input label="Starting price" type="number" min={0} inputMode="decimal" value={f.price} onChange={(e) => setF({ ...f, price: e.target.value })} error={errors.price} />
        </div>
        <div>
          <Input label="Category" list="svc-categories" placeholder="Plumbing" value={f.category} onChange={(e) => setF({ ...f, category: e.target.value })} error={errors.category} maxLength={100} />
          <datalist id="svc-categories">{categories?.map((c) => <option key={c} value={c} />)}</datalist>
        </div>
        <Textarea label="Description" placeholder="What you fix, tools you bring, areas you cover…" value={f.description} onChange={(e) => setF({ ...f, description: e.target.value })} error={errors.description} />
        <div>
          <div className="mb-2 flex items-center justify-between">
            <span className="text-sm font-semibold">Where you work</span>
            <button
              type="button"
              onClick={() =>
                currentPosition()
                  .then(setPos)
                  .catch((e: Error) => toast.error(e.message))
              }
              className="inline-flex items-center gap-1.5 text-sm font-semibold text-brand hover:underline"
            >
              <LocateFixed className="size-4" /> Use my location
            </button>
          </div>
          <Suspense fallback={<Skeleton className="h-56" />}>
            <LocationPicker value={pos} onChange={setPos} className="h-56" />
          </Suspense>
          <p className="mt-1.5 text-xs text-muted">Click the map or drag the pin. Customers see the distance, not your exact address.</p>
        </div>
        <div className="flex justify-end gap-2 pt-1">
          <Button type="button" variant="ghost" onClick={onClose}>
            Cancel
          </Button>
          <Button type="submit" loading={save.isPending}>
            {service ? 'Save changes' : 'List service'}
          </Button>
        </div>
      </form>
    </Modal>
  )
}
