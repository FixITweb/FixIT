import { lazy, Suspense, useDeferredValue, useEffect, useMemo, useState } from 'react'
import { Link, useNavigate, useSearchParams } from 'react-router'
import { AnimatePresence, motion } from 'motion/react'
import clsx from 'clsx'
import { toast } from 'sonner'
import { LayoutGrid, LocateFixed, Map as MapIcon, Search, SearchX, SlidersHorizontal, Sparkles, X } from 'lucide-react'
import { useAuth } from '../../lib/auth'
import { currentPosition } from '../../lib/location'
import { useCategories, useServices, useUpdateProfile } from '../../lib/queries'
import type { ServiceFilters } from '../../lib/types'
import { displayName } from '../../lib/format'
import { ServiceCard, ServiceCardSkeleton } from '../../components/ServiceCard'
import { Button, EmptyState, ErrorState, Skeleton } from '../../components/ui/primitives'
import { Modal } from '../../components/ui/Modal'

const ServicesMap = lazy(() => import('../../components/ui/Map').then((m) => ({ default: m.ServicesMap })))

const SORTS: { value: NonNullable<ServiceFilters['sort']>; label: string }[] = [
  { value: 'distance', label: 'Nearest' },
  { value: 'rating', label: 'Top rated' },
  { value: 'price_low', label: 'Lowest price' },
  { value: 'price_high', label: 'Highest price' },
  { value: 'newest', label: 'Newest' },
]

