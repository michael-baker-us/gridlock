extends "res://tests/endurance_test.gd"
## Run one shard of the policy and endurance fixtures, retaining every seed.
## File inputs make resumption and comparing identical drives inexpensive.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=2:
		push_error("Pass the job CSV and the result CSV")
		quit(1)
		return
	if args[0] == "--catalog":
		var catalog := FileAccess.open(args[1], FileAccess.WRITE)
		if catalog == null:
			quit(1)
			return
		for board in range(Traffic.LEVEL_COUNT):
			catalog.store_csv_line([str(board), Traffic.LEVEL_NAMES[board], str(Traffic.GOALS[board])])
		catalog.close()
		quit()
		return
	var jobs := FileAccess.open(args[0],FileAccess.READ)
	var output := FileAccess.open(args[1],FileAccess.WRITE)
	if jobs==null or output==null:
		quit(1)
		return
	while not jobs.eof_reached():
		var job := jobs.get_csv_line()
		if job.size()!=5: continue
		var row := simulate(job[0],int(job[1])==1,int(job[2]),int(job[3]),int(job[4]))
		output.store_csv_line(job + row)
		output.flush()
	output.close()
	quit()

func simulate(policy: String, flow: bool, difficulty: int, board: int, seed_id: int) -> PackedStringArray:
	var endurance := policy=="endurance"
	var seed_value := 10000+seed_id if endurance else seed_id
	var run := Traffic.new(seed_value,board,difficulty,flow)
	var random := RandomNumberGenerator.new()
	random.seed = seed_id
	var headings: Array[int] = []
	for road in run.roads:
		for heading in road.stop_directions:
			if heading not in headings: headings.append(heading)
	var multi := 0
	var steps := 0
	var problem := ""
	for t in range(10800 if endurance else 9000):
		if t % (15 if endurance else 45) == 0:
			var direction := -1
			match policy:
				"rotation": direction = headings[int(t/45)%headings.size()]
				"first":
					for heading in headings:
						if run.available(heading):
							direction = heading
							break
				"endurance": direction = GapPolicy.choose(run) if seed_id%5!=0 else random.randi_range(0,3)
				"smart": direction = GapPolicy.choose(run)
				_: return PackedStringArray(["unknown policy"])
			multi += int(run.swipe(direction)>1)
		run.step()
		run.take_events()
		steps += 1
		if endurance:
			problem = validate(run)
			if not problem.is_empty(): break
		if run.completed or run.failed_lane>=0: break
	var outcome := "clear" if run.completed else ("overload" if run.overloaded else ("gridlock" if run.failed_lane>=0 else "timeout"))
	return PackedStringArray([str(steps),str(run.tick),str(run.cleared),str(run.score),str(multi),outcome,str(run.failed_lane),str(run.failed_segment),problem])
