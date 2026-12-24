class_name ArrivalDirector
extends RefCounted
## Reproducible independent streams, with more demanding later boards.

static var BASE_INTERVALS := WorldTour.append_field([3.5, 3.4, 3.8, 3.4, 3.5, 3.7, 3.4, 3.4, 3.6, 3.5, 3.7, 4.4, 4.2, 4.0, 4.2, 4.2, 4.1, 4.5, 4.8, 5.8, 7.6], "rate")
enum Difficulty { NORMAL, BUSY, RUSH_HOUR }
const DIFFICULTY_NAMES := ["Normal", "Busy", "Rush Hour"]
const TRAFFIC_RATES := [1.0, 1.5, 2.0]
const SURGE_START := 12.0
const SURGE_DURATION := 9.0
const PATTERNS := [[0.78, 1.16, 1.06], [0.58, 0.84, 1.58], [0.72, 0.76, 1.52]]
var randomizers: Array[RandomNumberGenerator] = []
var patterns: Array[int] = []
var positions: Array[int] = []
var level: int
var difficulty: int

func _init(run_seed: int, count: int = 4, board: int = 0, traffic_difficulty: int = Difficulty.NORMAL) -> void:
	level = board
	difficulty = clampi(traffic_difficulty, Difficulty.NORMAL, Difficulty.RUSH_HOUR)
	for lane in range(count):
		var generator := RandomNumberGenerator.new()
		generator.seed = run_seed * 104729 + lane * 7919 + 31
		randomizers.append(generator)
		patterns.append(0)
		positions.append(0)

func next(lane: int, tick: int) -> Vector2i:
	var elapsed := tick / 60.0
	var interval := maxf(1.25, BASE_INTERVALS[level] - maxf(0.0, elapsed - 12.0) * 0.030)
	if level == Traffic.EXPRESS and lane == 0:
		interval = maxf(5.0, 6.8 - elapsed * 0.015)
	if level == Traffic.HIGHWAY and lane in [0, 1]:
		# Two feeders share one automatic merge. Keep their combined
		# long-run demand below its measured service rate.
		interval = maxf(8.5, 10.5 - elapsed * 0.012)
	if level == Traffic.STATION and lane < 2:
		interval *= 2.0
	if WorldTour.contains(level):
		interval = maxf(interval, BASE_INTERVALS[level] * 0.85)
		# Keep opening gaps predictable. Busy and Rush build denser
		# platoons after the first six seconds, before the rotating waves.
		if elapsed >= 6.0:
			interval *= [1.0, 0.92, 0.86][difficulty]
		var spec: Array = WorldTour.data(level).roads[lane]
		if spec[0] == "H":
			interval *= 2.45
		elif spec[0] == "T":
			interval *= 1.75 if level == 22 else 1.55
		# A second merge on the same carriageway needs space for vans
		# to clear the short block before the next feeder group arrives.
		if level in Traffic.SHARED_MERGES:
			interval *= 1.32 if difficulty == Difficulty.NORMAL else 1.52
		# Give the receiving block time to empty before the next turn.
		if difficulty == Difficulty.RUSH_HOUR and spec[0] == "T":
			interval *= 1.10 if level == 53 else 1.20
		# Allow the crossing to drain before sending a new surge to the
		# middle of a gated corridor or the outside of the hairpin.
		if level in [23, 25, 32, 44, 45, 48, 50, 60, 64, 68]:
			interval *= 1.14 if difficulty == Difficulty.NORMAL else 1.30
		if level in [23, 31, 34, 50, 53] and difficulty == Difficulty.RUSH_HOUR:
			interval *= 1.14
		if level in [53, 58] and difficulty == Difficulty.RUSH_HOUR:
			interval *= 1.09
		# A staged turn, short receiving block or shared bottleneck needs
		# space to recover between bursts when the signals change slowly.
		if difficulty == Difficulty.RUSH_HOUR:
			if level in [34, 68]:
				interval *= 1.12
			elif level in [26, 48, 55, 56, 66]:
				interval *= 1.24
		if level in [55, 66]:
			interval *= 1.40
	var generator := randomizers[lane]
	var pattern: Array = PATTERNS[patterns[lane]]
	var factor: float = pattern[positions[lane]]
	positions[lane] += 1
	if positions[lane] == pattern.size():
		positions[lane] = 0
		patterns[lane] = (patterns[lane] + generator.randi_range(1, 2)) % PATTERNS.size()
	# Later levels alternate short bursts among roads. The phase is seeded
	# only by simulation time, so the same commands replay identically.
	if level >= 2 and elapsed > SURGE_START:
		var active := int((elapsed - SURGE_START) / SURGE_DURATION) % randomizers.size()
		if level >= Traffic.CLASSIC_LEVEL_COUNT and level < WorldTour.FIRST and difficulty == Difficulty.RUSH_HOUR and level not in [Traffic.HIGHWAY, Traffic.EXPRESS, Traffic.MAPLE, Traffic.STATION]:
			interval *= 0.57 if lane == active else 1.14
		else:
			interval *= 0.76 if lane == active else 1.07
	var delay := maxi(1, roundi(interval * factor * generator.randf_range(0.90, 1.10) * 60 / TRAFFIC_RATES[difficulty]))
	var units := 2 if (level >= 2 or elapsed >= 35.0) and generator.randf() < 0.20 else 1
	return Vector2i(delay, units)
