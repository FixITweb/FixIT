import { keepPreviousData, useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { api, apiWithHeaders } from './api'
import type {
  Booking,
  BookingStatus,
  Dashboard,
  GuideStep,
  JobRequest,
  Notification,
  Rating,
  Service,
  ServiceFilters,
  User,
  WorkerProfile,
} from './types'

export const keys = {
  services: (f?: ServiceFilters) => ['services', f ?? {}] as const,
  service: (id: number) => ['service', id] as const,
  myServices: ['my-services'] as const,
  categories: ['categories'] as const,
  bookings: ['bookings'] as const,
  requests: ['requests'] as const,
  notifications: ['notifications'] as const,
  dashboard: ['dashboard'] as const,
  ratings: (workerId: number) => ['ratings', workerId] as const,
  worker: (id: number) => ['worker', id] as const,
}

// ---------- reads ----------

export const useServices = (filters: ServiceFilters) =>
  useQuery({
    queryKey: keys.services(filters),
    queryFn: ({ signal }) => api<Service[]>('services/', { query: { ...filters }, signal }),
    placeholderData: keepPreviousData,
  })

export const useService = (id: number) =>
  useQuery({ queryKey: keys.service(id), queryFn: () => api<Service>(`services/${id}/`), enabled: id > 0 })

export const useMyServices = () =>
  useQuery({ queryKey: keys.myServices, queryFn: () => api<Service[]>('my-services/') })

export const useCategories = () =>
  useQuery({ queryKey: keys.categories, queryFn: () => api<string[]>('categories/'), staleTime: 5 * 60_000 })

export const useBookings = () =>
  useQuery({ queryKey: keys.bookings, queryFn: () => api<Booking[]>('bookings/'), refetchInterval: 30_000 })

export const useRequests = () =>
  useQuery({ queryKey: keys.requests, queryFn: () => api<JobRequest[]>('requests/') })

export const useNotifications = () =>
  useQuery({
    queryKey: keys.notifications,
    queryFn: () => api<Notification[]>('notifications/'),
    refetchInterval: 30_000,
  })

export const useDashboard = () =>
  useQuery({ queryKey: keys.dashboard, queryFn: () => api<Dashboard>('worker/dashboard/'), refetchInterval: 30_000 })

export const useRatings = (workerId: number) =>
  useQuery({
    queryKey: keys.ratings(workerId),
    enabled: workerId > 0,
    queryFn: async () => {
      const { data, headers } = await apiWithHeaders<Rating[]>(`ratings/${workerId}/`)
      return {
        ratings: data ?? [],
        average: Number(headers.get('X-Average-Rating') ?? 0) || avg(data ?? []),
        total: Number(headers.get('X-Total-Ratings') ?? data?.length ?? 0),
      }
    },
  })

const avg = (r: Rating[]) => (r.length ? r.reduce((s, x) => s + x.rating, 0) / r.length : 0)

export const useWorker = (id: number) =>
  useQuery({ queryKey: keys.worker(id), queryFn: () => api<WorkerProfile>(`workers/${id}/`), enabled: id > 0 })

// ---------- writes ----------

function useInvalidate() {
  const qc = useQueryClient()
  return (...queryKeys: readonly (readonly unknown[])[]) =>
    Promise.all(queryKeys.map((k) => qc.invalidateQueries({ queryKey: k })))
}

export function useCreateBooking() {
  const invalidate = useInvalidate()
  return useMutation({
    mutationFn: (input: { service_id: number; note?: string; scheduled_for?: string | null }) =>
      api<Booking>('bookings/', { method: 'POST', body: input }),
    onSuccess: () => invalidate(keys.bookings, keys.requests),
  })
}

export function useCancelBooking() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (id: number) => api(`booking/delete/${id}/`, { method: 'DELETE' }),
    // Optimistic: the card disappears at once and comes back if the server says no.
    onMutate: async (id) => {
      await qc.cancelQueries({ queryKey: keys.bookings })
      const previous = qc.getQueryData<Booking[]>(keys.bookings)
      qc.setQueryData<Booking[]>(keys.bookings, (old) => old?.filter((b) => b.id !== id))
      return { previous }
    },
    onError: (_e, _id, ctx) => ctx?.previous && qc.setQueryData(keys.bookings, ctx.previous),
    onSettled: () => qc.invalidateQueries({ queryKey: keys.bookings }),
  })
}

