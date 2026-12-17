import { lightIds, lights, routes, waveAxis } from './board'
import type { Axis, LightId } from './board'

export const HZ = 30
export const CRUISE = 120
export const GAP = 1020
export const CLEARANCE = HZ
export const WARNING = 15 * HZ
const CROSSING = 2650
const MIN_GREEN = 2 * HZ
const AUTO_GREEN = 4 * HZ
const WAVE_GREEN = 3 * HZ
const other = (axis: Axis): Axis => axis === 'east' ? 'north' : 'east'

export type Command = { kind: 'tap'; id: LightId } | { kind: 'wave'; path: LightId[] }
type Window = { id: LightId; axis: Axis; start: number; end: number }
type Signal = {
  axis: Axis
  since: number
  next?: Axis
  opens: number
  pending: boolean
  owed?: Axis
  occupant?: number
  window?: Window
}
type Car = {
  id: number
  position: number
  previous: number
  speed: number
  next: number
  crossing?: LightId
  crossingExit: number
  stopped: number
  links: number
}
type Arrival = { tick: number; route: number }
export type Cue = 'place' | 'green' | 'link' | 'chain' | 'delivery' | 'warning' | 'lost'

function demand(tick: number): Arrival[] {
  if (tick < 30 * HZ) {
    const opening = [[5, 1], [6, 2], [9, 0], [12, 4], [14, 1], [16, 3], [18, 0], [19, 0], [23, 5], [27, 1]]
    return opening.filter(([second]) => tick === second * HZ).map(([, route]) => ({ tick, route }))
  }
  const round = Math.floor((tick - 30 * HZ) / (30 * HZ))
  const time = tick % (30 * HZ)
  const first = round % 2
  const count = Math.min(9, 4 + Math.floor(round / 2))
  const secondStart = Math.max(2, 13 - round) * HZ
  const arrivals: Arrival[] = []
  for (let index = 0; index < count; index++) {
    if (time === HZ + index * 22) arrivals.push({ tick, route: first })
    if (time === secondStart + index * 24) arrivals.push({ tick, route: 1 - first })
  }
  for (let local = 0; local < 4; local++) {
    if (time === (3 + local * 5) * HZ || (round >= 3 && time === (10 + local * 3) * HZ)) {
      arrivals.push({ tick, route: local + 2 })
    }
  }
  if (round >= 4 && (time === 20 * HZ || time === 24 * HZ)) arrivals.push({ tick, route: first })
  if (round >= 4 && time >= 21 * HZ && time <= 26 * HZ && time % HZ === 0) {
    arrivals.push({ tick, route: 1 - first })
  }
  return arrivals
}

export class Simulation {
  tick = 0
  score = 0
  deliveries = 0
  links = 0
  lost: number | undefined
  waveEnd = 0
  cars: Car[][] = routes.map(() => [])
  waiting = routes.map(() => 0)
  danger = routes.map(() => 0)
  signals = Object.fromEntries(lightIds.map(id => [id, {
    axis: lights[id].initial, since: id === 'W' || id === 'S' ? -MIN_GREEN : 0,
    opens: 0, pending: false,
  }])) as Record<LightId, Signal>
  cues: Cue[] = []
  blocked = new Set<LightId>()
  arrivals = 0
  private serial = 0

  constructor(readonly fixture: 'opening' | 'jam' | 'empty' = 'opening') {
    if (fixture === 'opening') {
      this.seedCars(0, [7.8, 6.72, 5.64, 4.56])
      this.seedCars(1, [7.8, 6.72, 5.64])
      this.seedCars(2, [5.7])
    }
    if (fixture === 'jam') {
      this.seedCars(0, [29.4, 28.38, 27.36, 26.34, 25.32, 24.3, 23.28, 22.26,
        7.8, 6.78, 5.76, 4.74, 3.72, 2.7])
      this.seedCars(1, [7.8, 6.78, 5.76, 4.74, 3.72])
      this.seedCars(3, [6.8])
    }
  }

  private seedCars(routeIndex: number, positions: number[]) {
    for (const distance of positions) {
      const next = routes[routeIndex].stops.filter(stop => stop.at < distance).length
      this.cars[routeIndex].push(this.newCar(Math.round(distance * 1000), next))
      this.arrivals++
    }
  }

  private newCar(position = 0, next = 0): Car {
    return { id: ++this.serial, position, previous: position, speed: 0, next,
      crossingExit: 0, stopped: 0, links: 0 }
  }

  count(route: number) {
    return this.waiting[route] + this.cars[route].filter(car => car.next === 0).length
  }

  get waveActive() {
    return this.waveEnd > this.tick
  }

  forecast() {
    if (this.fixture !== 'opening' || this.tick < 25 * HZ) return
    const burst = Math.floor((this.tick + 5 * HZ - HZ) / (30 * HZ)) * 30 * HZ + HZ
    const seconds = Math.ceil((burst - this.tick) / HZ)
    if (seconds > 0 && seconds <= 5) {
      return { name: routes[(Math.floor(burst / (30 * HZ)) - 1) % 2].name, seconds }
    }
  }

