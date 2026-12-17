import * as THREE from 'three'
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js'
import { lights, pointOn, routes } from './board'
import type { LightId, Point } from './board'
import type { Simulation } from './simulation'

const cube = new THREE.BoxGeometry(1, 1, 1)
const sphere = new THREE.IcosahedronGeometry(1, 1)
const disk = new THREE.CylinderGeometry(1, 1, 1, 16)
const materials = new Map<number, THREE.MeshLambertMaterial>()
function material(color: number) {
  let entry = materials.get(color)
  if (!entry) {
    entry = new THREE.MeshLambertMaterial({ color, flatShading: true })
    materials.set(color, entry)
  }
  return entry
}

function shape(parent: THREE.Object3D, geometry: THREE.BufferGeometry, color: number,
  x: number, y: number, z: number, w: number, h: number, d: number) {
  const mesh = new THREE.Mesh(geometry, material(color))
  mesh.position.set(x, y, z)
  mesh.scale.set(w, h, d)
  parent.add(mesh)
  return mesh
}

function box(parent: THREE.Object3D, color: number, x: number, y: number, z: number,
  w: number, h: number, d: number) {
  return shape(parent, cube, color, x, y, z, w, h, d)
}

const slate = 0x465654
const paint = 0xeeeac9
const cream = 0xf7e7c6
const glass = 0x486a6c
const greens = [0x6a9975, 0x91ad69, 0x457d6d]

function house(scene: THREE.Group, x: number, z: number, width: number, depth: number,
  height: number, wall: number, roof: number, awning = false) {
  const g = new THREE.Group()
  g.position.set(x, 0, z)
  scene.add(g)
  box(g, 0xb2af89, 0.32, 0.03, 0.28, width + 0.7, 0.025, depth + 0.6)
  box(g, wall, 0, height / 2, 0, width, height, depth)
  box(g, roof, 0, height + 0.13, 0, width + 0.24, 0.27, depth + 0.34)
  box(g, cream, 0, height - 0.11, 0, width + 0.08, 0.08, depth + 0.1)
  box(g, roof, width * 0.22, height + 0.4, -depth * 0.18, 0.28, 0.36, 0.27)
  for (const offset of [-0.29, 0.29]) {
    box(g, cream, width * offset, height * 0.63, depth / 2 + 0.02, 0.49, 0.47, 0.07)
    box(g, glass, width * offset, height * 0.63, depth / 2 + 0.065, 0.35, 0.33, 0.04)
  }
  box(g, glass, 0, 0.38, depth / 2 + 0.04, 0.38, 0.73, 0.08)
  box(g, cream, 0, 0.08, depth / 2 + 0.25, 0.65, 0.14, 0.47)
  if (awning) {
    for (let stripe = 0; stripe < 8; stripe++) {
      box(g, stripe % 2 ? cream : roof, (stripe - 3.5) * width / 8,
        height * 0.77, depth / 2 + 0.33, width / 8 + 0.012, 0.11, 0.66).rotation.x = 0.22
    }
  }
}

function tree(scene: THREE.Group, x: number, z: number, size: number, tint: number) {
  shape(scene, disk, 0xb8b38a, x + 0.19, 0.045, z + 0.13, size * 0.56, 0.03, size * 0.47)
  box(scene, 0x846b50, x, size * 0.37, z, 0.14, size * 0.74, 0.14)
  shape(scene, sphere, tint, x, size * 0.82, z, size * 0.53, size * 0.67, size * 0.52)
}

function bakeTown(group: THREE.Group) {
  group.updateMatrixWorld(true)
  const batches = new Map<THREE.Material, THREE.BufferGeometry[]>()
  group.traverse(object => {
    if (!(object instanceof THREE.Mesh) || Array.isArray(object.material)) return
    const geometry = object.geometry.index ? object.geometry.toNonIndexed() : object.geometry.clone()
    geometry.applyMatrix4(object.matrixWorld)
    const batch = batches.get(object.material) ?? []
    batch.push(geometry)
    batches.set(object.material, batch)
  })
  const result = new THREE.Group()
  for (const [mat, geometries] of batches) {
    const merged = mergeGeometries(geometries)
    if (merged) result.add(new THREE.Mesh(merged, mat))
    geometries.forEach(geometry => geometry.dispose())
  }
  return result
}

