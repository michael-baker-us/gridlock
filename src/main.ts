import './style.css'
import { GameAudio } from './audio'
import { avenues, lightIds, lights, pointOn, routes, waveAxis } from './board'
import type { LightId, Point } from './board'
import { HZ, Simulation, WARNING } from './simulation'
import type { Command } from './simulation'
import { TownView } from './view'

const byId = <T extends HTMLElement = HTMLElement>(id: string) => document.getElementById(id) as T
const map = byId('map')
const lightLayer = byId('light-layer')
const markers = byId('map-labels')
const lines = byId('map-lines')
const startButton = byId<HTMLButtonElement>('start')
const pauseButton = byId<HTMLButtonElement>('pause')
const soundButton = byId<HTMLButtonElement>('sound')
const motion = byId<HTMLInputElement>('motion')
const toast = byId('map-toast')
const message = byId('map-message')
const primary = byId<HTMLButtonElement>('message-primary')
const restart = byId<HTMLButtonElement>('message-restart')
const audio = new GameAudio()
const flags = new URLSearchParams(location.search)
const tapsOnly = flags.has('taps')
const fixture = import.meta.env.DEV && flags.has('jam') ? 'jam' : 'opening'
const optionsKey = 'gridlock.options.1'
let simulation = new Simulation(fixture)
let mode: 'ready' | 'running' | 'paused' | 'lost' = 'ready'
let view: TownView
let queued: Command[] = []
let path: LightId[] = []
let drag: { pointer: number; start: LightId; x: number; y: number; active: boolean; valid: boolean } | undefined
let toastUntil = 0
let attempts = 0
let waveUsed = false
let accumulator = 0
let previous = performance.now()
let dirty = true
let reduced = matchMedia('(prefers-reduced-motion: reduce)').matches

function setText(node: HTMLElement, value: string) {
  if (node.textContent !== value) node.textContent = value
}

function toastFor(text: string, seconds = 2.0) {
  toast.textContent = text
  toast.hidden = false
  toastUntil = performance.now() + seconds * 1000
}

try {
  const settings = JSON.parse(localStorage.getItem(optionsKey) ?? '{}')
  if (typeof settings.sound === 'boolean') audio.enabled = settings.sound
  if (typeof settings.motion === 'boolean') reduced = settings.motion
} catch { /* Preferences are optional. */ }

function storeSettings() {
  try {
    localStorage.setItem(optionsKey, JSON.stringify({ sound: audio.enabled, motion: reduced }))
  } catch { /* The current session keeps its preferences. */ }
}

function renderSound() {
  soundButton.textContent = audio.enabled ? 'Sound on' : 'Sound off'
  soundButton.setAttribute('aria-pressed', String(audio.enabled))
}
renderSound()
soundButton.addEventListener('click', () => {
  audio.enabled = !audio.enabled
  audio.unlock()
  renderSound()
  storeSettings()
})
motion.checked = reduced
motion.addEventListener('change', () => {
  reduced = motion.checked
  if (view) drawLines()
  storeSettings()
  dirty = true
})

function clearGesture() {
  if (drag && map.hasPointerCapture(drag.pointer)) map.releasePointerCapture(drag.pointer)
  drag = undefined
  path = []
  drawLines()
}

function begin(showPrompt: boolean) {
  if (mode !== 'ready') return
  audio.unlock()
  mode = 'running'
  previous = performance.now()
  accumulator = 0
  if (showPrompt && attempts === 0) toastFor('Try the light at Ferry', 3)
  renderHud()
}

function reset() {
  clearGesture()
  simulation = new Simulation(fixture)
  queued = []
  attempts++
  waveUsed = false
  toast.hidden = true
  setMode('ready')
  begin(false)
  buttons.W.focus({ preventScroll: true })
  dirty = true
}

function setMode(next: typeof mode) {
  mode = next
  clearGesture()
  toast.hidden = true
  message.hidden = mode !== 'paused' && mode !== 'lost'
  lightLayer.inert = !message.hidden
  if (mode === 'paused') {
    setText(byId('message-title'), 'Shift paused')
    setText(byId('message-copy'), 'Traffic will wait for you.')
    setText(primary, 'Resume')
    restart.hidden = false
  }
  if (mode === 'lost') {
    const approach = routes[simulation.lost!].name
    setText(byId('message-title'), `${approach} backed up`)
    setText(byId('message-copy'), `The entrance stayed full too long. You delivered ${simulation.deliveries} vehicles for ${simulation.score} points.`)
    setText(primary, 'Retry shift')
    restart.hidden = true
  }
  if (!message.hidden) primary.focus({ preventScroll: true })
  renderHud()
  dirty = true
}