export function useUpdateBookingStatus() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: ({ id, status }: { id: number; status: BookingStatus }) =>
      api<Booking>(`bookings/${id}/`, { method: 'PUT', body: { status } }),
    onMutate: async ({ id, status }) => {
      await qc.cancelQueries({ queryKey: keys.bookings })
      const previous = qc.getQueryData<Booking[]>(keys.bookings)
      qc.setQueryData<Booking[]>(keys.bookings, (old) => old?.map((b) => (b.id === id ? { ...b, status } : b)))
      return { previous }
    },
    onError: (_e, _v, ctx) => ctx?.previous && qc.setQueryData(keys.bookings, ctx.previous),
    onSettled: () => {
      qc.invalidateQueries({ queryKey: keys.bookings })
      qc.invalidateQueries({ queryKey: keys.dashboard })
    },
  })
}

export function useRateWorker() {
  const invalidate = useInvalidate()
  return useMutation({
    mutationFn: (input: { worker_id: number; rating: number; review: string }) =>
      api<{ average_rating: number }>('ratings/', { method: 'POST', body: input }),
    onSuccess: (_d, v) => invalidate(keys.bookings, keys.ratings(v.worker_id), ['services'], keys.worker(v.worker_id)),
  })
}

export type ServiceInput = Pick<Service, 'title' | 'description' | 'category' | 'price' | 'latitude' | 'longitude'>

export function useSaveService() {
  const invalidate = useInvalidate()
  return useMutation({
    mutationFn: ({ id, ...body }: ServiceInput & { id?: number }) =>
      id
        ? api<Service>(`services/${id}/`, { method: 'PUT', body })
        : api<Service>('services/', { method: 'POST', body }),
    onSuccess: () => invalidate(keys.myServices, ['services'], keys.categories, keys.dashboard),
  })
}

export function useDeleteService() {
  const invalidate = useInvalidate()
  return useMutation({
    mutationFn: (id: number) => api(`services/${id}/`, { method: 'DELETE' }),
    onSuccess: () => invalidate(keys.myServices, ['services'], keys.categories, keys.dashboard),
  })
}

export function useCreateRequest() {
  const invalidate = useInvalidate()
  return useMutation({
    mutationFn: (body: Pick<JobRequest, 'title' | 'description' | 'category' | 'budget'>) =>
      api<JobRequest>('requests/', { method: 'POST', body }),
    onSuccess: () => invalidate(keys.requests, keys.notifications),
  })
}

export function useDeleteRequest() {
  const invalidate = useInvalidate()
  return useMutation({
    mutationFn: (id: number) => api(`requests/${id}/`, { method: 'DELETE' }),
    onSuccess: () => invalidate(keys.requests),
  })
}

export function useMarkRead() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (id: number | 'all') =>
      id === 'all'
        ? api('notifications/read-all/', { method: 'PUT' })
        : api(`notifications/${id}/`, { method: 'PUT' }),
    onMutate: async (id) => {
      await qc.cancelQueries({ queryKey: keys.notifications })
      qc.setQueryData<Notification[]>(keys.notifications, (old) =>
        old?.map((n) => (id === 'all' || n.id === id ? { ...n, is_read: true } : n)),
      )
    },
    onSettled: () => qc.invalidateQueries({ queryKey: keys.notifications }),
  })
}

export function useUpdateProfile() {
  return useMutation({
    mutationFn: (body: Partial<Pick<User, 'first_name' | 'last_name' | 'email' | 'phone_number' | 'latitude' | 'longitude'>>) =>
      api<User>('auth/profile/', { method: 'PATCH', body }),
  })
}

export function useAiGuide() {
  return useMutation({
    mutationFn: (user_prompt: string) =>
      api<{ status: string; guide: GuideStep[] }>('ai-guide/', { method: 'POST', body: { user_prompt } }),
  })
}
