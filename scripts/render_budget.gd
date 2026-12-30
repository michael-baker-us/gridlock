extends RefCounted
## Keep canvas input and UI stable. Only the 3D render target changes.
## Measure wall time since Godot can smooth the delta passed to _process.
const PIXELS := [1440000, 1100000, 810000]
const SAMPLE_US := 1500000
const LATE_US := 25000
var size := Vector2i.ZERO
var tier := 0
var last_us := 0
var sample_us := 0
var late := 0
var stable := 0

func scale_for(pixels: Vector2i) -> float:
	var area := pixels.x * pixels.y
	if area <= 0: return 1.0
	return clampf(sqrt(float(PIXELS[tier]) / area), 0.25, 1.0)

func resize(viewport: Window) -> void:
	if size == viewport.size: return
	size = viewport.size
	viewport.scaling_3d_scale = scale_for(size)
	reset_sample()

func reset_sample() -> void:
	last_us = 0
	sample_us = 0
	late = 0
	stable = 0

func sample(now_us: int) -> bool:
	var elapsed := now_us - last_us
	last_us = now_us
	# Ignore startup, background tabs and individual long transitions.
	if elapsed <= 0 or elapsed >= 150000: return false
	sample_us += elapsed
	late += int(elapsed >= LATE_US)
	if sample_us < SAMPLE_US: return false
	var old := tier
	stable = stable + 1 if late <= 1 else 0
	if late >= 4:
		tier = mini(tier + 1, PIXELS.size() - 1)
	elif stable >= 10 and tier > 0:
		tier -= 1
		stable = 0
	sample_us = 0
	late = 0
	return tier != old