function resume() {
  setMode('running')
  previous = performance.now()
  accumulator = 0
  buttons.W.focus({ preventScroll: true })
}

function submit(command: Command) {
  if (mode === 'ready') begin(false)
  if (mode !== 'running') return
  if (command.kind === 'wave') {
    const plan = simulation.plan(command.path)
    if (typeof plan === 'string') {
      toastFor(plan)
      return
    }
    toastFor('Green Wave scheduled')
    waveUsed = true
  } else {
    const signal = simulation.signals[command.id]
    if (signal.window || signal.pending || signal.next) {
      toastFor(signal.window ? 'Light reserved for the wave' : 'Switch already queued')
      return
    }
    if (attempts === 0 && command.id === 'W' && simulation.tick < 7 * HZ && !waveUsed && !tapsOnly) {
      toastFor('Try dragging Market → Station next', 3)
    }
  }
  queued.push(command)
}

startButton.addEventListener('click', () => {
  if (mode === 'ready') {
    begin(true)
    buttons.W.focus({ preventScroll: true })
  } else if (mode === 'paused') resume()
  else if (mode === 'lost') reset()
  else setMode('paused')
})
pauseButton.addEventListener('click', () => mode === 'paused' ? resume() : setMode('paused'))
primary.addEventListener('click', () => mode === 'lost' ? reset() : resume())
restart.addEventListener('click', reset)
document.addEventListener('visibilitychange', () => {
  if (document.hidden && mode === 'running') setMode('paused')
})

const buttons = Object.fromEntries(lightIds.map(id => {
  const button = document.createElement('button')
  button.type = 'button'
  button.className = 'signal'
  button.dataset.signal = id
  button.title = lights[id].name
  button.innerHTML = '<b aria-hidden="true">›</b>'
  button.addEventListener('click', event => {
    // Pointer activation is handled by the gesture listener. Assistive activation uses click.
    if (event.detail === 0) submit({ kind: 'tap', id })
  })
  lightLayer.append(button)
  return [id, button]
})) as Record<LightId, HTMLButtonElement>

function marker(className: string) {
  const node = document.createElement('span')
  node.className = className
  markers.append(node)
  return node
}
const labels = routes.map(route => {
  const node = marker('map-label')
  node.textContent = route.name
  return node
})
const pressures = routes.map(() => marker('pressure'))
const waveDot = document.createElement('span')
waveDot.className = 'wave-dot'
waveDot.hidden = true
lines.append(waveDot)
const segments = Array.from({ length: 2 }, () => {
  const segment = document.createElement('span')
  segment.className = 'wave-segment'
  segment.hidden = true
  lines.append(segment)
  return segment
})

function place(element: HTMLElement, p: { x: number; y: number }) {
  element.style.left = `${p.x}px`
  element.style.top = `${p.y}px`
}

function drawLines() {
  const committed = lightIds.filter(id => simulation.signals[id].window)
    .sort((a, b) => simulation.signals[a].window!.start - simulation.signals[b].window!.start)
  const display = path.length > 1 ? path : committed
  const from = committed[0]
  const to = committed[1]
  waveDot.hidden = reduced || path.length > 1 || !from || !to
  if (!waveDot.hidden) {
    const a = view.signalPoint(from)
    const b = view.signalPoint(to)
    const start = simulation.signals[from].window!.start
    const end = simulation.signals[to].window!.start
    const progress = Math.min(1, Math.max(0, (simulation.tick - start) / (end - start)))
    place(waveDot, { x: a.x + (b.x - a.x) * progress, y: a.y + (b.y - a.y) * progress })
  }
  segments.forEach((segment, index) => {
    const from = display[index]
    const to = display[index + 1]
    segment.hidden = !from || !to
    if (from && to) {
      const a = view.signalPoint(from)
      const b = view.signalPoint(to)
      place(segment, a)
      segment.style.width = `${Math.hypot(b.x - a.x, b.y - a.y)}px`
      segment.style.transform = `translateY(-50%) rotate(${Math.atan2(b.y - a.y, b.x - a.x)}rad)`
      segment.classList.toggle('preview', path.length > 1)
    }
  })
}

function layout() {
  view.resize()
  lightIds.forEach(id => place(buttons[id], view.signalPoint(id)))
  routes.forEach((route, i) => {
    const label = pointOn(route, 1.6)
    const point: Point = route.axis === 'east' ? [label[0], label[1] - 1.57] : [label[0] + 1.75, label[1]]
    place(labels[i], view.project(point, 0.1))
    place(pressures[i], view.project(pointOn(route, 1.15), 0.5))
  })
  clearGesture()
  dirty = true
}

