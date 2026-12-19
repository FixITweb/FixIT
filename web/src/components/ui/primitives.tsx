import { forwardRef, useId, type ButtonHTMLAttributes, type InputHTMLAttributes, type ReactNode, type SelectHTMLAttributes, type TextareaHTMLAttributes } from 'react'
import clsx from 'clsx'
import { Loader2, Star } from 'lucide-react'
import type { BookingStatus } from '../../lib/types'
import { categoryHue, initials } from '../../lib/format'

// ---------- Button ----------

type Variant = 'primary' | 'secondary' | 'ghost' | 'danger' | 'outline'
type Size = 'sm' | 'md' | 'lg' | 'icon'

const variants: Record<Variant, string> = {
  primary:
    'bg-brand text-brand-ink shadow-[0_6px_20px_-8px_var(--brand)] hover:brightness-110 active:brightness-95',
  secondary: 'bg-surface-2 text-ink hover:bg-surface-3',
  outline: 'border border-line bg-surface text-ink hover:bg-surface-2',
  ghost: 'text-muted hover:bg-surface-2 hover:text-ink',
  danger: 'bg-danger/10 text-danger hover:bg-danger/15',
}
const sizes: Record<Size, string> = {
  sm: 'h-9 px-3.5 text-sm gap-1.5 rounded-xl',
  md: 'h-11 px-5 text-[15px] gap-2 rounded-xl',
  lg: 'h-13 px-7 text-base gap-2.5 rounded-2xl',
  icon: 'h-10 w-10 rounded-xl',
}

export interface ButtonProps extends ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: Variant
  size?: Size
  loading?: boolean
  icon?: ReactNode
}

export const Button = forwardRef<HTMLButtonElement, ButtonProps>(function Button(
  { variant = 'primary', size = 'md', loading, icon, className, children, disabled, ...rest },
  ref,
) {
  return (
    <button
      ref={ref}
      disabled={disabled || loading}
      className={clsx(
        'inline-flex shrink-0 items-center justify-center font-semibold whitespace-nowrap transition-all duration-150 select-none active:scale-[0.98] disabled:opacity-55 disabled:active:scale-100',
        variants[variant],
        sizes[size],
        className,
      )}
      {...rest}
    >
      {loading ? <Loader2 className="size-4 animate-spin" aria-hidden /> : icon}
      {children}
    </button>
  )
})

// ---------- Form fields ----------

interface FieldShell {
  label?: string
  hint?: string
  error?: string
  icon?: ReactNode
}

function Shell({ id, label, hint, error, children }: FieldShell & { id: string; children: ReactNode }) {
  return (
    <div className="flex flex-col gap-1.5">
      {label && (
        <label htmlFor={id} className="text-sm font-semibold text-ink">
          {label}
        </label>
      )}
      {children}
      {error ? (
        <p id={`${id}-msg`} role="alert" className="text-[13px] font-medium text-danger">
          {error}
        </p>
      ) : hint ? (
        <p id={`${id}-msg`} className="text-[13px] text-muted">
          {hint}
        </p>
      ) : null}
    </div>
  )
}

const control =
  'w-full rounded-xl border bg-surface px-3.5 text-[15px] text-ink placeholder:text-muted/70 transition focus:outline-none focus:ring-4 focus:ring-brand/15 disabled:opacity-60'

export const Input = forwardRef<HTMLInputElement, InputHTMLAttributes<HTMLInputElement> & FieldShell>(function Input(
  { label, hint, error, icon, className, id, ...rest },
  ref,
) {
  const auto = useId()
  const fid = id ?? auto
  return (
    <Shell id={fid} label={label} hint={hint} error={error}>
      <div className="relative">
        {icon && <span className="pointer-events-none absolute top-1/2 left-3.5 -translate-y-1/2 text-muted">{icon}</span>}
        <input
          ref={ref}
          id={fid}
          aria-invalid={!!error}
          aria-describedby={error || hint ? `${fid}-msg` : undefined}
          className={clsx(control, 'h-12', icon && 'pl-11', error ? 'border-danger' : 'border-line focus:border-brand', className)}
          {...rest}
        />
      </div>
    </Shell>
  )
})

export const Textarea = forwardRef<HTMLTextAreaElement, TextareaHTMLAttributes<HTMLTextAreaElement> & FieldShell>(
  function Textarea({ label, hint, error, className, id, ...rest }, ref) {
    const auto = useId()
    const fid = id ?? auto
    return (
      <Shell id={fid} label={label} hint={hint} error={error}>
        <textarea
          ref={ref}
          id={fid}
          aria-invalid={!!error}
          className={clsx(control, 'min-h-28 py-3 leading-relaxed', error ? 'border-danger' : 'border-line focus:border-brand', className)}
          {...rest}
        />
      </Shell>
    )
  },
)

export const Select = forwardRef<HTMLSelectElement, SelectHTMLAttributes<HTMLSelectElement> & FieldShell>(
  function Select({ label, hint, error, className, id, children, ...rest }, ref) {
    const auto = useId()
    const fid = id ?? auto
    return (
      <Shell id={fid} label={label} hint={hint} error={error}>
        <select
          ref={ref}
          id={fid}
          className={clsx(control, 'h-12 appearance-none bg-[length:16px] bg-[right_14px_center] bg-no-repeat pr-10', 'border-line focus:border-brand', className)}
          style={{
            backgroundImage:
              "url(\"data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24' fill='none' stroke='%2394a3a0' stroke-width='2'%3E%3Cpath d='m6 9 6 6 6-6'/%3E%3C/svg%3E\")",
          }}
          {...rest}
        >
          {children}
        </select>
      </Shell>
    )
  },
)

// ---------- Display ----------

