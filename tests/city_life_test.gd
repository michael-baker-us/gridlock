extends SceneTree
## Test the actual emitted positions, including in headless export checks.
const Flights := preload("res://scripts/streetscapes/bird_flights.gd")
const Weather := TownConditions.Weather
const Light := TownConditions.TimeOfDay
const MIGRANTS := ["Vancouver","Chicago","Auckland","Panama City","Gibraltar"]
var checks := 0
var failures := 0

class Sample extends MultiMeshInstance3D:
	var points: Array[Vector3] = []
	func block(at: Vector3, _size: Vector3, _color: Color, _yaw := 0.0, _tilt := 0.0) -> void:
		points.append(at)

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func flight(town: Town, city: String, sample: Sample) -> void:
	var life := town.activity
	var f := life.flights
	if city in MIGRANTS:
		f.configure(town,701)
		check(f.kind==Flights.Kind.NONE,city+" quiet outside passage")
		f.configure(town,322)
		if city=="Panama City":
			check(f.kind==Flights.Kind.NONE,"Panama only uses the autumn count")
		else:
			check(f.bearing.z<0,city+" northbound in March")
	f.configure(town,1016)
	check(f.count in range(1,6) and f.interval-f.duration>20,city+" small flocks with long gaps")
	if city in MIGRANTS:
		check(f.bearing.z>0,city+" southbound in October")
	var middle := f.first+f.duration/2
	sample.points.clear()
	for time: float in [0.0,f.first-0.1,f.first+f.duration+0.1]:
		f.draw(sample,time,Light.DAY,Weather.CLEAR)
	for weather in [Weather.RAIN,Weather.SNOW,Weather.FOG]:
		f.draw(sample,middle,Light.DAY,weather)
	f.draw(sample,middle,Light.NIGHT,Weather.CLEAR)
	check(sample.points.is_empty(),city+" respects visibility and time")
	f.draw(sample,middle,Light.DAY,Weather.CLEAR)
	check(not sample.points.is_empty(),city+" visible during flight")
	var points := sample.points.duplicate()
	sample.points.clear()
	f.draw(sample,middle,Light.DAY,Weather.CLEAR)
	check(points==sample.points,city+" same instant, same pose")
	var camera := town.camera
	for edge: float in [f.first,f.first+f.duration-0.001]:
		sample.points.clear()
		f.draw(sample,edge,Light.DAY,Weather.CLEAR)
		for point in sample.points:
			var projected := Vector2(camera.global_basis.x.dot(point),camera.global_basis.y.dot(point))
			check(not town.scenery_focus.has_point(projected),city+" enters and exits offscreen")
	var board := town.board
	board.tick = roundi(middle*60)
	board.city.seasonal_color = 0
	life.sync(town,board,false)
	var total := life.used
	check(total < life.multimesh.instance_count,city+" fits batch")
	f.configure(town,1016)
	f.kind = Flights.Kind.NONE
	life.last = -1
	life.sync(town,board,false)
	check(total-life.used==points.size(),city+" adds only the selected birds")
	f.configure(town,1016)
	life.sync(town,board,true)
	var still := life.used
	board.tick += 360
	life.sync(town,board,true)
	check(life.last==0 and life.used==still,city+" motion preference holds the scene")
	check(board.score==0 and board.commands.is_empty(),city+" no traffic input or score")

func sports(town: Town, sample: Sample) -> void:
	var game := town.activity.field
	check(game!=null,"Stadium field is attached")
	if not game: return
	for frame in range(181):
		sample.points.clear()
		if game.cricket: game.delivery(sample,frame/10.0)
		else: game.football(sample,frame/10.0)
		var inside := true
		for point in sample.points:
			var p := game.field.affine_inverse()*point
			if absf(p.x)>game.half_size.x+0.1 or absf(p.z)>game.half_size.y+0.14 or p.y<0: inside = false
		check(inside and sample.points.size()>=26,"Play stays inside the pitch at %d" % frame)
	var life := town.activity
	town.board.tick = 300
	life.sync(town,town.board,false)
	var total := life.used
	town.weather = Weather.FOG
	life.sync(town,town.board,false)
	check(total-life.used==sample.points.size(),"Bad weather clears the pitch at the same tick")

func run() -> void:
	var now := int(Time.get_unix_time_from_datetime_string("2026-03-15T07:30:00"))
	check(Flights.local_date("Vancouver",now,{})==314,"Offline standard time")
	check(Flights.local_date("Vancouver",now,{"offset":-7*3600})==315,"Live city offset across local midnight")
	var sample := Sample.new()
	var game: Node3D = load("res://scenes/main.tscn").instantiate()
	game.save_path = "user://city-life-%d.cfg"%OS.get_process_id()
	game.direct_run = true
	root.add_child(game)
	game.process_mode = Node.PROCESS_MODE_DISABLED
	game.time_choice = Light.DAY
	game.weather_choice = Weather.CLEAR
	var eligible := 0
	for board in Traffic.LEVEL_COUNT:
		var city: String = Traffic.LEVEL_NAMES[board]
		var flies := city in MIGRANTS or Flights.LOCAL.has(city)
		if not flies and city not in ["Barcelona","Cape Town","Adelaide","Garden Bend","Amsterdam","Vienna"]: continue
		game.level = board
		game._reset("test",1725)
		var town: Town = game.town
		if flies:
			flight(town,city,sample)
			eligible += 1
		elif city in ["Cape Town","Adelaide","Garden Bend"]:
			sports(town,sample)
		else:
			check(town.activity.flights.kind==Flights.Kind.NONE,city+" sky stays clear")
	check(eligible==18,"Only selected locations have flyovers")
	sample.free()
	game.queue_free()
	await process_frame
	print("City life: %d checks, %d failures" % [checks,failures])
	quit(int(failures>0))