function pathTo(from: LightId, to: LightId) {
  for (const avenue of Object.values(avenues)) {
    const start = avenue.indexOf(from)
    const end = avenue.indexOf(to)
    if (start >= 0 && end > start) return avenue.slice(start, end + 1)
  }
  return []
}

function hit(x: number, y: number, reach = 26) {
  const rect = map.getBoundingClientRect()
  let best: LightId | undefined
  for (const id of lightIds) {
    const p = view.signalPoint(id)
    const distance = Math.hypot(x - rect.left - p.x, y - rect.top - p.y)
    if (distance <= reach) {
      best = id
      reach = distance
    }
  }
  return best
}

map.addEventListener('pointerdown', event => {
  if (drag || !event.isPrimary || event.button !== 0 || (mode !== 'ready' && mode !== 'running')) return
  const id = hit(event.clientX, event.clientY)
  if (!id) return
  event.preventDefault()
  audio.unlock()
  buttons[id].focus({ preventScroll: true })
  path = []
  drag = { pointer: event.pointerId, start: id, x: event.clientX, y: event.clientY, active: false, valid: true }
  map.setPointerCapture(event.pointerId)
})

function movePointer(event: PointerEvent) {
  if (!drag || event.pointerId !== drag.pointer) return
  if (Math.hypot(event.clientX - drag.x, event.clientY - drag.y) > 9) drag.active = true
  if (!drag.active || tapsOnly) return
  const target = hit(event.clientX, event.clientY, 30)
  drag.valid = target !== undefined
  if (target) path = pathTo(drag.start, target)
  renderSignals()
}

map.addEventListener('pointermove', movePointer)
map.addEventListener('pointerup', event => {
  if (!drag || event.pointerId !== drag.pointer) return
  movePointer(event)
  if (!drag.active && hit(event.clientX, event.clientY) === drag.start) {
    submit({ kind: 'tap', id: drag.start })
  } else if (drag.valid && path.length >= 2 && !tapsOnly) {
    submit({ kind: 'wave', path: [...path] })
  } else if (drag.active && !tapsOnly && hit(event.clientX, event.clientY) !== drag.start) {
    toastFor('Release on the next light along the avenue')
  }
  clearGesture()
  renderSignals()
})
for (const event of ['pointercancel', 'lostpointercapture']) {
  map.addEventListener(event, event => {
    if ((event as PointerEvent).pointerId === drag?.pointer) clearGesture()
  })
}

const keyboardDirections: Record<string, Point> = { ArrowRight: [1, 0], ArrowLeft: [-1, 0], ArrowUp: [0, -1], ArrowDown: [0, 1] }
document.addEventListener('keydown', event => {
  if (event.altKey || event.metaKey || event.ctrlKey) return
  if (event.key === 'Escape') {
    if (drag || path.length) clearGesture()
    else if (mode === 'paused') resume()
    else if (mode === 'running') setMode('paused')
    return
  }
  if (event.key.toLowerCase() === 'r' && mode === 'lost') reset()
  const current = (document.activeElement as HTMLElement | null)?.dataset.signal as LightId | undefined
  if (!current || (mode !== 'ready' && mode !== 'running')) return
  const direction = keyboardDirections[event.key]
  if (direction) {
    event.preventDefault()
    const point = lights[current].point
    const next = lightIds.find(id => {
      const [x, z] = lights[id].point
      return (direction[0] === 0 ? x === point[0] : Math.sign(x - point[0]) === direction[0]) &&
        (direction[1] === 0 ? z === point[1] : Math.sign(z - point[1]) === direction[1]) && id !== current
    })
    // The center is the nearest light when a cardinal ray contains two.
    const target = current !== 'M' && next ? 'M' : next
    if (!target) return
    if (path.length) {
      const candidate = target === path.at(-2) ? path.slice(0, -1) : [...path, target]
      if (candidate.length > 1 && !waveAxis(candidate)) return
      path = candidate
    }
    buttons[target].focus({ preventScroll: true })
    renderSignals()
  } else if (event.code === 'Space' && !tapsOnly) {
    event.preventDefault()
    if (event.repeat) return
    if (!path.length) {
      path = [current]
      toastFor('Follow the avenue with the arrow keys')
    } else if (path.length >= 2) {
      submit({ kind: 'wave', path: [...path] })
      clearGesture()
    } else clearGesture()
    renderSignals()
  }
})