export function Skeleton({ className }: { className?: string }) {
  return <div className={clsx('skeleton', className)} aria-hidden />
}

export function Avatar({ name, size = 40, className }: { name: string; size?: number; className?: string }) {
  const hue = categoryHue(name)
  return (
    <div
      aria-hidden
      className={clsx('grid shrink-0 place-items-center rounded-full font-display font-bold text-white', className)}
      style={{
        width: size,
        height: size,
        fontSize: size * 0.38,
        background: `linear-gradient(135deg, oklch(0.72 0.12 ${hue}), oklch(0.52 0.12 ${hue + 40}))`,
      }}
    >
      {initials(name)}
    </div>
  )
}

export function Stars({ value, size = 14, className }: { value: number; size?: number; className?: string }) {
  return (
    <span className={clsx('inline-flex items-center gap-0.5', className)} aria-label={`${value.toFixed(1)} out of 5 stars`}>
      {[1, 2, 3, 4, 5].map((i) => {
        const fill = Math.max(0, Math.min(1, value - i + 1))
        return (
          <span key={i} className="relative" style={{ width: size, height: size }}>
            <Star className="absolute inset-0 text-line" style={{ width: size, height: size }} fill="currentColor" strokeWidth={0} />
            <span className="absolute inset-0 overflow-hidden" style={{ width: `${fill * 100}%` }}>
              <Star className="text-accent" style={{ width: size, height: size }} fill="currentColor" strokeWidth={0} />
            </span>
          </span>
        )
      })}
    </span>
  )
}

const statusStyles: Record<BookingStatus, { label: string; cls: string; dot: string }> = {
  pending: { label: 'Pending', cls: 'bg-amber-500/12 text-amber-700 dark:text-amber-300', dot: 'bg-amber-500' },
  accepted: { label: 'Accepted', cls: 'bg-sky-500/12 text-sky-700 dark:text-sky-300', dot: 'bg-sky-500' },
  completed: { label: 'Completed', cls: 'bg-emerald-500/12 text-emerald-700 dark:text-emerald-300', dot: 'bg-emerald-500' },
  rejected: { label: 'Declined', cls: 'bg-rose-500/12 text-rose-700 dark:text-rose-300', dot: 'bg-rose-500' },
}

export function StatusBadge({ status }: { status: BookingStatus }) {
  const s = statusStyles[status]
  return (
    <span className={clsx('inline-flex items-center gap-1.5 rounded-full px-2.5 py-1 text-xs font-semibold', s.cls)}>
      <span className={clsx('size-1.5 rounded-full', s.dot, status === 'pending' && 'animate-pulse')} />
      {s.label}
    </span>
  )
}

export function CategoryChip({ category, className }: { category: string; className?: string }) {
  const hue = categoryHue(category)
  return (
    <span
      className={clsx('inline-flex items-center rounded-full px-2.5 py-1 text-xs font-semibold', className)}
      style={{
        background: `oklch(0.7 0.11 ${hue} / 0.14)`,
        color: `light-dark(oklch(0.42 0.1 ${hue}), oklch(0.85 0.09 ${hue}))`,
      }}
    >
      {category}
    </span>
  )
}

export function EmptyState({
  icon,
  title,
  body,
  action,
}: {
  icon: ReactNode
  title: string
  body?: string
  action?: ReactNode
}) {
  return (
    <div className="card flex flex-col items-center px-6 py-14 text-center">
      <div className="mb-4 grid size-16 place-items-center rounded-2xl bg-brand-soft text-brand">{icon}</div>
      <h3 className="text-lg font-bold">{title}</h3>
      {body && <p className="mt-1.5 max-w-sm text-[15px] text-muted">{body}</p>}
      {action && <div className="mt-6">{action}</div>}
    </div>
  )
}

export function ErrorState({ message, onRetry }: { message: string; onRetry?: () => void }) {
  return (
    <div role="alert" className="card flex flex-col items-center gap-3 px-6 py-10 text-center">
      <p className="font-semibold">{message}</p>
      {onRetry && (
        <Button variant="outline" size="sm" onClick={onRetry}>
          Try again
        </Button>
      )}
    </div>
  )
}

export function PageHeader({ title, subtitle, actions }: { title: string; subtitle?: ReactNode; actions?: ReactNode }) {
  return (
    <div className="mb-6 flex flex-wrap items-end justify-between gap-4 sm:mb-8">
      <div>
        <h1 className="text-[28px] leading-tight font-bold sm:text-[34px]">{title}</h1>
        {subtitle && <p className="mt-1 text-[15px] text-muted">{subtitle}</p>}
      </div>
      {actions && <div className="flex items-center gap-2">{actions}</div>}
    </div>
  )
}

export function Segmented<T extends string>({
  value,
  onChange,
  options,
}: {
  value: T
  onChange: (v: T) => void
  options: { value: T; label: string; count?: number }[]
}) {
  return (
    <div role="tablist" className="no-scrollbar inline-flex max-w-full gap-1 overflow-x-auto rounded-2xl bg-surface-2 p-1">
      {options.map((o) => {
        const active = o.value === value
        return (
          <button
            key={o.value}
            role="tab"
            aria-selected={active}
            onClick={() => onChange(o.value)}
            className={clsx(
              'relative flex h-9 items-center gap-2 rounded-xl px-4 text-sm font-semibold whitespace-nowrap transition',
              active ? 'bg-surface text-ink shadow-soft' : 'text-muted hover:text-ink',
            )}
          >
            {o.label}
            {o.count !== undefined && o.count > 0 && (
              <span className={clsx('rounded-full px-1.5 text-[11px]', active ? 'bg-brand text-brand-ink' : 'bg-surface-3')}>
                {o.count}
              </span>
            )}
          </button>
        )
      })}
    </div>
  )
}
