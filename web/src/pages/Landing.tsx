import { Link } from 'react-router'
import { motion, useScroll, useTransform, type Variants } from 'motion/react'
import {
  ArrowRight,
  BadgeCheck,
  CalendarCheck,
  MapPin,
  MessageSquareText,
  Search,
  ShieldCheck,
  Sparkles,
  Star,
  TrendingUp,
  Wallet,
  Wrench,
  Zap,
} from 'lucide-react'
import { useQuery } from '@tanstack/react-query'
import { api } from '../lib/api'
import { homeFor, useAuth } from '../lib/auth'
import { Logo } from '../components/layout/AppShell'
import { Button } from '../components/ui/primitives'

const EASE = [0.22, 1, 0.36, 1] as const
const fadeUp: Variants = {
  hidden: { opacity: 0, y: 24 },
  show: (i: number = 0) => ({ opacity: 1, y: 0, transition: { duration: 0.6, delay: i * 0.08, ease: EASE } }),
}

const FALLBACK_CATEGORIES = ['Plumbing', 'Electrical', 'Appliances', 'Phones & laptops', 'Carpentry', 'Painting']

export default function Landing() {
  const { user } = useAuth()
  const { scrollY } = useScroll()
  const floatY = useTransform(scrollY, [0, 600], [0, -60])
  const { data: categories } = useQuery({
    queryKey: ['categories'],
    queryFn: () => api<string[]>('categories/', { auth: false }),
    staleTime: 5 * 60_000,
  })
  const chips = categories?.length ? categories.slice(0, 8) : FALLBACK_CATEGORIES
  const primary = user ? { to: homeFor(user.role), label: 'Open FixIT' } : { to: '/register', label: 'Get started — free' }

  return (
    <div className="overflow-x-clip">
      {/* Nav */}
      <header className="fixed inset-x-0 top-0 z-40 border-b border-line/60 bg-bg/75 backdrop-blur-xl">
        <div className="mx-auto flex h-16 max-w-6xl items-center justify-between px-5">
          <Logo />
          <nav className="hidden items-center gap-8 text-sm font-semibold text-muted md:flex">
            <a href="#how" className="hover:text-ink">How it works</a>
            <a href="#features" className="hover:text-ink">Features</a>
            <a href="#technicians" className="hover:text-ink">For technicians</a>
          </nav>
          <div className="flex items-center gap-2">
            {!user && (
              <Link to="/login" className="hidden h-10 items-center rounded-xl px-4 text-sm font-semibold text-ink hover:bg-surface-2 sm:inline-flex">
                Log in
              </Link>
            )}
            <Link to={primary.to}>
              <Button size="sm">{user ? 'Open app' : 'Sign up'}</Button>
            </Link>
          </div>
        </div>
      </header>

      {/* Hero */}
      <section className="hero-glow relative pt-32 pb-20 sm:pt-40 sm:pb-28">
        <div className="grid-dots pointer-events-none absolute inset-0 [mask-image:radial-gradient(ellipse_at_top,black_30%,transparent_75%)]" />
        <div className="relative mx-auto grid max-w-6xl items-center gap-14 px-5 lg:grid-cols-[1.1fr_0.9fr]">
          <motion.div initial="hidden" animate="show">
            <motion.span
              variants={fadeUp}
              className="inline-flex items-center gap-2 rounded-full border border-line bg-surface/80 px-3 py-1.5 text-xs font-semibold text-muted shadow-soft backdrop-blur"
            >
              <span className="relative flex size-2">
                <span className="absolute inline-flex size-full animate-ping rounded-full bg-emerald-400 opacity-75" />
                <span className="relative inline-flex size-2 rounded-full bg-emerald-500" />
              </span>
              Now matching technicians in Addis Ababa
            </motion.span>
            <motion.h1
              variants={fadeUp}
              custom={1}
              className="mt-6 text-[44px] leading-[1.02] font-bold tracking-[-0.03em] sm:text-[64px]"
            >
              Fix anything,
              <br />
              <span className="bg-gradient-to-r from-teal-500 via-teal-600 to-emerald-500 bg-clip-text text-transparent dark:from-teal-300 dark:to-emerald-300">
                with someone you trust.
              </span>
            </motion.h1>
            <motion.p variants={fadeUp} custom={2} className="mt-6 max-w-xl text-lg leading-relaxed text-muted">
              FixIT matches you with rated local technicians by location and need, and gives you a free AI guide for
              the small fixes you can do yourself.
            </motion.p>
            <motion.div variants={fadeUp} custom={3} className="mt-9 flex flex-wrap items-center gap-3">
              <Link to={primary.to}>
                <Button size="lg" icon={<ArrowRight className="size-5" />} className="flex-row-reverse">
                  {primary.label}
                </Button>
              </Link>
              {!user && (
                <Link to="/register?role=worker">
                  <Button size="lg" variant="outline" icon={<Wrench className="size-5" />}>
                    I'm a technician
                  </Button>
                </Link>
              )}
            </motion.div>
            <motion.div variants={fadeUp} custom={4} className="mt-10 flex flex-wrap gap-2">
              {chips.map((c) => (
                <span key={c} className="rounded-full border border-line bg-surface/70 px-3 py-1.5 text-sm font-medium text-muted backdrop-blur">
                  {c}
                </span>
              ))}
            </motion.div>
          </motion.div>

          {/* Product preview */}
          <motion.div style={{ y: floatY }} className="relative mx-auto w-full max-w-md">
            <motion.div
              initial={{ opacity: 0, y: 40, rotate: -2 }}
              animate={{ opacity: 1, y: 0, rotate: -2 }}
              transition={{ duration: 0.8, delay: 0.2, ease: [0.22, 1, 0.36, 1] }}
              className="card relative overflow-hidden p-5 shadow-lift"
            >
              <div className="flex items-center gap-3 rounded-xl bg-surface-2 px-3.5 py-3 text-sm text-muted">
                <Search className="size-4" /> Leaking kitchen sink…
              </div>
              {[
                { t: 'Kitchen sink & pipe repair', w: 'Abebe · Plumbing', p: '$15', r: '4.9', d: '1.2 km', h: 180 },
                { t: 'Wiring & socket installation', w: 'Selam · Electrical', p: '$28', r: '4.8', d: '2.4 km', h: 40 },
                { t: 'Fridge & washer repair', w: 'Dawit · Appliances', p: '$20', r: '4.7', d: '3.1 km', h: 280 },
              ].map((s, i) => (
                <motion.div
                  key={s.t}
                  initial={{ opacity: 0, x: 20 }}
                  animate={{ opacity: 1, x: 0 }}
                  transition={{ delay: 0.5 + i * 0.12 }}
                  className="mt-3 flex items-center gap-3 rounded-xl border border-line p-3"
                >
                  <div
                    className="grid size-11 shrink-0 place-items-center rounded-xl text-white"
                    style={{ background: `linear-gradient(135deg, oklch(0.75 0.1 ${s.h}), oklch(0.55 0.12 ${s.h + 35}))` }}
                  >
                    <Wrench className="size-5" />
                  </div>
                  <div className="min-w-0 flex-1">
                    <p className="truncate text-sm font-bold">{s.t}</p>
                    <p className="flex items-center gap-1.5 text-xs text-muted">
                      {s.w} · <MapPin className="size-3" />
                      {s.d}
                    </p>
                  </div>
                  <div className="text-right">
                    <p className="font-display font-bold">{s.p}</p>
                    <p className="flex items-center justify-end gap-0.5 text-xs font-semibold">
                      <Star className="size-3 text-amber-500" fill="currentColor" strokeWidth={0} />
                      {s.r}
                    </p>
                  </div>
                </motion.div>
              ))}
            </motion.div>
            <motion.div
              initial={{ opacity: 0, scale: 0.8 }}
              animate={{ opacity: 1, scale: 1, y: [0, -8, 0] }}
              transition={{ delay: 1, y: { duration: 4, repeat: Infinity, ease: 'easeInOut' } }}
              className="card absolute -bottom-8 left-2 flex items-center gap-3 p-3.5 pr-5 shadow-lift xl:-left-12"
            >
              <span className="grid size-10 place-items-center rounded-xl bg-emerald-500/15 text-emerald-600">
                <BadgeCheck className="size-5" />
              </span>
              <div>
                <p className="text-sm font-bold">Booking accepted</p>
                <p className="text-xs text-muted">Abebe is on the way</p>
              </div>
            </motion.div>
            <motion.div
              initial={{ opacity: 0, scale: 0.8 }}
              animate={{ opacity: 1, scale: 1, y: [0, 8, 0] }}
              transition={{ delay: 1.2, y: { duration: 5, repeat: Infinity, ease: 'easeInOut' } }}
              className="card absolute -top-6 right-2 flex items-center gap-2.5 p-3 pr-4 shadow-lift xl:-right-10"
            >
              <span className="grid size-9 place-items-center rounded-xl bg-brand-soft text-brand">
                <Sparkles className="size-[18px]" />
              </span>
              <p className="text-sm font-bold">AI guide: 5 steps</p>
            </motion.div>
          </motion.div>
        </div>
      </section>

      {/* How it works */}
      <section id="how" className="scroll-mt-20 py-20 sm:py-28">
        <div className="mx-auto max-w-6xl px-5">
          <SectionTitle eyebrow="How it works" title="From problem to fixed, in three steps" />
          <div className="mt-14 grid gap-5 md:grid-cols-3">
            {[
              { icon: Search, t: 'Describe or search', b: 'Search a service, browse by category, or post a request and get notified when a match appears.' },
              { icon: CalendarCheck, t: 'Book a rated pro', b: 'Compare price, rating and distance. Add a note and a time that suits you, then book in one tap.' },
              { icon: Star, t: 'Get it fixed, then rate', b: "Your technician accepts and calls you. After the job, your review helps the next person choose." },
            ].map(({ icon: Icon, t, b }, i) => (
              <motion.div
                key={t}
                variants={fadeUp}
                custom={i}
                initial="hidden"
                whileInView="show"
                viewport={{ once: true, margin: '-80px' }}
                className="card relative overflow-hidden p-7"
              >
                <span className="absolute top-5 right-6 font-display text-6xl font-bold text-surface-3">{i + 1}</span>
                <span className="grid size-12 place-items-center rounded-2xl bg-brand text-brand-ink">
                  <Icon className="size-6" />
                </span>
                <h3 className="mt-6 text-xl font-bold">{t}</h3>
                <p className="mt-2 leading-relaxed text-muted">{b}</p>
              </motion.div>
            ))}
          </div>
        </div>
      </section>

      {/* Features */}
      <section id="features" className="scroll-mt-20 bg-surface py-20 sm:py-28">
        <div className="mx-auto max-w-6xl px-5">
          <SectionTitle eyebrow="Features" title="Built for how repairs really happen" />
          <div className="mt-14 grid gap-5 sm:grid-cols-2 lg:grid-cols-4">
            {[
              { icon: MapPin, t: 'Nearby first', b: 'See distance on every service and on a live map.' },
              { icon: ShieldCheck, t: 'Real ratings', b: 'Only customers with a completed job can leave a review.' },
              { icon: Sparkles, t: 'Free AI guide', b: 'Step-by-step help for small fixes, with safety first.' },
              { icon: MessageSquareText, t: 'Smart requests', b: "Post what you need; we notify you when it's offered." },
            ].map(({ icon: Icon, t, b }, i) => (
              <motion.div
                key={t}
                variants={fadeUp}
                custom={i}
                initial="hidden"
                whileInView="show"
                viewport={{ once: true, margin: '-80px' }}
                className="group rounded-2xl border border-line bg-bg p-6 transition hover:-translate-y-1 hover:shadow-lift"
              >
                <Icon className="size-7 text-brand transition group-hover:scale-110" />
                <h3 className="mt-5 text-lg font-bold">{t}</h3>
                <p className="mt-1.5 text-[15px] leading-relaxed text-muted">{b}</p>
              </motion.div>
            ))}
          </div>
        </div>
      </section>

      {/* Technicians */}
      <section id="technicians" className="scroll-mt-20 py-20 sm:py-28">
        <div className="mx-auto max-w-6xl px-5">
          <div className="relative overflow-hidden rounded-[2rem] bg-[#0e2a2b] p-8 text-white sm:p-14">
            <div className="pointer-events-none absolute -top-24 -right-24 size-96 rounded-full bg-teal-500/30 blur-3xl" />
            <div className="pointer-events-none absolute -bottom-32 left-10 size-80 rounded-full bg-emerald-400/15 blur-3xl" />
            <div className="relative grid items-center gap-10 lg:grid-cols-2">
              <div>
                <p className="text-sm font-bold tracking-widest text-teal-300 uppercase">For technicians</p>
                <h2 className="mt-3 text-4xl leading-tight font-bold sm:text-5xl">Steady customers, without the middleman.</h2>
                <p className="mt-5 max-w-lg text-lg text-white/70">
                  List your services, set your own prices, and get booking requests from people nearby. Your ratings
                  build a reputation that travels with you.
                </p>
                <Link to={user ? homeFor(user.role) : '/register?role=worker'} className="mt-8 inline-block">
                  <Button size="lg" className="!bg-teal-400 !text-[#042f2e]" icon={<Zap className="size-5" />}>
                    {user ? 'Open FixIT' : 'Join as a technician'}
                  </Button>
                </Link>
              </div>
              <div className="grid gap-4 sm:grid-cols-2">
                {[
                  { icon: Wallet, t: 'Track earnings', b: 'See completed jobs and income at a glance.' },
                  { icon: TrendingUp, t: 'Grow by rating', b: 'Good work moves you up in search.' },
                  { icon: CalendarCheck, t: 'Accept on your terms', b: 'Accept or decline each request.' },
                  { icon: MapPin, t: 'Work near home', b: 'Customers see how close you are.' },
                ].map(({ icon: Icon, t, b }) => (
                  <div key={t} className="rounded-2xl border border-white/10 bg-white/5 p-5 backdrop-blur">
                    <Icon className="size-6 text-teal-300" />
                    <p className="mt-3 font-bold">{t}</p>
                    <p className="mt-1 text-sm text-white/60">{b}</p>
                  </div>
                ))}
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* CTA */}
      <section className="pb-24">
        <div className="mx-auto max-w-3xl px-5 text-center">
          <h2 className="text-4xl font-bold sm:text-5xl">Something broken? Let's fix it.</h2>
          <p className="mx-auto mt-4 max-w-xl text-lg text-muted">Create a free account in under a minute.</p>
          <Link to={primary.to} className="mt-8 inline-block">
            <Button size="lg" icon={<ArrowRight className="size-5" />} className="flex-row-reverse">
              {primary.label}
            </Button>
          </Link>
        </div>
      </section>

      <footer className="border-t border-line py-10">
        <div className="mx-auto flex max-w-6xl flex-col items-center justify-between gap-4 px-5 text-sm text-muted sm:flex-row">
          <Logo />
          <p>© {new Date().getFullYear()} FixIT. Made in Ethiopia.</p>
        </div>
      </footer>
    </div>
  )
}

function SectionTitle({ eyebrow, title }: { eyebrow: string; title: string }) {
  return (
    <motion.div
      initial={{ opacity: 0, y: 20 }}
      whileInView={{ opacity: 1, y: 0 }}
      viewport={{ once: true }}
      transition={{ duration: 0.6 }}
      className="mx-auto max-w-2xl text-center"
    >
      <p className="text-sm font-bold tracking-widest text-brand uppercase">{eyebrow}</p>
      <h2 className="mt-3 text-4xl leading-tight font-bold sm:text-5xl">{title}</h2>
    </motion.div>
  )
}
