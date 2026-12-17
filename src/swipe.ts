import { avenues } from './board'
import type { LightId, Point } from './board'

export const SWIPE_DISTANCE = 18

function alignment([x, y]: Point, [dx, dy]: Point) {
  return (x * dx + y * dy) / (Math.hypot(x, y) * Math.hypot(dx, dy))
}

export function swipePath(delta: Point, directions: Record<keyof typeof avenues, Point>, anchor?: LightId): LightId[] {
  if (Math.hypot(...delta) < SWIPE_DISTANCE) return []
  const east = alignment(delta, directions.east)
  const north = alignment(delta, directions.north)
  if (Math.max(east, north) < 0.65) return []
  const route = avenues[east >= north ? 'east' : 'north']
  return route.slice(anchor === 'M' ? 1 : 0)
}
