extends SceneTree
## Optional replay audit. Pass output.csv, then an optional shard index and count.
## Keep pressure active but disable Queue Overload to stress backed-up exits.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() not in [1, 3]:
		push_error("Pass output.csv [shard index] [shard count]")
		quit(1)
		return
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	var start := int(args[1]) if args.size() == 3 else 0
	var stride := int(args[2]) if args.size() == 3 else 1
	if file == null or start < 0 or start >= stride:
		quit(1)
		return
	file.store_line("board,road,flow,ticks,cleared,exit_stops,outcome")
	var failures := 0
	for level in range(start, Traffic.LEVEL_COUNT, stride):
		for flow in [true, false]:
			var m := Traffic.new(1725, level, 2, flow, false)
			var cadence := 180 if flow else 90
			var headings := [Traffic.NORTH, Traffic.EAST, Traffic.SOUTH, Traffic.WEST]
			var stops := 0
			for t in 9000:
				if t % cadence == 0:
					m.swipe(headings[(t / cadence) % headings.size()])
				m.step()
				m.take_events()
				for lane in m.lane_count():
					if m.lanes[lane].is_empty() or m.roads[lane].receiver >= 0:
						continue
					var car: Traffic.Vehicle = m.lanes[lane].front()
					# A new reservation can be granted after movement this tick.
					# Count only leads already past their final stop line.
					var last := m.segment_count(lane) - 1
					if car.stalled and car.front > m.stop_for(lane, last) and not m.automatic_crossing(m.roads[lane].crossings[last]):
						stops += 1
				if m.failed_lane >= 0 or m.completed:
					break
			var outcome := "clear" if m.completed else ("gridlock" if m.failed_lane >= 0 else "running")
			file.store_csv_line([str(level), Traffic.LEVEL_NAMES[level], str(flow), str(m.tick), str(m.cleared), str(stops), outcome])
			file.flush()
			failures += int(stops > 0)
	file.close()
	print("Drives with a stationary lead at an open exit: ", failures)
	quit(int(failures > 0))