  plan(path: LightId[]): Window[] | string {
    const axis = waveAxis(path)
    if (!axis) return 'Follow a marked avenue'
    if (this.waveActive) return 'Wave already in progress'
    let launch = this.tick
    for (const [index, id] of path.entries()) {
      const signal = this.signals[id]
      if (signal.pending) return 'Let the requested turn finish'
      const settled = signal.next ?? signal.axis
      const began = signal.next ? signal.opens : signal.since
      let earliest = signal.next ? signal.opens : this.tick
      if (settled !== axis) earliest = Math.max(this.tick, began + MIN_GREEN) + CLEARANCE
      if (signal.owed && signal.owed !== axis && settled === axis) {
        earliest = Math.max(this.tick, began + MIN_GREEN) + 2 * CLEARANCE + MIN_GREEN
      }
      launch = Math.max(launch, earliest - index * 3 * HZ)
    }
    return path.map((id, index) => {
      const start = launch + index * 3 * HZ
      return { id, axis, start, end: start + WAVE_GREEN }
    })
  }

  apply(command: Command): string | undefined {
    if (this.lost !== undefined) return 'Run finished'
    if (command.kind === 'tap') {
      const signal = this.signals[command.id]
      if (signal.window) return 'Light reserved for the wave'
      if (signal.pending || signal.next) return 'Switch already queued'
      signal.pending = true
    } else {
      const plan = this.plan(command.path)
      if (typeof plan === 'string') return plan
      plan.forEach(window => { this.signals[window.id].window = window })
      this.waveEnd = plan.at(-1)!.end
    }
    return
  }

  private queueAt(id: LightId, axis: Axis) {
    return routes.some((route, i) => route.axis === axis &&
      (this.cars[i].some(car => route.stops[car.next]?.light === id) ||
        (route.stops[0].light === id && this.waiting[i] > 0)))
  }

  private requestSwitch(signal: Signal) {
    signal.next = other(signal.axis)
    signal.opens = this.tick + CLEARANCE
    signal.pending = false
  }

  private updateSignals() {
    for (const id of lightIds) {
      const signal = this.signals[id]
      if (signal.next) {
        if (this.tick >= signal.opens && signal.occupant === undefined) {
          signal.axis = signal.next
          signal.next = undefined
          signal.since = this.tick
          if (signal.owed === signal.axis) signal.owed = undefined
          this.cues.push('green')
        } else continue
      }
      if (signal.window && this.tick >= signal.window.end) {
        if (this.queueAt(id, other(signal.axis))) signal.owed = other(signal.axis)
        signal.window = undefined
      }
      const early = this.tick - signal.since >= MIN_GREEN
      const window = signal.window
      if (window) {
        if (early && signal.axis !== window.axis && this.tick >= window.start - CLEARANCE) {
          this.requestSwitch(signal)
        } else if (early && signal.axis === window.axis &&
          this.tick + MIN_GREEN + 2 * CLEARANCE <= window.start &&
          (signal.owed || this.queueAt(id, other(signal.axis)))) {
          this.requestSwitch(signal)
        }
      } else if (early && (signal.pending || signal.owed ||
        (this.tick - signal.since >= AUTO_GREEN && this.queueAt(id, other(signal.axis))))) {
        this.requestSwitch(signal)
      }
    }
  }

  step(commands: readonly Command[] = []) {
    if (this.lost !== undefined) return
    this.cues.length = 0
    this.blocked.clear()
    for (const command of commands) if (!this.apply(command)) this.cues.push('place')
    this.updateSignals()
    if (this.fixture === 'opening') {
      for (const arrival of demand(this.tick)) {
        this.waiting[arrival.route]++
        this.arrivals++
      }
    }
    routes.forEach((route, index) => {
      const lane = this.cars[index]
      if (this.waiting[index] && (!lane.length || lane.at(-1)!.position >= GAP)) {
        lane.push(this.newCar())
        this.waiting[index]--
      }
      let leader = Infinity
      let delivered = 0
      for (const car of lane) {
        const stop = route.stops[car.next]
        const line = stop ? Math.round(stop.at * 1000) : Infinity
        car.previous = car.position
        if (stop && !car.crossing && line - car.position <= 105) {
          const signal = this.signals[stop.light]
          if (!signal.next && signal.axis === route.axis && signal.occupant === undefined) {
            if (leader - GAP >= line + CROSSING) {
              signal.occupant = car.id
              car.crossing = stop.light
              car.crossingExit = line + CROSSING
              if (car.next > 0 && car.stopped < 9) {
                car.links++
                this.cues.push(car.links === 2 ? 'chain' : 'link')
              }
              car.next++
              car.stopped = 0
              car.speed = CRUISE
            } else {
              this.blocked.add(stop.light)
            }
          }
        }
        const limit = Math.min(leader - GAP, car.crossing ? Infinity : line)
        const free = Math.max(0, limit - car.position)
        const brake = Math.floor(Math.sqrt(2 * 10 * free))
        car.speed = Math.min(CRUISE, car.speed + 9, brake, free)
        car.position += car.speed
        if (car.speed < CRUISE / 10 && car.next > 0) car.stopped++
        else if (car.stopped < 9) car.stopped = 0
        if (car.crossing && car.position >= car.crossingExit) {
          this.signals[car.crossing].occupant = undefined
          car.crossing = undefined
        }
        leader = car.position
        if (car.position >= route.length * 1000 + 700) {
          delivered++
          this.deliveries++
          this.links += car.links
          this.score += 10 + 2 * car.links
          this.cues.push('delivery')
        }
      }
      if (delivered) lane.splice(0, delivered)
    })
    for (let i = 0; i < routes.length; i++) {
      const prior = this.danger[i]
      this.danger[i] = Math.max(0, prior + (this.count(i) >= 8 ? 1 : -2))
      if (this.danger[i] === 10 * HZ) this.cues.push('warning')
      if (this.danger[i] >= WARNING && this.lost === undefined) this.lost = i
    }
    if (this.lost !== undefined) this.cues.push('lost')
    this.tick++
  }
}
