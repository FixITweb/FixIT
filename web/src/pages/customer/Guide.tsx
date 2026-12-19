import { useState, type FormEvent } from 'react'
import { Link } from 'react-router'
import { AnimatePresence, motion } from 'motion/react'
import clsx from 'clsx'
import { ArrowUp, Check, RotateCcw, ShieldAlert, Sparkles, Wrench } from 'lucide-react'
import { useAiGuide } from '../../lib/queries'
import type { GuideStep } from '../../lib/types'
import { Button, Skeleton } from '../../components/ui/primitives'

const EXAMPLES = ['My kitchen tap keeps dripping', 'Phone charges very slowly', 'Fridge is not cooling', 'Door hinge squeaks']
const MAX = 1000

export default function Guide() {
  const [prompt, setPrompt] = useState('')
  const [asked, setAsked] = useState('')
  const [steps, setSteps] = useState<GuideStep[] | null>(null)
  const [done, setDone] = useState<Set<number>>(new Set())
  const guide = useAiGuide()

  async function ask(text: string) {
    const q = text.trim()
    if (!q || guide.isPending) return
    setAsked(q)
    setSteps(null)
    setDone(new Set())
    try {
      const res = await guide.mutateAsync(q)
      setSteps(res.guide)
    } catch {
      /* shown below from guide.error */
    }
  }

  const submit = (e: FormEvent) => {
    e.preventDefault()
    ask(prompt)
  }

  const progress = steps?.length ? done.size / steps.length : 0

  return (
    <div className="mx-auto max-w-3xl">
      <div className="text-center">
        <motion.span
          initial={{ scale: 0.6, opacity: 0 }}
          animate={{ scale: 1, opacity: 1 }}
          className="mx-auto grid size-16 place-items-center rounded-3xl bg-gradient-to-br from-teal-400 to-teal-700 text-white shadow-[0_12px_30px_-10px_#0f766e]"
        >
          <Sparkles className="size-8" />
        </motion.span>
        <h1 className="mt-5 text-[32px] font-bold sm:text-[40px]">AI repair guide</h1>
        <p className="mx-auto mt-2 max-w-lg text-muted">Describe the problem. Get clear, safe steps for the small fixes you can do yourself — free.</p>
      </div>

      <form onSubmit={submit} className="card mt-8 p-2 focus-within:ring-4 focus-within:ring-brand/15">
        <textarea
          value={prompt}
          onChange={(e) => setPrompt(e.target.value.slice(0, MAX))}
          onKeyDown={(e) => {
            if (e.key === 'Enter' && !e.shiftKey) {
              e.preventDefault()
              ask(prompt)
            }
          }}
          rows={3}
          placeholder="e.g. Water is leaking from under my bathroom sink…"
          aria-label="Describe your problem"
          className="w-full resize-none bg-transparent px-4 pt-3 text-[16px] placeholder:text-muted/70 focus:outline-none"
        />
        <div className="flex items-center justify-between px-3 pb-1">
          <span className="text-xs text-muted">
            {prompt.length}/{MAX}
          </span>
          <Button type="submit" size="icon" loading={guide.isPending} disabled={!prompt.trim()} aria-label="Get guide" className="rounded-full">
            {!guide.isPending && <ArrowUp className="size-5" />}
          </Button>
        </div>
      </form>

      {!asked && (
        <div className="mt-5 flex flex-wrap justify-center gap-2">
          {EXAMPLES.map((ex) => (
            <button
              key={ex}
              onClick={() => {
                setPrompt(ex)
                ask(ex)
              }}
              className="rounded-full border border-line bg-surface px-4 py-2 text-sm font-medium text-muted transition hover:border-brand hover:text-brand"
            >
              {ex}
            </button>
          ))}
        </div>
      )}

      <div className="mt-10">
        {guide.isPending && (
          <div className="space-y-4" role="status" aria-label="Writing your guide">
            <p className="flex items-center gap-2 text-sm font-semibold text-brand">
              <Sparkles className="size-4 animate-pulse" /> Writing your guide…
            </p>
            {[0, 1, 2].map((i) => (
              <Skeleton key={i} className="h-24" />
            ))}
          </div>
        )}

        {guide.isError && (
          <div role="alert" className="card flex flex-col items-center gap-3 p-8 text-center">
            <ShieldAlert className="size-8 text-danger" />
            <p className="font-semibold">{guide.error.message}</p>
            <Button variant="outline" size="sm" onClick={() => ask(asked)} icon={<RotateCcw className="size-4" />}>
              Try again
            </Button>
          </div>
        )}

        {steps && (
          <motion.div initial={{ opacity: 0 }} animate={{ opacity: 1 }}>
            <div className="mb-5 flex items-center justify-between gap-4">
              <div>
                <p className="text-sm text-muted">Guide for</p>
                <p className="font-bold">“{asked}”</p>
              </div>
              <div className="w-32">
                <div className="h-2 overflow-hidden rounded-full bg-surface-3">
                  <motion.div className="h-full bg-brand" animate={{ width: `${progress * 100}%` }} />
                </div>
                <p className="mt-1 text-right text-xs font-semibold text-muted">
                  {done.size}/{steps.length} done
                </p>
              </div>
            </div>
            <ol className="relative space-y-3 before:absolute before:top-4 before:bottom-4 before:left-[19px] before:w-0.5 before:bg-line">
              <AnimatePresence>
                {steps.map((s, i) => {
                  const checked = done.has(i)
                  return (
                    <motion.li
                      key={i}
                      initial={{ opacity: 0, x: -12 }}
                      animate={{ opacity: 1, x: 0 }}
                      transition={{ delay: i * 0.08 }}
                      className="relative flex gap-4"
                    >
                      <button
                        onClick={() =>
                          setDone((d) => {
                            const n = new Set(d)
                            if (n.has(i)) n.delete(i)
                            else n.add(i)
                            return n
                          })
                        }
                        aria-label={checked ? `Mark step ${i + 1} not done` : `Mark step ${i + 1} done`}
                        className={clsx(
                          'relative z-10 grid size-10 shrink-0 place-items-center rounded-full border-2 font-display font-bold transition',
                          checked ? 'border-brand bg-brand text-brand-ink' : 'border-line bg-surface text-muted hover:border-brand',
                        )}
                      >
                        {checked ? <Check className="size-5" strokeWidth={3} /> : i + 1}
                      </button>
                      <div className={clsx('card flex-1 p-5 transition', checked && 'opacity-60')}>
                        <h3 className={clsx('font-bold', checked && 'line-through')}>{s.title}</h3>
                        <p className="mt-1.5 text-[15px] leading-relaxed text-muted">{s.description}</p>
                      </div>
                    </motion.li>
                  )
                })}
              </AnimatePresence>
            </ol>
            <div className="card mt-8 flex flex-col items-center gap-4 p-6 text-center sm:flex-row sm:text-left">
              <span className="grid size-12 shrink-0 place-items-center rounded-2xl bg-brand-soft text-brand">
                <Wrench className="size-6" />
              </span>
              <div className="flex-1">
                <p className="font-bold">Not fixed, or not comfortable doing it?</p>
                <p className="text-sm text-muted">Book a rated technician near you. Stop if anything involves mains power or gas.</p>
              </div>
              <Link to={`/explore?q=${encodeURIComponent(asked.split(' ').slice(0, 3).join(' '))}`}>
                <Button>Find a technician</Button>
              </Link>
            </div>
          </motion.div>
        )}
      </div>
    </div>
  )
}
