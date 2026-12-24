extends RefCounted
## Committed light, one replaceable input, and a usable green after amber.
## Time comes exclusively from the simulation clock. A pause freezes all three.
const AMBER := [0, 15, 33]
const MIN_GREEN := [0, 12, 18]
var target := -1
var pending := -1
var green_at := 0
var hold_until := 0
var switches := 0
var buffered := 0
var requested_at := 0
var pending_at := 0

func select(direction: int, tick: int, mode: int) -> bool:
	if Traffic.same_phase(direction, target):
		pending = -1
		return false
	if tick < hold_until:
		if pending < 0:
			pending = direction
			pending_at = tick
			buffered += 1
		return false
	_commit(direction, tick, mode, tick)
	return true

func _commit(direction: int, tick: int, mode: int, requested: int) -> void:
	requested_at = requested
	if target >= 0:
		switches += 1
		green_at = tick + AMBER[mode]
		hold_until = green_at + MIN_GREEN[mode]
	target = direction
	pending = -1

func advance(tick: int, mode: int) -> void:
	if pending >= 0 and tick >= hold_until:
		_commit(pending, tick, mode, pending_at)

func current(tick: int) -> int:
	return target if tick >= green_at else -1