export default function Explore() {
  const { user, setUser } = useAuth()
  const navigate = useNavigate()
  const [params, setParams] = useSearchParams()
  const [search, setSearch] = useState(params.get('q') ?? '')
  const deferredSearch = useDeferredValue(search.trim())
  const [view, setView] = useState<'grid' | 'map'>('grid')
  const [filtersOpen, setFiltersOpen] = useState(false)
  const updateProfile = useUpdateProfile()
  const [locating, setLocating] = useState(false)

  const category = params.get('category') ?? ''
  const sort = (params.get('sort') as ServiceFilters['sort']) ?? 'distance'
  const min_price = numberParam(params.get('min_price'))
  const max_price = numberParam(params.get('max_price'))
  const rating = numberParam(params.get('rating'))
  const radius = numberParam(params.get('radius'))

  const filters: ServiceFilters = useMemo(
    () => ({ search: deferredSearch || undefined, category: category || undefined, sort, min_price, max_price, rating, radius }),
    [deferredSearch, category, sort, min_price, max_price, rating, radius],
  )
  const { data, isPending, isError, error, refetch, isFetching } = useServices(filters)
  const { data: categories, isPending: catsLoading } = useCategories()

  useEffect(() => {
    const next = new URLSearchParams(params)
    if (deferredSearch) next.set('q', deferredSearch)
    else next.delete('q')
    if (next.toString() !== params.toString()) setParams(next, { replace: true })
  }, [deferredSearch]) // eslint-disable-line react-hooks/exhaustive-deps

  const setParam = (key: string, value: string | number | undefined) => {
    const next = new URLSearchParams(params)
    if (value === undefined || value === '') next.delete(key)
    else next.set(key, String(value))
    setParams(next, { replace: true })
  }

  const activeFilters = [min_price, max_price, rating, radius].filter((v) => v !== undefined).length
  const you: [number, number] | null = user?.latitude != null && user?.longitude != null ? [user.latitude, user.longitude] : null

  async function useMyLocation() {
    setLocating(true)
    try {
      const [latitude, longitude] = await currentPosition()
      const updated = await updateProfile.mutateAsync({ latitude, longitude })
      setUser(updated)
      setParam('sort', 'distance')
      toast.success('Location updated — showing technicians nearest to you.')
    } catch (e) {
      toast.error((e as Error).message)
    } finally {
      setLocating(false)
    }
  }

  return (
    <div>
      {/* Hero search */}
      <section className="relative overflow-hidden rounded-3xl hero-surface px-5 py-8 text-white sm:px-10 sm:py-12">
        <div className="pointer-events-none absolute -top-20 -right-16 size-72 rounded-full bg-teal-500/35 blur-3xl" />
        <div className="pointer-events-none absolute -bottom-24 left-1/3 size-64 rounded-full bg-emerald-400/15 blur-3xl" />
        <div className="relative">
          <p className="text-sm font-semibold text-teal-300">Hi {user ? displayName(user).split(' ')[0] : 'there'} 👋</p>
          <h1 className="mt-2 max-w-xl text-[30px] leading-tight font-bold sm:text-[40px]">What needs fixing today?</h1>
          <div className="mt-6 flex max-w-2xl items-center gap-2 rounded-2xl bg-white p-2 shadow-lift">
            <Search className="ml-3 size-5 shrink-0 text-slate-400" />
            <input
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="Search plumbing, phone repair, wiring…"
              aria-label="Search services"
              className="h-11 min-w-0 flex-1 bg-transparent text-[15px] text-slate-900 placeholder:text-slate-400 focus:outline-none"
            />
            {search && (
              <button onClick={() => setSearch('')} aria-label="Clear search" className="grid size-9 place-items-center rounded-lg text-slate-400 hover:bg-slate-100">
                <X className="size-4" />
              </button>
            )}
            <Link to="/guide" className="hidden sm:block">
              <Button size="md" icon={<Sparkles className="size-4" />}>
                Ask AI
              </Button>
            </Link>
          </div>
        </div>
      </section>

      {/* Categories */}
      <div className="no-scrollbar -mx-4 mt-6 flex gap-2 overflow-x-auto px-4 pb-1 sm:mx-0 sm:px-0">
        {catsLoading
          ? Array.from({ length: 6 }, (_, i) => <Skeleton key={i} className="h-10 w-28 shrink-0 rounded-full" />)
          : ['', ...(categories ?? [])].map((c) => {
              const active = category === c
              return (
                <button
                  key={c || 'all'}
                  onClick={() => setParam('category', c)}
                  className={clsx(
                    'relative h-10 shrink-0 rounded-full px-4 text-sm font-semibold transition',
                    active ? 'text-brand-ink' : 'border border-line bg-surface text-muted hover:text-ink',
                  )}
                >
                  {active && (
                    <motion.span layoutId="cat-pill" className="absolute inset-0 rounded-full bg-brand" transition={{ type: 'spring', stiffness: 500, damping: 38 }} />
                  )}
                  <span className="relative">{c || 'All'}</span>
                </button>
              )
            })}
      </div>

      {/* Toolbar */}
      <div className="mt-5 flex flex-wrap items-center justify-between gap-3">
        <p className="text-sm text-muted" aria-live="polite">
          {isPending ? 'Finding technicians…' : `${data?.length ?? 0} ${data?.length === 1 ? 'service' : 'services'}`}
          {isFetching && !isPending && <span className="ml-2 inline-block size-1.5 animate-pulse rounded-full bg-brand align-middle" />}
        </p>
        <div className="flex flex-wrap items-center gap-2">
          <Button variant="outline" size="sm" onClick={useMyLocation} loading={locating} icon={<LocateFixed className="size-4" />} aria-label="Sort by nearest to me">
            <span className="hidden sm:inline">Near me</span>
          </Button>
          <select
            value={sort}
            onChange={(e) => setParam('sort', e.target.value)}
            aria-label="Sort by"
            className="h-9 rounded-xl border border-line bg-surface px-3 text-sm font-semibold text-ink focus:outline-none"
          >
            {SORTS.map((s) => (
              <option key={s.value} value={s.value}>
                {s.label}
              </option>
            ))}
          </select>
          <Button variant="outline" size="sm" onClick={() => setFiltersOpen(true)} icon={<SlidersHorizontal className="size-4" />} aria-label="Filters">
            <span className="hidden sm:inline">Filters</span>
            {activeFilters > 0 && <span className="grid size-5 place-items-center rounded-full bg-brand text-[11px] text-brand-ink">{activeFilters}</span>}
          </Button>
          <div className="flex rounded-xl bg-surface-2 p-1">
            {(['grid', 'map'] as const).map((v) => (
              <button
                key={v}
                onClick={() => setView(v)}
                aria-label={v === 'grid' ? 'Grid view' : 'Map view'}
                aria-pressed={view === v}
                className={clsx('grid h-7 w-8 place-items-center rounded-lg transition', view === v ? 'bg-surface text-brand shadow-soft' : 'text-muted')}
              >
                {v === 'grid' ? <LayoutGrid className="size-4" /> : <MapIcon className="size-4" />}
              </button>
            ))}
          </div>
        </div>
      </div>

      {/* Results */}
      <div className="mt-5">
        {isError ? (
          <ErrorState message={error.message} onRetry={() => refetch()} />
        ) : isPending ? (
          <div className="grid gap-5 sm:grid-cols-2 xl:grid-cols-3">
            {Array.from({ length: 6 }, (_, i) => (
              <ServiceCardSkeleton key={i} />
            ))}
          </div>
        ) : !data.length ? (
          <EmptyState
            icon={<SearchX className="size-8" />}
            title="No services match yet"
            body="Try a different search or fewer filters — or post a request and we'll notify you when a technician offers it."
            action={
              <Link to="/requests?new=1">
                <Button>Post a request</Button>
              </Link>
            }
          />
        ) : view === 'map' ? (
          <Suspense fallback={<Skeleton className="h-[520px]" />}>
            <div className="card p-2">
              <ServicesMap services={data} you={you} className="h-[520px]" onSelect={(s) => navigate(`/services/${s.id}`)} />
            </div>
          </Suspense>
        ) : (
          <motion.div layout className="grid gap-5 sm:grid-cols-2 xl:grid-cols-3">
            <AnimatePresence mode="popLayout">
              {data.map((s, i) => (
                <ServiceCard key={s.id} service={s} index={i} />
              ))}
            </AnimatePresence>
          </motion.div>
        )}
      </div>

      <FiltersModal
        open={filtersOpen}
        onClose={() => setFiltersOpen(false)}
        initial={{ min_price, max_price, rating, radius }}
        onApply={(f) => {
          const next = new URLSearchParams(params)
          for (const [k, v] of Object.entries(f)) {
            if (v === undefined) next.delete(k)
            else next.set(k, String(v))
          }
          setParams(next, { replace: true })
          setFiltersOpen(false)
        }}
      />
    </div>
  )
}

