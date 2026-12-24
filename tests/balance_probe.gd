extends SceneTree
## Compare deterministic Tour play. The numeric strategy alternates axes
## every N simulation ticks. Smart and single consult GapPolicy every 45 ticks.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or (args[1] not in ["smart", "single"] and int(args[1]) <= 0):
		printerr("Usage: -- output.csv smart|single|ticks [seed] [decision_ticks]")
		quit(2)
		return
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if file == null:
		printerr("Cannot open ", args[0])
		quit(2)
		return
	var policy := args[1]
	var run_seed := int(args[2]) if args.size() > 2 else 1725
	var cadence := maxi(1,int(args[3])) if args.size() > 3 else 45
	if cadence != 45 and policy in ["smart", "single"]:
		print("Decision interval in ticks: ", cadence)
	file.store_line("strategy,seed,level,city,difficulty,clear,cars,goal,score,nonstop,wait_ticks,alerts,peak,tick,failed_lane,failed_segment")
	for difficulty in [2, 1, 0]:
		for level in range(WorldTour.FIRST, Traffic.LEVEL_COUNT):
			var model := Traffic.new(run_seed, level, difficulty, policy != "single")
			var alerts := 0
			var peak := 0.0
			for t in range(9600):
				if policy in ["smart", "single"]:
					if t % cadence == 0:
						model.swipe(GapPolicy.choose(model))
				elif t % int(policy) == 0:
					model.swipe((t / int(policy)) % 2)
				model.step()
				for event in model.take_events():
					if event.kind == "queue_alert":
						alerts += 1
				if t % 15 == 0 or model.failed_lane >= 0:
					for lane in range(model.lane_count()):
						for segment in range(model.segment_count(lane)):
							peak = maxf(peak, model.queue_pressure(lane, segment))
				if model.completed or model.failed_lane >= 0:
					break
			file.store_line("%s,%d,%d,%s,%d,%d,%d,%d,%d,%d,%d,%d,%.3f,%d,%d,%d" % [
				policy, run_seed, level, Traffic.LEVEL_NAMES[level], difficulty, int(model.completed),
				model.cleared, model.goal(), model.score, model.nonstop, model.cleared_wait_ticks,
				alerts, peak, model.tick, model.failed_lane, model.failed_segment])
			file.flush()
	file.close()
	quit()
