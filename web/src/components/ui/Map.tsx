import { useEffect, useMemo } from 'react'
import L from 'leaflet'
import { MapContainer, Marker, Popup, TileLayer, useMap, useMapEvents } from 'react-leaflet'
import type { Service } from '../../lib/types'
import { money } from '../../lib/format'

function pin(color: string, label?: string) {
  return L.divIcon({
    className: '',
    iconSize: [36, 44],
    iconAnchor: [18, 42],
    popupAnchor: [0, -38],
    html: `<div style="position:relative;width:36px;height:44px;filter:drop-shadow(0 6px 10px rgba(4,47,46,.35))">
      <svg viewBox="0 0 36 44" width="36" height="44"><path d="M18 43s15-13.4 15-25A15 15 0 1 0 3 18c0 11.6 15 25 15 25z" fill="${color}" stroke="white" stroke-width="2.5"/></svg>
      <span style="position:absolute;top:8px;left:0;right:0;text-align:center;color:white;font:700 11px 'DM Sans Variable',sans-serif">${label ?? ''}</span>
    </div>`,
  })
}

const youIcon = L.divIcon({
  className: '',
  iconSize: [22, 22],
  iconAnchor: [11, 11],
  html: `<span style="display:block;width:22px;height:22px;border-radius:50%;background:#3b82f6;border:4px solid white;box-shadow:0 0 0 6px rgba(59,130,246,.25)"></span>`,
})

const TILE = 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png'
const ATTRIBUTION = '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>'

/** Leaflet measures its box once; re-measure whenever the box changes size
    (lazy loading, page transitions, sidebars), or tiles render in patches. */
function AutoResize() {
  const map = useMap()
  useEffect(() => {
    const el = map.getContainer()
    const ro = new ResizeObserver(() => map.invalidateSize())
    ro.observe(el)
    const t = setTimeout(() => map.invalidateSize(), 350)
    return () => {
      ro.disconnect()
      clearTimeout(t)
    }
  }, [map])
  return null
}

function FitBounds({ points }: { points: [number, number][] }) {
  const map = useMap()
  useEffect(() => {
    if (points.length === 1) map.setView(points[0], 14)
    else if (points.length > 1) map.fitBounds(L.latLngBounds(points), { padding: [40, 40], maxZoom: 15 })
  }, [map, points])
  return null
}

export function ServicesMap({
  services,
  you,
  onSelect,
  className = 'h-[420px]',
}: {
  services: Service[]
  you?: [number, number] | null
  onSelect?: (s: Service) => void
  className?: string
}) {
  const points = useMemo(() => {
    const p: [number, number][] = services.map((s) => [s.latitude, s.longitude])
    if (you) p.push(you)
    return p
  }, [services, you])
  const center = points[0] ?? [9.0108, 38.7613]
  return (
    <MapContainer center={center} zoom={13} scrollWheelZoom className={`w-full overflow-hidden rounded-2xl ${className}`}>
      <TileLayer url={TILE} attribution={ATTRIBUTION} />
      <AutoResize />
      <FitBounds points={points} />
      {you && <Marker position={you} icon={youIcon} />}
      {services.map((s) => (
        <Marker
          key={s.id}
          position={[s.latitude, s.longitude]}
          icon={pin('#0F766E', money(s.price))}
          eventHandlers={onSelect ? { click: () => onSelect(s) } : undefined}
        >
          {!onSelect && (
            <Popup>
              <strong>{s.title}</strong>
              <br />
              {money(s.price)}
            </Popup>
          )}
        </Marker>
      ))}
    </MapContainer>
  )
}

function ClickToPick({ onPick }: { onPick: (p: [number, number]) => void }) {
  useMapEvents({
    click(e) {
      onPick([Number(e.latlng.lat.toFixed(6)), Number(e.latlng.lng.toFixed(6))])
    },
  })
  return null
}

function Recenter({ at }: { at: [number, number] }) {
  const map = useMap()
  useEffect(() => {
    map.setView(at, Math.max(map.getZoom(), 14))
  }, [map, at])
  return null
}

export function LocationPicker({
  value,
  onChange,
  className = 'h-64',
}: {
  value: [number, number]
  onChange: (p: [number, number]) => void
  className?: string
}) {
  const icon = useMemo(() => pin('#0F766E'), [])
  return (
    <MapContainer center={value} zoom={14} scrollWheelZoom className={`w-full overflow-hidden rounded-2xl border border-line ${className}`}>
      <TileLayer url={TILE} attribution={ATTRIBUTION} />
      <AutoResize />
      <ClickToPick onPick={onChange} />
      <Recenter at={value} />
      <Marker
        position={value}
        icon={icon}
        draggable
        eventHandlers={{
          dragend: (e) => {
            const ll = (e.target as L.Marker).getLatLng()
            onChange([Number(ll.lat.toFixed(6)), Number(ll.lng.toFixed(6))])
          },
        }}
      />
    </MapContainer>
  )
}
