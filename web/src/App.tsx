import { lazy, Suspense, type ReactNode } from 'react'
import { Navigate, Route, Routes, useLocation } from 'react-router'
import { Loader2 } from 'lucide-react'
import { homeFor, useAuth } from './lib/auth'
import type { Role } from './lib/types'
import { AppShell } from './components/layout/AppShell'
import Landing from './pages/Landing'
import { LoginPage, RegisterPage } from './pages/Auth'

// Signed-in pages load on demand, so the landing page stays small.
const Explore = lazy(() => import('./pages/customer/Explore'))
const ServiceDetail = lazy(() => import('./pages/ServiceDetail'))
const WorkerPublic = lazy(() => import('./pages/WorkerPublic'))
const Bookings = lazy(() => import('./pages/customer/Bookings'))
const Requests = lazy(() => import('./pages/customer/Requests'))
const Guide = lazy(() => import('./pages/customer/Guide'))
const Notifications = lazy(() => import('./pages/Notifications'))
const Profile = lazy(() => import('./pages/Profile'))
const Dashboard = lazy(() => import('./pages/worker/Dashboard'))
const WorkerServices = lazy(() => import('./pages/worker/Services'))
const WorkerJobs = lazy(() => import('./pages/worker/Jobs'))
const WorkerReviews = lazy(() => import('./pages/worker/Reviews'))
const NotFound = lazy(() => import('./pages/NotFound'))

export function FullPageSpinner() {
  return (
    <div className="grid min-h-[50dvh] place-items-center" role="status" aria-label="Loading">
      <Loader2 className="size-7 animate-spin text-brand" />
    </div>
  )
}

function RequireAuth({ role, children }: { role?: Role; children: ReactNode }) {
  const { user, loading } = useAuth()
  const location = useLocation()
  if (loading) return <FullPageSpinner />
  if (!user) return <Navigate to="/login" replace state={{ from: location.pathname }} />
  if (role && user.role !== role) return <Navigate to={homeFor(user.role)} replace />
  return <>{children}</>
}

function GuestOnly({ children }: { children: ReactNode }) {
  const { user, loading } = useAuth()
  if (loading) return <FullPageSpinner />
  if (user) return <Navigate to={homeFor(user.role)} replace />
  return <>{children}</>
}

export function App() {
  return (
    <Suspense fallback={<FullPageSpinner />}>
      <Routes>
        <Route path="/" element={<Landing />} />
        <Route path="/login" element={<GuestOnly><LoginPage /></GuestOnly>} />
        <Route path="/register" element={<GuestOnly><RegisterPage /></GuestOnly>} />

        <Route element={<RequireAuth><AppShell /></RequireAuth>}>
          <Route path="/services/:id" element={<ServiceDetail />} />
          <Route path="/workers/:id" element={<WorkerPublic />} />
          <Route path="/notifications" element={<Notifications />} />
          <Route path="/profile" element={<Profile />} />

          <Route path="/explore" element={<RequireAuth role="customer"><Explore /></RequireAuth>} />
          <Route path="/bookings" element={<RequireAuth role="customer"><Bookings /></RequireAuth>} />
          <Route path="/requests" element={<RequireAuth role="customer"><Requests /></RequireAuth>} />
          <Route path="/guide" element={<RequireAuth role="customer"><Guide /></RequireAuth>} />

          <Route path="/worker" element={<RequireAuth role="worker"><Dashboard /></RequireAuth>} />
          <Route path="/worker/services" element={<RequireAuth role="worker"><WorkerServices /></RequireAuth>} />
          <Route path="/worker/jobs" element={<RequireAuth role="worker"><WorkerJobs /></RequireAuth>} />
          <Route path="/worker/reviews" element={<RequireAuth role="worker"><WorkerReviews /></RequireAuth>} />
        </Route>

        <Route path="*" element={<NotFound />} />
      </Routes>
    </Suspense>
  )
}
