class_name CanalShift
extends SpecialShift
## A three-space lock, with physical entry/exit and an empty repositioning cycle.
const CAPACITY := 3
const EMPTY := 120
const LOADED := 240
var high := false
var batch: Array[Unit] = []
var batch_direction := Traffic.NORTH
var load_start := 0
var boarding_start := 0
var load_finish := 0
var empty_ticks := 0
var full_loads := 0

func _init(run_seed: int, mode: int) -> void:
	super(run_seed, mode)
	key = "canal"
	deadline = [42, 39, 36][difficulty] * 60
	# Each group fits the chamber. The alternating manifest gives the player
	# a reason to wait for partners and to avoid empty repositioning.
	var offset := random.randi_range(0, 2) * 15
	for i in range(5):
		var direction := Traffic.NORTH if i % 2 == 0 else Traffic.SOUTH
		var due: int = [0, 0, 540, 960, 1440][i]
		if i > 1:
			due += offset
		add_unit("barge" if i in [0, 2, 3] else "launch", direction, 2 if i in [0, 2, 3] else 1, due)
		var gap := (240 if i == 1 else 60) + difficulty * 15 + (0 if i == 0 else random.randi_range(0, 2) * 15)
		add_unit("launch", direction, 1, due + gap)
	admit()

func preview(direction: int) -> Dictionary:
	if direction not in [Traffic.NORTH, Traffic.SOUTH]:
		return denied("Swipe up or down along the canal")
	if not batch.is_empty():
		return denied("Lock cycling · %ds" % ceili((load_finish - tick) / 60.0))
	var group: Array[Unit] = []
	var used := 0
	for unit in waiting(direction):
		if used + unit.length > CAPACITY:
			break
		used += unit.length
		group.append(unit)
	if group.is_empty():
		return denied("No boat ready on that side")
	var empty := high == (direction == Traffic.NORTH)
	return allowed("%d / 3 spaces%s" % [used, " · empty return first" if empty else ""], group)

func _commit(direction: int, next: Dictionary) -> void:
	batch_direction = direction
	load_start = tick
	var reposition := high == (direction == Traffic.NORTH)
	boarding_start = tick + (EMPTY if reposition else 0)
	load_finish = boarding_start + LOADED
	empty_ticks += EMPTY if reposition else 0
	var used := 0
	for id in next.ids:
		var unit := units[id]
		batch.append(unit)
		used += unit.length
		unit.slot = used - unit.length
		unit.state = "loading"
		unit.delay = boarding_start - unit.due
		unit.start = boarding_start
		unit.finish = load_finish
	full_loads += int(used == CAPACITY)
	for unit in batch:
		unit.bonus = used == CAPACITY
		unit.approach = roundi((6.5 + (used - unit.slot - unit.length * 0.5) * 1.6) * 100)

func advance_actions() -> void:
	if not batch.is_empty() and tick >= boarding_start:
		high = batch_direction == Traffic.SOUTH
	if not batch.is_empty() and tick >= load_finish:
		high = batch_direction == Traffic.NORTH
		for unit in batch:
			bank(unit)
		batch.clear()

func water_height(at: float) -> float:
	if batch.is_empty():
		return 1.3 if high else 0.0
	var entry := 0.0 if batch_direction == Traffic.NORTH else 1.3
	var exit := 1.3 - entry
	if at < boarding_start:
		return lerpf(exit, entry, fraction(at, load_start, boarding_start))
	return lerpf(entry, exit, fraction(at, boarding_start + 60, boarding_start + 180))

func gate_open(side_high: bool, at: float) -> float:
	if batch.is_empty():
		return 1.0 if side_high == high else 0.0
	var entry_high := batch_direction == Traffic.SOUTH
	if at < boarding_start:
		return 0.0
	var elapsed := at - boarding_start
	if side_high == entry_high:
		return 1.0 - fraction(elapsed, 42, 60)
	return fraction(elapsed, 162, 180)

func status() -> String:
	if not batch.is_empty():
		if tick < boarding_start:
			return "Empty return · %ds" % ceili((boarding_start - tick) / 60.0)
		return "Lock %s · %ds" % ["rising" if batch_direction == Traffic.NORTH else "lowering", ceili((load_finish - tick) / 60.0)]
	return "Lock %s · ↑ %d ready · ↓ %d ready" % ["high" if high else "low", waiting(Traffic.NORTH).size(), waiting(Traffic.SOUTH).size()]

func hint() -> String:
	if not batch.is_empty():
		return "Watch the water level and the next boats"
	var nearest := 99999
	var incoming_direction := -1
	for unit in units:
		if unit.state == "incoming" and unit.due < nearest:
			nearest = unit.due
			incoming_direction = unit.direction
	if nearest - tick <= 180:
		return "%s boat in %.1fs · fill spare space" % ["Upstream" if incoming_direction == Traffic.NORTH else "Downstream", maxf(0, (nearest - tick) / 60.0)]
	return "Swipe ↑ uphill or ↓ downhill · share the lock"

func efficient() -> bool:
	return completed and commands.size() + empty_ticks / EMPTY <= 5

func summary() -> String:
	return "%d full loads · %.0fs empty returns" % [full_loads, empty_ticks / 60.0]

func pose(unit: Unit, at: float) -> Dictionary:
	var sign_z := 1.0 if unit.direction == Traffic.NORTH else -1.0
	var heading := 0.0 if sign_z > 0 else PI
	var entry_height := 0.0 if sign_z > 0 else 1.3
	var exit_height := 1.3 - entry_height
	if unit.state == "cleared":
		var since := at - unit.finish
		if since < 60:
			return view(Vector3(-1.45 * sign_z, exit_height + 0.06, -sign_z * (unit.approach / 100.0 + since * 0.08)), heading)
		return view(Vector3.ZERO, heading, false)
	if unit.state == "incoming" and unit.due - at > 180:
		return view(Vector3.ZERO, heading, false)
	if unit.state == "loading":
		var index := batch.find(unit)
		var slot_center := 0.0
		for i in range(index):
			slot_center += batch[i].length
		var z := (-2.4 + (slot_center + unit.length * 0.5) * 1.6) * sign_z
		var entry := Vector3(-1.45 * sign_z, entry_height + 0.06, sign_z * (4.4 + slot_center * 1.45 + index * 0.2))
		var target := Vector3(0, water_height(at) + 0.06, z)
		if at < boarding_start + 60:
			target = entry.lerp(target, fraction(at, boarding_start, boarding_start + 60))
		elif at >= boarding_start + 180:
			target = target.lerp(Vector3(-1.45 * sign_z, exit_height + 0.06, -sign_z * unit.approach / 100.0), fraction(at, boarding_start + 180, load_finish))
		return view(target, heading)
	var queue := waiting(unit.direction)
	var index := queue.find(unit)
	var distance := 4.4
	if index >= 0:
		for i in range(index):
			distance += queue[i].length * 1.45 + 0.2
	else:
		for other in queue:
			distance += other.length * 1.45 + 0.2
		distance += 3 * (1.0 - fraction(at, unit.due - 180, unit.due))
	if not batch.is_empty() and batch_direction == unit.direction and at < boarding_start + 90:
		for boarded in batch:
			distance += (boarded.length * 1.45 + 0.2) * (1.0 - fraction(at, boarding_start + 60, boarding_start + 90))
	if distance > 10.0:
		return view(Vector3.ZERO, heading, false)
	return view(Vector3(-1.45 * sign_z, entry_height + 0.06, sign_z * distance), heading)