function numberParam(v: string | null) {
  if (v === null || v === '') return undefined
  const n = Number(v)
  return Number.isFinite(n) ? n : undefined
}

type Numeric = Pick<ServiceFilters, 'min_price' | 'max_price' | 'rating' | 'radius'>

function FiltersModal({ open, onClose, initial, onApply }: { open: boolean; onClose: () => void; initial: Numeric; onApply: (f: Numeric) => void }) {
  const [f, setF] = useState<Numeric>(initial)
  useEffect(() => {
    if (open) setF(initial)
  }, [open]) // eslint-disable-line react-hooks/exhaustive-deps

  const num = (v: string) => (v === '' ? undefined : Math.max(0, Number(v)))

  return (
    <Modal
      open={open}
      onClose={onClose}
      title="Filters"
      description="Narrow down by price, rating and distance."
      footer={
        <>
          <Button variant="ghost" onClick={() => onApply({ min_price: undefined, max_price: undefined, rating: undefined, radius: undefined })}>
            Clear all
          </Button>
          <Button onClick={() => onApply(f)}>Show results</Button>
        </>
      }
    >
      <div className="space-y-7">
        <fieldset>
          <legend className="text-sm font-semibold">Price</legend>
          <div className="mt-2 grid grid-cols-2 gap-3">
            <input type="number" min={0} inputMode="decimal" placeholder="Min" value={f.min_price ?? ''} onChange={(e) => setF({ ...f, min_price: num(e.target.value) })} className="h-11 rounded-xl border border-line bg-surface px-3.5 focus:border-brand focus:outline-none" aria-label="Minimum price" />
            <input type="number" min={0} inputMode="decimal" placeholder="Max" value={f.max_price ?? ''} onChange={(e) => setF({ ...f, max_price: num(e.target.value) })} className="h-11 rounded-xl border border-line bg-surface px-3.5 focus:border-brand focus:outline-none" aria-label="Maximum price" />
          </div>
        </fieldset>
        <fieldset>
          <legend className="text-sm font-semibold">Minimum rating</legend>
          <div className="mt-2 flex flex-wrap gap-2">
            {[undefined, 3, 4, 4.5].map((r) => (
              <button
                key={String(r)}
                type="button"
                onClick={() => setF({ ...f, rating: r })}
                className={clsx('h-10 rounded-xl border px-4 text-sm font-semibold transition', f.rating === r ? 'border-brand bg-brand-soft text-brand' : 'border-line text-muted')}
              >
                {r ? `${r}★ & up` : 'Any'}
              </button>
            ))}
          </div>
        </fieldset>
        <fieldset>
          <legend className="flex w-full justify-between text-sm font-semibold">
            Distance <span className="text-brand">{f.radius ? `within ${f.radius} km` : 'Any distance'}</span>
          </legend>
          <input
            type="range"
            min={0}
            max={50}
            step={1}
            value={f.radius ?? 0}
            onChange={(e) => setF({ ...f, radius: Number(e.target.value) || undefined })}
            className="mt-3 w-full accent-[var(--brand)]"
            aria-label="Maximum distance in kilometres"
          />
        </fieldset>
      </div>
    </Modal>
  )
}
