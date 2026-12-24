extends SceneTree
## Verify the rendered models in both directions over two complete signals.
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 5: push_error(message)

func positions(crowd: Town.Scramble) -> PackedVector3Array:
	var result := PackedVector3Array()
	for i in range(Town.Scramble.PEOPLE):
		# The third cube is the torso, centered over the walker.
		var p := crowd.multimesh.get_instance_transform(i * Town.Scramble.PARTS + 2).origin
		result.append(Vector3(p.x,0,p.z))
	return result

func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Use a renderer to read the MultiMesh transforms")
		quit(1)
		return
	var town := Town.new()
	town.board = Traffic.new(1725,23,0,true)
	root.add_child(town)
	await process_frame
	var gate := town.board.local_gates[0]
	var crowd: Town.Scramble = town.tour_obstacles[gate.crossing]
	check(crowd.position == town.board.centers[gate.crossing], "Walkers are local to the marked junction")
	town._sync_gate(town.board,false)
	var previous := positions(crowd)
	var initial := previous.duplicate()
	for cycle in range(2):
		gate.cycle = cycle
		gate.state = Traffic.DRAINING
		gate.started = gate.due
		crowd.sync(gate, gate.started, false)
		var waiting := positions(crowd)
		for person in waiting:
			check(minf(absf(person.x),absf(person.z)) > 1.70, "Wait on the sidewalk outside both streets")
			for lamp in town.lamp_positions:
				check((crowd.position + person).distance_to(lamp) > 0.38, "No lamp in the queue")
		crowd.sync(gate,gate.started+200,false)
		check(positions(crowd)==waiting,"A delayed road clearance keeps the group at the curb")
		gate.state = Traffic.CLOSED
		gate.started += 201
		gate.deadline = gate.started + gate.duration
		previous = waiting
		for tick in range(gate.started, gate.deadline):
			crowd.sync(gate,tick,false)
			var people := positions(crowd)
			for i in range(people.size()):
				var p := people[i]
				check(p.distance_to(previous[i]) < 0.061, "No jump between frames")
				check(absf(absf(p.x)-absf(p.z)) < 0.44, "Follow a diagonal stripe")
				# Cars wait with their noses at +/- WIDE_STOP, on either
				# side of the centerline. Check the whole vehicle corridor.
				check(maxf(absf(p.x),absf(p.z)) < Traffic.WIDE_STOP - 0.2 or minf(absf(p.x),absf(p.z)) > Traffic.LANE_OFFSET + 0.55, "No walker enters a waiting vehicle")
				for j in range(i):
					check(p.distance_to(people[j]) > 0.32, "Walkers keep their own space")
			previous = people
		for i in range(previous.size()):
			check(previous[i].dot(waiting[i]) < 0 and minf(absf(previous[i].x),absf(previous[i].z)) > 1.70, "Opposite sidewalk reached before traffic resumes")
		crowd.sync(gate,gate.started,true)
		var still := positions(crowd)
		crowd.sync(gate,gate.deadline-1,true)
		check(positions(crowd)==still and still[0].length() < 2.5,"Reduced motion holds the occupied crossing")
		gate.cycle += 1
		gate.state = Traffic.OPEN
		gate.due = gate.deadline + 660
		crowd.sync(gate,gate.deadline,false)
		check(positions(crowd)==previous,"Walkers stay on the arrival sidewalk on green")
		for person in positions(crowd):
			check(minf(absf(person.x),absf(person.z))>1.70,"Road reopens clear")
	check(previous[0].dot(initial[0])>0, "Return trip reaches the original corner")
	town.queue_free()
	await process_frame
	print("Scramble: %d checks, %d failures" % [checks, failures])
	quit(int(failures>0))
