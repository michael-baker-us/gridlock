export type Axis = 'east' | 'north'
export type LightId = 'W' | 'M' | 'E' | 'S' | 'N'
export type Point = readonly [x: number, z: number]
export type Route = {
  name: string
  destination: string
  axis: Axis
  origin: Point
  length: number
  stops: { light: LightId; at: number }[]
}

export const lights: Record<LightId, { name: string; point: Point; initial: Axis }> = {
  W: { name: 'Ferry', point: [-10.8, 0], initial: 'north' },
  M: { name: 'Market', point: [0, 0], initial: 'east' },
  E: { name: 'Station', point: [10.8, 0], initial: 'north' },
  S: { name: 'Orchard', point: [0, 10.8], initial: 'east' },
  N: { name: 'Pier', point: [0, -10.8], initial: 'north' },
}
export const lightIds = Object.keys(lights) as LightId[]
export const avenues: Record<Axis, LightId[]> = { east: ['W', 'M', 'E'], north: ['S', 'M', 'N'] }
export const routes: Route[] = [
  { name: 'Ferry', destination: 'Station', axis: 'east', origin: [-19.6, 0], length: 39.2,
    stops: [{ light: 'W', at: 7.8 }, { light: 'M', at: 18.6 }, { light: 'E', at: 29.4 }] },
  { name: 'Orchard', destination: 'Pier', axis: 'north', origin: [0, 19.6], length: 39.2,
    stops: [{ light: 'S', at: 7.8 }, { light: 'M', at: 18.6 }, { light: 'N', at: 29.4 }] },
  { name: 'Mill', destination: 'Hotel', axis: 'north', origin: [-10.8, 8.8], length: 15.8,
    stops: [{ light: 'W', at: 7.8 }] },
  { name: 'Docks', destination: 'Depot', axis: 'north', origin: [10.8, 8.8], length: 15.8,
    stops: [{ light: 'E', at: 7.8 }] },
  { name: 'Bakery', destination: 'Park', axis: 'east', origin: [-8.8, -10.8], length: 17.6,
    stops: [{ light: 'N', at: 7.8 }] },
  { name: 'School', destination: 'Beach', axis: 'east', origin: [-8.8, 10.8], length: 17.6,
    stops: [{ light: 'S', at: 7.8 }] },
]

export function pointOn(route: Route, distance: number): Point {
  const [x, z] = route.origin
  return route.axis === 'east' ? [x + distance, z] : [x, z - distance]
}

export function waveAxis(path: readonly LightId[]): Axis | undefined {
  if (path.length < 2 || path.length > 3) return
  return (['east', 'north'] as const).find(axis => {
    const avenue = avenues[axis]
    const start = avenue.indexOf(path[0])
    return start >= 0 && path.every((id, index) => avenue[start + index] === id)
  })
}
