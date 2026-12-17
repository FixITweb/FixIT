export const ADDIS_ABABA: [number, number] = [9.0108, 38.7613]

/** The browser's position, or an error message a person can act on. */
export function currentPosition(): Promise<[number, number]> {
  return new Promise((resolve, reject) => {
    if (!('geolocation' in navigator)) {
      reject(new Error("This browser can't share your location."))
      return
    }
    navigator.geolocation.getCurrentPosition(
      (p) => resolve([Number(p.coords.latitude.toFixed(6)), Number(p.coords.longitude.toFixed(6))]),
      (e) =>
        reject(
          new Error(
            e.code === e.PERMISSION_DENIED
              ? 'Location is blocked. Allow it in your browser, or pick a spot on the map.'
              : "Couldn't get your location. Pick a spot on the map instead.",
          ),
        ),
      { enableHighAccuracy: true, timeout: 10_000, maximumAge: 60_000 },
    )
  })
}
