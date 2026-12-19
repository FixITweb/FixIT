export type Role = 'customer' | 'worker'

export interface User {
  id: number
  username: string
  role: Role
  created_at: string
  latitude: number | null
  longitude: number | null
  phone_number: string | null
  first_name: string
  last_name: string
  email: string
}

export interface WorkerSummary {
  id: number
  username: string
  first_name?: string
  last_name?: string
}

export interface Service {
  id: number
  title: string
  description: string
  category: string
  price: number
  rating: number
  created_at: string
  distance?: number | null
  latitude: number
  longitude: number
  worker: WorkerSummary
}

export type BookingStatus = 'pending' | 'accepted' | 'completed' | 'rejected'

export interface Booking {
  id: number
  status: BookingStatus
  is_rated: boolean
  note: string
  scheduled_for: string | null
  created_at: string
  updated_at: string
  service: Service
  customer: Pick<User, 'id' | 'username' | 'role' | 'first_name' | 'last_name' | 'latitude' | 'longitude'>
  customerPhone: string | null
  workerPhone: string | null
}

export interface JobRequest {
  id: number
  title: string
  description: string
  category: string
  budget: number
  status: 'waiting' | 'matched' | 'completed'
  created_at: string
}

export interface Notification {
  id: number
  message: string
  service_id: number | null
  service_title: string | null
  is_read: boolean
  created_at: string
}

export interface Rating {
  id: number
  worker_id: number
  rating: number
  review: string
  customer_id: number | null
  customer_name: string
  created_at: string
}

export interface WorkerProfile {
  id: number
  username: string
  first_name: string
  last_name: string
  member_since: string
  rating: number
  total_ratings: number
  completed_jobs: number
  services: Service[]
}

export interface Dashboard {
  username: string
  rating: number
  total_ratings: number
  total_earnings: number
  active_bookings: number
  pending_bookings: number
  accepted_bookings: number
  completed_bookings: number
  rejected_bookings: number
  total_services: number
}

export interface GuideStep {
  title: string
  description: string
}

export interface ServiceFilters {
  search?: string
  category?: string
  min_price?: number
  max_price?: number
  rating?: number
  radius?: number
  sort?: 'distance' | 'rating' | 'newest' | 'price_low' | 'price_high' | 'name'
}