function town(scene: THREE.Group) {
  box(scene, 0x58a6a1, -2, -1.13, -1, 200, 0.14, 200)
  box(scene, 0xc1b48a, 0, -0.64, 0, 40.6, 1.18, 41)
  box(scene, 0xd7c69e, 0, -0.11, 0, 40.55, 0.22, 40.9)
  box(scene, 0xbbae85, -20.5, -0.18, 0, 0.7, 0.35, 41.4)
  for (let i = 0; i < 33; i++) {
    const x = -33 + ((i * 733) % 105) / 10
    const z = -25 + ((i * 37) % 490) / 10
    box(scene, i % 2 ? 0x80c3b7 : 0x77b8b1, x, -1.046, z, 0.6 + i % 4 * 0.33, 0.009, 0.07)
  }
  for (const route of routes) {
    const [x, z] = pointOn(route, route.length / 2)
    const east = route.axis === 'east'
    box(scene, cream, x, 0.077, z, east ? route.length : 2.18, 0.11, east ? 2.18 : route.length)
    box(scene, slate, x, 0.14, z, east ? route.length : 1.89, 0.023, east ? 1.89 : route.length)
    for (let distance = 2; distance < route.length - 1; distance += 2.65) {
      if (route.stops.some(stop => Math.abs(stop.at + 1 - distance) < 1.6)) continue
      const [px, pz] = pointOn(route, distance)
      const arrow = new THREE.Group()
      arrow.position.set(px, 0.159, pz)
      arrow.rotation.y = east ? 0 : Math.PI / 2
      for (const side of [-1, 1]) {
        box(arrow, 0xa2aaa0, 0, 0, side * 0.105, 0.31, 0.012, 0.046).rotation.y = side * 0.62
      }
      scene.add(arrow)
    }
    for (const stop of route.stops) {
      const [px, pz] = pointOn(route, stop.at - 0.06)
      box(scene, paint, px, 0.161, pz, east ? 0.078 : 1.68, 0.014, east ? 1.68 : 0.078)
    }
    const [px, pz] = pointOn(route, 0.4)
    for (let stripe = -2; stripe <= 2; stripe++) {
      const offset = stripe * 0.36
      box(scene, 0xf4ad74, px + (east ? 0 : offset), 0.165, pz + (east ? offset : 0),
        east ? 0.34 : 0.11, 0.019, east ? 0.11 : 0.34)
    }
  }
  for (const { point: [x, z] } of Object.values(lights)) {
    box(scene, slate, x, 0.156, z, 1.91, 0.018, 1.91)
    for (const side of [-1, 1]) {
      for (const offset of [-0.78, 0.78]) {
        box(scene, 0xb4b7a2, x + side * 0.76, 0.169, z + offset, 0.17, 0.012, 0.075)
      }
    }
  }
  const rooftops = [0xbd674e, 0x488985, 0xbfa154, 0x496d72, 0xe19e79]
  const walls = [0xf3c990, 0xe9b19a, 0xd5dee0, 0xe6d5a5, 0xf6e3bc]
  const buildings = [
    [-16, -13.6, 3.2, 2.6, 2.2], [-13, -16, 2.1, 2.4, 1.4],
    [-6.0, -15.4, 3.3, 2.9, 1.8], [5.2, -15.5, 3.4, 3.1, 2.1],
    [13.7, -13.6, 3.1, 3.4, 2.6], [17.6, -13.0, 2.5, 2.4, 1.6],
    [-16, -4.5, 3.7, 2.7, 1.4], [-5.8, -5.1, 4.6, 3.1, 1.65],
    [5.4, -4.4, 3.8, 3.0, 1.85], [15.6, -5.2, 4.0, 3.0, 1.8],
    [-16, 4.2, 3.4, 2.4, 1.4], [-5.9, 4.4, 3.9, 2.6, 1.2],
    [5.1, 5.9, 3.4, 2.3, 1.75], [15.8, 4.8, 4.4, 2.0, 1.1],
    [-12.5, 14.8, 3.8, 2.5, 1.7], [-5.7, 15.3, 3.0, 2.45, 1.25],
    [5.6, 15.2, 3.0, 2.7, 1.6], [14.0, 14.7, 3.65, 2.8, 1.45],
  ]
  buildings.forEach(([x, z, w, d, h], i) =>
    house(scene, x, z, w, d, h, walls[i % walls.length], rooftops[i % rooftops.length], i % 3 === 1))
  for (const [idx, [x, z]] of [
    [-18, -17], [-15.5, -18.2], [-10.6, -17.8], [-3.3, -17.5], [2.2, -18.1],
    [8.5, -16.8], [16.2, -17.6], [18.1, -9], [13.1, -8.8], [8, -7.3],
    [3.2, -7.9], [-2.9, -7.9], [-8.8, -7.0], [-13.6, -7.2], [-17.6, -8.3],
    [-18.4, 7.3], [-15, 7.5], [-13, 10], [-17, 13], [-16, 17],
    [-11, 18], [-8.7, 18.4], [-3.6, 17.5], [3.4, 18.3], [8.4, 16.9],
    [11, 18.3], [17.4, 16.4], [17.7, 11], [18.5, 7.9], [13.7, 8.2],
    [7.8, 7.6], [-3.2, 7.7], [-8.7, 7.0],
  ].entries()) tree(scene, x, z, 0.85 + (idx % 4) * 0.22, greens[idx % 3])
  box(scene, 0xa47e5d, -22.0, -0.3, 0, 3.2, 0.24, 3.1)
  for (let plank = 0; plank < 7; plank++) box(scene, 0xc6a57d, -22, -0.166, -1.32 + plank * 0.43, 3.2, 0.05, 0.38)
  const ferry = new THREE.Group()
  ferry.position.set(-25.4, -0.59, 0)
  shape(ferry, sphere, 0x39595b, 0, 0, 0, 2.6, 0.65, 1.27)
  box(ferry, 0xe49b72, -0.07, 0.22, 0, 3.93, 0.28, 1.73)
  box(ferry, cream, -0.55, 0.58, 0, 2.34, 0.65, 1.47)
  box(ferry, 0xb95e47, -0.55, 0.94, 0, 2.65, 0.18, 1.6)
  for (let window = 0; window < 4; window++) box(ferry, glass, -1.37 + window * 0.47, 0.63, 0.746, 0.26, 0.22, 0.05)
  box(ferry, 0x405958, -0.89, 1.26, 0, 0.35, 0.56, 0.35)
  scene.add(ferry)
  return ferry
}

