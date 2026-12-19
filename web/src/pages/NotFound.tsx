import { Link } from 'react-router'
import { motion } from 'motion/react'
import { Wrench } from 'lucide-react'
import { homeFor, useAuth } from '../lib/auth'
import { Button } from '../components/ui/primitives'

export default function NotFound() {
  const { user } = useAuth()
  return (
    <div className="hero-glow grid min-h-dvh place-items-center px-6 text-center">
      <div>
        <motion.div
          animate={{ rotate: [0, -18, 14, -8, 0] }}
          transition={{ duration: 1.4, repeat: Infinity, repeatDelay: 1.2 }}
          className="mx-auto grid size-20 place-items-center rounded-3xl bg-brand text-brand-ink"
        >
          <Wrench className="size-10" />
        </motion.div>
        <p className="mt-8 font-display text-7xl font-bold text-brand">404</p>
        <h1 className="mt-2 text-2xl font-bold">This page needs fixing</h1>
        <p className="mt-2 text-muted">We couldn't find what you were looking for.</p>
        <Link to={user ? homeFor(user.role) : '/'} className="mt-8 inline-block">
          <Button size="lg">Take me home</Button>
        </Link>
      </div>
    </div>
  )
}
