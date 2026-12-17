import { describe, expect, it } from 'vitest'
import { GAP, HZ, Simulation, WARNING } from '../src/simulation'
import type { Command } from '../src/simulation'

function run(sim: Simulation, seconds: number, commands = new Map<number, Command[]>()) {
  for (let tick = 0; tick < seconds * HZ; tick++) sim.step(commands.get(tick))
}

describe('traffic', () => {
  it('waits for clearance and lets a tap change service', () => {
    const sim = new Simulation()
    sim.step([{ kind: 'tap', id: 'W' }])
    expect(sim.signals.W.next).toBe('east')
    run(sim, 0.5)
    expect(sim.cars[0][0].next).toBe(0)
    run(sim, 1)
    expect(sim.cars[0][0].next).toBe(1)
  })

  it('commits connected waves with three seconds of travel between starts', () => {
    const sim = new Simulation()
    expect(sim.plan(['W', 'E'])).toBeTypeOf('string')
    expect(sim.plan(['M', 'W'])).toBeTypeOf('string')
    const plan = sim.plan(['W', 'M', 'E'])
    if (typeof plan === 'string') throw new Error(plan)
    expect(plan.map(window => window.start)).toEqual([HZ, 4 * HZ, 7 * HZ])
    sim.step([{ kind: 'wave', path: ['W', 'M', 'E'] }])
    expect(sim.apply({ kind: 'wave', path: ['S', 'M', 'N'] })).toBeTypeOf('string')
    run(sim, 4)
    expect(sim.signals.M.axis).toBe('east')
    run(sim, 3)
    expect(sim.signals.E.axis).toBe('east')
    run(sim, 3)
    expect(sim.waveActive).toBe(false)
  })

  it('registers a blocked green and clears it after opening the downstream light', () => {
    const sim = new Simulation('jam')
    sim.step([{ kind: 'wave', path: ['W', 'M', 'E'] }])
    let blocked = false
    let recovered = false
    for (let i = 0; i < 16 * HZ; i++) {
      sim.step()
      if (sim.blocked.has('M')) blocked = true
      if (blocked && !sim.blocked.has('M') && sim.signals.M.occupant !== undefined) recovered = true
    }
    expect(blocked).toBe(true)
    expect(recovered).toBe(true)
  })

  it('delivers more traffic when the exit is cleared before a wave in the jam fixture', () => {
    const swept = new Simulation('jam')
    const cleared = new Simulation('jam')
    const wave = { kind: 'wave', path: ['W', 'M', 'E'] } as const
    run(swept, 15, new Map([[0, [{ ...wave, path: [...wave.path] }]]]))
    run(cleared, 15, new Map([
      [0, [{ kind: 'tap', id: 'E' }]],
      [75, [{ ...wave, path: [...wave.path] }]],
    ]))
    expect(cleared.deliveries).toBeGreaterThan(swept.deliveries)
  })

  it.each<Command>([
    { kind: 'wave', path: ['W', 'M', 'E'] },
    { kind: 'wave', path: ['S', 'M', 'N'] },
  ])('rewards a clean opening wave exactly once at delivery', command => {
    const sim = new Simulation()
    let cleanChain = false
    for (let tick = 0; tick < 12 * HZ; tick++) {
      sim.step(tick === 0 ? [command] : [])
      if (sim.cues.includes('chain')) cleanChain = true
    }
    expect(cleanChain).toBe(true)
    expect(sim.links).toBeGreaterThanOrEqual(2)
    expect(sim.score).toBe(sim.deliveries * 10 + sim.links * 2)
  })

  it('counts unspawned trips towards pressure and lets a last-tick rescue count', () => {
    const sim = new Simulation('empty')
    sim.waiting[0] = 8
    sim.step()
    expect(sim.count(0)).toBe(8)
    expect(sim.danger[0]).toBe(1)
    sim.danger[0] = WARNING - 1
    sim.waiting[0]--
    sim.step()
    expect(sim.lost).toBeUndefined()
    expect(sim.danger[0]).toBe(WARNING - 3)
    sim.waiting[0]++
    run(sim, 0.2)
    expect(sim.lost).toBe(0)
  })

  it('keeps traffic separated and conserves arrivals throughout the run', () => {
    const sim = new Simulation()
    for (let tick = 0; tick < 600 * HZ && sim.lost === undefined; tick++) {
      sim.step()
      for (const lane of sim.cars) {
        for (let i = 1; i < lane.length; i++) expect(lane[i - 1].position - lane[i].position).toBeGreaterThanOrEqual(GAP)
      }
      expect(sim.cars.flat().length + sim.waiting.reduce((n, x) => n + x, 0) + sim.deliveries).toBe(sim.arrivals)
      const crossing = sim.cars.flat().filter(car => car.crossing).map(car => car.crossing)
      expect(new Set(crossing).size).toBe(crossing.length)
    }
    expect(sim.tick).toBeGreaterThan(90 * HZ)
    expect(sim.lost).toBeDefined()
    expect(sim.danger[sim.lost!]).toBe(WARNING)
  })

  it('replays identical state with commands applied at the same ticks', () => {
    const script = new Map<number, Command[]>([
      [0, [{ kind: 'wave', path: ['W', 'M', 'E'] }]],
      [240, [{ kind: 'tap', id: 'N' }]],
      [490, [{ kind: 'wave', path: ['S', 'M', 'N'] }]],
    ])
    const first = new Simulation()
    const second = new Simulation()
    run(first, 180, script)
    run(second, 180, script)
    expect(second).toEqual(first)
  })
})
