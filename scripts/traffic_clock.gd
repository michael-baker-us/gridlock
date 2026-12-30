extends RefCounted
## Smooth alternating short and long render intervals without changing the
## simulation. Time is measured in ticks. Only the existing pair of poses
## can be sampled, so even a sudden stop never predicts a bumper position.
const BLEND := 0.08
var source := 0
var last_sample := 0.0
var shown := 0.0
var period := 0.0
var elapsed := 0.0

func reset() -> void:
	source = 0
	period = 0.0

func sample(board: Traffic, fraction: float, delta: float) -> float:
	var now := board.tick + fraction
	var step := now - last_sample
	var previous := shown
	if source == board.get_instance_id() and step == 0.0:
		elapsed = 0.0
		return shown - board.tick
	if source != board.get_instance_id() or step < 0.0 or step >= 1.6:
		# A board change, pause or dropped refresh starts a fresh sample.
		source = board.get_instance_id()
		period = 0.0
		shown = now
		elapsed = delta
	else:
		# Estimate the display cadence, then ease its phase back to the
		# simulation. This also handles refresh rates above 60 Hz.
		period = step if period == 0.0 else lerpf(period, step, BLEND)
		var next := lerpf(shown + period, now, BLEND)
		var lower := maxf(previous, maxf(board.tick, now - 0.45))
		var upper := minf(board.tick + 1.0, now + 0.45)
		shown = clampf(next, lower, upper)
		elapsed = (shown - previous) * Traffic.DT
	last_sample = now
	return shown - board.tick
