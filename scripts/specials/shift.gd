class_name SpecialShift
extends RefCounted
## Deterministic finite manifest. Presentation samples positions from the same clock.
const RULES_VERSION := 1
const KEYS := ["canal", "pine_pass", "beacon"]
const TITLES := ["Canal Steps", "Pine Pass", "Beacon Field"]
const LESSONS := ["Fill the lock. Alternate directions.", "Park a local. Let freight pass.", "Fit departures between landings."]
const NO := -1

class Unit:
	var id := 0
	var kind := ""
	var direction := 0
	var length := 1
	var due := 0
	var state := "incoming"
	var start := 0
	var finish := 0
	var delay := 0
	var bonus := false
	var slot := 0
	var laps := 0
	var reserved := false
	var approach := 0
	var track := ""
	var brake_at := 0
	var origin := 0.0
	var braked := false

var key := ""
var seed_value: int
var difficulty: int
var units: Array[Unit] = []
var tick := 0
var countdown := 180
var started := false
var deadline := 0
var cleared := 0
var score := 0
var wait_points := 0
var skill_points := 0
var delay_ticks := 0
var completed := false
var failed := false
var events: Array[Dictionary] = []
var commands: Array[Vector2i] = []
var random := RandomNumberGenerator.new()

func _init(run_seed: int, mode: int) -> void:
	seed_value = run_seed
	difficulty = clampi(mode, 0, 2)
	random.seed = run_seed

func add_unit(kind: String, direction: int, length: int, due: int) -> Unit:
	var unit := Unit.new()
	unit.id = units.size()
	unit.kind = kind
	unit.direction = direction
	unit.length = length
	unit.due = due
	units.append(unit)
	return unit

const CHALLENGES := ["5 lock cycles", "2 rolling passes", "No go-arounds"]

func efficient() -> bool:
	return false

func terminal() -> bool:
	return completed or failed

func waiting(direction: int) -> Array[Unit]:
	var result: Array[Unit] = []
	for unit in units:
		if unit.state == "waiting" and unit.direction == direction:
			result.append(unit)
	# Stable FIFO even if the manifest was authored in groups.
	result.sort_custom(func(a: Unit, b: Unit) -> bool: return a.due < b.due or (a.due == b.due and a.id < b.id))
	return result

func admit() -> void:
	for unit in units:
		if unit.state == "incoming" and unit.due <= tick:
			unit.state = "waiting"

func preview(_direction: int) -> Dictionary:
	return {"ok": false, "text": "Choose a marked direction", "ids": []}

func dispatch(direction: int) -> bool:
	if terminal():
		return false
	var next := preview(direction)
	events.append({"kind": "command", "tick": tick, "direction": direction, "accepted": next.ok, "text": next.text})
	if not next.ok:
		return false
	started = true
	countdown = 0
	commands.append(Vector2i(tick, direction))
	_commit(direction, next)
	return true

func _commit(_direction: int, _next: Dictionary) -> void:
	pass

func step() -> void:
	if terminal():
		return
	if not started:
		countdown -= 1
		if countdown > 0:
			return
		started = true
		return
	tick += 1
	advance_actions()
	admit()
	if cleared == units.size():
		completed = true
		events.append({"kind": "complete", "tick": tick})
	elif tick >= deadline:
		failed = true
		events.append({"kind": "loss", "tick": tick})

func advance_actions() -> void:
	pass

func bank(unit: Unit) -> void:
	if unit.state == "cleared":
		return
	unit.state = "cleared"
	cleared += 1
	var wait_bonus := maxi(0, 10 - floori(unit.delay / 60.0))
	var skill_bonus := 5 if unit.bonus else 0
	wait_points += wait_bonus
	skill_points += skill_bonus
	delay_ticks += unit.delay
	var value := 10 + wait_bonus + skill_bonus
	score += value
	events.append({"kind": "score", "tick": tick, "id": unit.id, "value": value, "delay": unit.delay, "skill": skill_bonus})

func take_events() -> Array[Dictionary]:
	var result := events
	events = []
	return result

func status() -> String:
	return ""

func hint() -> String:
	return LESSONS[KEYS.find(key)]

func summary() -> String:
	return ""

func noun() -> String:
	return ["boats", "trains", "planes"][KEYS.find(key)]

func pose(_unit: Unit, _at: float) -> Dictionary:
	return {"position": Vector3.ZERO, "heading": 0.0, "visible": false}

func fraction(at: float, start: int, finish: int) -> float:
	return clampf((at - start) / maxf(1, finish - start), 0, 1)

func view(position: Vector3, heading: float, visible: bool = true) -> Dictionary:
	return {"position": position, "heading": heading, "visible": visible}

func allowed(text: String, group: Array) -> Dictionary:
	return {"ok": true, "text": text, "ids": group.map(func(unit: Unit) -> int: return unit.id)}

func denied(text: String) -> Dictionary:
	return {"ok": false, "text": text, "ids": []}