function renderSignals() {
  const preview = path.length > 1 ? simulation.plan(path) : undefined
  for (const id of lightIds) {
    const signal = simulation.signals[id]
    const button = buttons[id]
    const upcoming = Array.isArray(preview) ? preview.find(window => window.id === id) : undefined
    const window = upcoming ?? signal.window
    const queuedSwitch = signal.next || signal.pending || signal.owed
    const direction = signal.next ? '·' : signal.axis === 'east' ? '→' : '↑'
    setText(button.firstElementChild as HTMLElement, simulation.blocked.has(id) ? `${direction}×` : direction)
    button.classList.toggle('pending', Boolean(queuedSwitch))
    button.classList.toggle('reserved', Boolean(window) || path.includes(id))
    button.classList.toggle('blocked', simulation.blocked.has(id))
    button.dataset.step = window && window.start > simulation.tick
      ? `${Math.ceil((window.start - simulation.tick) / HZ)}s` : ''
    const description = signal.next ? 'changing' : `${signal.axis}bound green`
    const state = simulation.blocked.has(id) ? ', exit blocked' : ''
    const label = `${lights[id].name} light, ${description}${state}`
    if (button.getAttribute('aria-label') !== label) button.setAttribute('aria-label', label)
  }
  drawLines()
}

function renderHud() {
  const state = { ready: 'Ready to play', running: 'Shift in progress', paused: 'Shift paused', lost: 'Shift ended' }
  setText(byId('board-state'), state[mode])
  setText(byId('score'), String(simulation.score).padStart(3, '0'))
  setText(byId('delivered'), String(simulation.deliveries))
  setText(byId('links'), String(simulation.links))
  const seconds = Math.floor(simulation.tick / HZ)
  setText(byId('clock'), `${String(Math.floor(seconds / 60)).padStart(2, '0')}:${String(seconds % 60).padStart(2, '0')}`)
  pauseButton.disabled = mode === 'ready' || mode === 'lost'
  startButton.hidden = mode !== 'ready'
  const highest = Math.max(...simulation.danger)
  const forecast = simulation.forecast()
  const title = highest > 0 ? `${routes[simulation.danger.indexOf(highest)].name} is filling up`
    : forecast ? `${forecast.name} arrivals` : 'Traffic report'
  const copy = highest > 0 ? 'Clear the next block to make room. The warning drains when the queue drops.'
    : forecast ? `Another pack arrives in ${forecast.seconds}s.` : 'Watch the road beyond the green. A full block can stop the whole avenue.'
  setText(byId('traffic-title'), title)
  setText(byId('traffic-copy'), copy)
  byId('traffic-note').classList.toggle('urgent', highest > 0)
}

function drawPressure() {
  pressures.forEach((node, i) => {
    const count = simulation.count(i)
    const danger = simulation.danger[i]
    node.hidden = count < 6 && danger === 0
    if (node.hidden) return
    const critical = danger > 0
    node.classList.toggle('critical', critical)
    node.style.setProperty('--danger', `${100 * danger / WARNING}%`)
    setText(node, danger >= 10 * HZ ? `${Math.ceil((WARNING - danger) / HZ)}s` : count > 8 ? `+${count - 8}` : `${count}`)
    node.title = `${routes[i].name}: ${count} approaching, ${simulation.waiting[i]} waiting outside the board`
  })
}

function frame(now: number) {
  if (now > toastUntil) toast.hidden = true
  const elapsed = now - previous
  previous = now
  if (mode === 'running' && elapsed > 600) setMode('paused')
  if (mode === 'running') {
    const ms = 1000 / HZ
    accumulator = Math.min(accumulator + elapsed, ms * 5)
    while (accumulator >= ms) {
      simulation.step(queued)
      queued = []
      audio.play(simulation.cues)
      if (simulation.cues.includes('chain')) toastFor('Clean chain · three greens', 1.25)
      accumulator -= ms
      if (simulation.lost !== undefined) {
        setMode('lost')
        break
      }
    }
    renderSignals()
    drawPressure()
    renderHud()
  }
  if (mode === 'running' || dirty) {
    view.draw(simulation, mode === 'running' ? accumulator * HZ / 1000 : 1, reduced)
    dirty = false
  }
  requestAnimationFrame(frame)
}

if (tapsOnly) {
  byId('wave-instruction').hidden = true
  document.querySelector('details p')!.textContent = 'Arrow keys select lights. Enter switches a light.'
}
try {
  view = new TownView(map)
  const resize = new ResizeObserver(layout)
  resize.observe(map)
  layout()
  renderHud()
  renderSignals()
  drawPressure()
  requestAnimationFrame(frame)
} catch {
  startButton.disabled = true
  lightLayer.inert = true
  message.hidden = false
  setText(byId('message-title'), 'WebGL 2 is unavailable')
  setText(byId('message-copy'), 'Enable hardware acceleration or open Gridlock in a browser with WebGL 2.')
  primary.hidden = true
  restart.hidden = true
}
