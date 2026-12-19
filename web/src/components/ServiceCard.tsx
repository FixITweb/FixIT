import { Link } from 'react-router'
import { motion } from 'motion/react'
import { MapPin, Star } from 'lucide-react'
import type { Service } from '../lib/types'
import { categoryHue, displayName, distance, money, rating } from '../lib/format'
import { Avatar, CategoryChip, Skeleton } from './ui/primitives'

export function ServiceCard({ service, index = 0 }: { service: Service; index?: number }) {
  const hue = categoryHue(service.category)
  const dist = distance(service.distance)
  const worker = displayName(service.worker)
  return (
    <motion.div
      layout
      initial={{ opacity: 0, y: 14 }}
      animate={{ opacity: 1, y: 0 }}
      transition={{ duration: 0.3, delay: Math.min(index, 8) * 0.04, ease: [0.22, 1, 0.36, 1] }}
    >
      <Link
        to={`/services/${service.id}`}
        className="group card flex h-full flex-col overflow-hidden transition duration-200 hover:-translate-y-1 hover:shadow-lift"
      >
        <div
          className="relative h-28 overflow-hidden"
          style={{
            background: `linear-gradient(135deg, oklch(0.78 0.09 ${hue}) 0%, oklch(0.55 0.11 ${hue + 35}) 100%)`,
          }}
        >
          <div className="grid-dots absolute inset-0 opacity-40 mix-blend-overlay" />
          <span className="absolute -right-3 -bottom-6 font-display text-[88px] leading-none font-bold text-white/20 transition duration-300 group-hover:scale-110">
            {service.category.slice(0, 2).toUpperCase()}
          </span>
          <span className="absolute top-3 left-3 rounded-full bg-black/25 px-2.5 py-1 text-xs font-semibold text-white backdrop-blur">
            {service.category}
          </span>
          <span className="absolute top-3 right-3 inline-flex items-center gap-1 rounded-full bg-white/95 px-2 py-1 text-xs font-bold text-[#22262b] shadow-sm">
            <Star className="size-3.5 text-amber-500" fill="currentColor" strokeWidth={0} />
            {rating(service.rating)}
          </span>
        </div>
        <div className="flex flex-1 flex-col p-4">
          <h3 className="line-clamp-1 text-[17px] font-bold transition group-hover:text-brand">{service.title}</h3>
          <p className="mt-1 line-clamp-2 text-sm text-muted">{service.description}</p>
          <div className="mt-auto flex items-center justify-between gap-2 pt-4">
            <div className="flex min-w-0 items-center gap-2">
              <Avatar name={worker} size={28} />
              <div className="min-w-0">
                <p className="truncate text-sm font-semibold capitalize">{worker}</p>
                {dist && (
                  <p className="flex items-center gap-0.5 text-xs text-muted">
                    <MapPin className="size-3" /> {dist} away
                  </p>
                )}
              </div>
            </div>
            <div className="text-right">
              <p className="text-[11px] font-medium text-muted">from</p>
              <p className="font-display text-lg leading-none font-bold">{money(service.price)}</p>
            </div>
          </div>
        </div>
      </Link>
    </motion.div>
  )
}

export function ServiceCardSkeleton() {
  return (
    <div className="card overflow-hidden">
      <Skeleton className="h-28 rounded-none" />
      <div className="space-y-2.5 p-4">
        <Skeleton className="h-5 w-3/4" />
        <Skeleton className="h-4 w-full" />
        <Skeleton className="h-4 w-2/3" />
        <div className="flex items-center justify-between pt-3">
          <Skeleton className="h-7 w-28 rounded-full" />
          <Skeleton className="h-6 w-12" />
        </div>
      </div>
    </div>
  )
}

export { CategoryChip }
