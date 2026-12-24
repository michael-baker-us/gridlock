extends SceneTree
## Run with -- POLICY DIFFICULTY SEED CSV_PATH. Numeric policies alternate axes.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 4:
		push_error("Expected policy, difficulty, seed and output path")
		quit(1)
		return
	var strategy := args[0]
	var difficulty := int(args[1])
	var run_seed := int(args[2])
	var file := FileAccess.open(args[3],FileAccess.WRITE)
	if not file:
		quit(1)
		return
	file.store_line("strategy,difficulty,seed,board,city,tick,clear,cars,target,score,swipes,switches,amber,quick,streak_breaks,max_streak,streak_points,nonstop,alerts,urgent_ticks,overload,blocked,gridlock,timeout,peak")
	for level in range(WorldTour.FIRST,Traffic.LEVEL_COUNT):
		var m := Traffic.new(run_seed,level,difficulty,strategy!="single")
		var peak := 0
		var switches := 0
		var amber := 0
		var alerts := 0
		var urgent := 0
		var quick := 0
		var breaks := 0
		var next := 0
		var d := 0
		var rng := RandomNumberGenerator.new()
		rng.seed=run_seed+level
		for t in range(9600):
			if t>=next:
				var direction := -1
				if strategy in ["smart","hold","single"]:
					direction=GapPolicy.choose(m)
					if strategy=="hold" and Traffic.same_phase(direction,m.green_direction):direction=-1
					next=t+45
				else:
					direction=d
					d=1-d
					next=t+(rng.randi_range(25,41) if strategy=="jitter" else int(strategy))
				if direction>=0:
					if m.green_direction>=0 and not Traffic.same_phase(direction,m.green_direction):switches+=1
					m.swipe(direction)
			if m.changing_phase():amber+=1
			var tier := m.multiplier()
			m.step()
			peak = maxi(peak, m.blocked_count())
			if tier>1 and m.multiplier()==1:breaks+=1
			for event in m.take_events():
				if event.kind=="score" and event.quick:quick+=1
				if event.kind=="queue_alert":alerts+=1
			if t%15==0 and m.urgent_queue().x>=0: urgent+=15
			if m.failed_lane>=0 or m.completed:break
		file.store_line(",".join([strategy,difficulty,run_seed,level,Traffic.LEVEL_NAMES[level],m.tick,int(m.completed),m.cleared,m.goal(),m.score,m.commands.size(),switches,amber,quick,breaks,m.longest_streak,m.streak_points,m.nonstop,alerts,urgent,int(m.overloaded),m.blocked_count(),int(m.failed_lane >= 0 and not m.overloaded),int(not m.completed and m.failed_lane < 0),peak]))
		file.flush()
	quit()