const carColors = [0xf3c568, 0xdf765d, 0x90c9b4, 0xf8e5b6, 0x86aecf, 0xcaaa99]
function carMesh(id: number) {
  const car = new THREE.Group()
  shape(car, disk, 0x334541, 0, 0.022, 0, 0.43, 0.02, 0.4)
  box(car, carColors[id % carColors.length], 0, 0.25, 0, 0.77, 0.27, 0.6)
  box(car, glass, -0.08, 0.45, 0, 0.4, 0.18, 0.51)
  box(car, cream, -0.10, 0.55, 0, 0.35, 0.085, 0.46)
  for (const z of [-0.22, 0.22]) box(car, cream, 0.396, 0.25, z, 0.045, 0.09, 0.12)
  const brake = new THREE.Group()
  for (const z of [-0.22, 0.22]) box(brake, 0xff5b38, -0.41, 0.25, z, 0.075, 0.115, 0.15)
  car.add(brake)
  return { car, brake }
}

export class TownView {
  private scene = new THREE.Scene()
  private camera = new THREE.OrthographicCamera(-26, 26, 23, -23, 0.1, 170)
  private renderer: THREE.WebGLRenderer
  private cars = new Map<number, ReturnType<typeof carMesh>>()
  private ferry: THREE.Group
  private width = 1
  private height = 1

  constructor(private host: HTMLElement) {
    this.renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true })
    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio, 1.6))
    this.renderer.setClearColor(0x6fb4aa, 1)
    this.renderer.domElement.setAttribute('aria-hidden', 'true')
    host.prepend(this.renderer.domElement)
    this.camera.position.set(9, 52, 29)
    this.camera.lookAt(-2.2, 0, 0)
    this.scene.add(new THREE.HemisphereLight(0xfff3dc, 0x91a8a7, 2.1))
    const sun = new THREE.DirectionalLight(0xfff0d4, 2.0)
    sun.position.set(-22, 32, 15)
    this.scene.add(sun)
    const staticTown = new THREE.Group()
    this.ferry = town(staticTown)
    this.ferry.removeFromParent()
    this.scene.add(bakeTown(staticTown), this.ferry)
    this.resize()
  }

  resize() {
    this.width = this.host.clientWidth
    this.height = this.host.clientHeight
    const ratio = this.width / Math.max(1, this.height)
    const halfHeight = Math.max(24.8, 30.1 / ratio)
    this.camera.top = halfHeight
    this.camera.bottom = -halfHeight
    this.camera.left = -halfHeight * ratio
    this.camera.right = halfHeight * ratio
    this.camera.updateProjectionMatrix()
    this.renderer.setSize(this.width, this.height)
  }

  project([x, z]: Point, y = 0) {
    const p = new THREE.Vector3(x, y, z).project(this.camera)
    return { x: (p.x + 1) * this.width / 2, y: (1 - p.y) * this.height / 2 }
  }

  signalPoint(id: LightId) {
    return this.project(lights[id].point, 0.25)
  }

  draw(simulation: Simulation, fraction: number, reduced: boolean) {
    const visible = new Set<number>()
    simulation.cars.forEach((lane, index) => {
      const route = routes[index]
      for (const vehicle of lane) {
        visible.add(vehicle.id)
        let model = this.cars.get(vehicle.id)
        if (!model) {
          model = carMesh(vehicle.id)
          this.cars.set(vehicle.id, model)
          this.scene.add(model.car)
        }
        const position = vehicle.previous + (vehicle.position - vehicle.previous) * fraction
        const [x, z] = pointOn(route, position / 1000 - 0.34)
        model.car.position.set(x, 0.153, z)
        model.car.rotation.y = route.axis === 'east' ? 0 : Math.PI / 2
        model.brake.visible = vehicle.speed < 30
      }
    })
    for (const [id, model] of this.cars) if (!visible.has(id)) {
      model.car.removeFromParent()
      this.cars.delete(id)
    }
    this.ferry.position.y = -0.59 + (reduced ? 0 : Math.sin(simulation.tick / 24) * 0.065)
    this.renderer.render(this.scene, this.camera)
  }
}
