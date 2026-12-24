class_name TourPostcard
extends TourStage
## A pocket-sized version of the chosen stop, on its own loop of road.
var island: Node3D
var car: MeshInstance3D
var clouds: Array[Node3D] = []
var board := -1
var yaw := -0.55
var turn_left := 0.0
var age := 0.0
var clock := 0.0
var motion := true
var span := 0.0
var sky_color := GradientTexture2D.new()

func create(town: Town) -> void:
	setup(Color("#70d6f2"), 31.0)
	transparent_bg = true
	sky_color.fill_to = Vector2.DOWN
	sky_color.gradient = Gradient.new()
	sky_color.gradient.colors = PackedColorArray([Color("#43b9ee"),Color("#b9f5ef")])
	for i in range(5):
		var cloud := Node3D.new()
		add_child(cloud)
		for j in range(3):
			town.rounded(cloud, Vector3(j-1,0.19 if j==1 else 0.0,0), Vector3(1.5,1.0 if j==1 else 0.56,1.4),Color("#fffcf0"),0.14)
		cloud.scale = Vector3.ONE * (0.72 + (i%3)*0.24)
		batch(town,cloud)
		clouds.append(cloud)

func display(town: Town, id: int, rect: Rect2, reduced: bool) -> void:
	motion = not reduced
	var city: String = WorldTour.data(id).name
	var tall: float = TourLandmarks.MODELS[city][1]
	var height := maxf(9.4 + maxf(0.0,tall-4.0)*0.86, 13.5*rect.size.y/rect.size.x)
	span = height * rect.size.x/rect.size.y
	frame(rect,height,Vector3.UP * maxf(0.28,(tall-3.2)*0.42))
	if board != id:
		board = id
		age = 0.0
		yaw = -0.55
		turn_left = 0.0
		if island:
			island.visible = false
			island.queue_free()
		island = Node3D.new()
		add_child(island)
		var lot := Node3D.new()
		island.add_child(lot)
		lot.position.y = 0.032
		TourLandmarks.new().preview(town,lot,city)
		_base(town, WorldTour.data(id).feature)
		batch(town,island)
		car = town._mesh(island,Vector3.ZERO,town._vehicle_mesh(1,Color("#ffbd22"),false,Town.TourFleet.vehicle(city,1,1)),town.vertex_material)
		town._shadow(car,Vector3(0.06,-0.004,0.04),Vector2(0.93,1.08))
	_pose()
	set_process(motion)
	render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if motion else SubViewport.UPDATE_ONCE

func _base(town: Town, feature: String) -> void:
	var dry := feature in ["desert","pass","safari","market","palm"]
	var grass := Color("#ffcb69") if dry else Color("#94d850")
	town.rounded(island,Vector3(0,-0.64,0),Vector3(9.6,0.82,7.6),Color("#b86c40"),0.30)
	town.rounded(island,Vector3(0,-0.31,0),Vector3(9.82,0.29,7.82),Color("#ffbe66"),0.15)
	town.rounded(island,Vector3(0,-0.115,0),Vector3(9.96,0.20,7.96),grass,0.10)
	town.rounded(island,Vector3(0,-0.015,0),Vector3(9.15,0.04,7.15),Town.ROAD)
	town.box(island,Vector3(0,0.006,0),Vector3(6.95,0.02,4.95),Town.CURB)
	town.box(island,Vector3(0,0.02,0),Vector3(6.75,0.018,4.75),grass)

	for side in [-1,1]:
		for i in range(-4,5):
			town.box(island,Vector3(i*0.84,0.013,3.03*side),Vector3(0.43,0.015,0.054),Town.PAINT)
		for i in range(-3,4):
			town.box(island,Vector3(4.03*side,0.013,i*0.84),Vector3(0.054,0.015,0.43),Town.PAINT)
		for z in [-2.8, -1.9, 1.85, 2.67]:
			var pos := Vector3(4.76*side,0,z)
			var h := 0.68 if absf(z)<2.0 else 0.96
			town.box(island,pos+Vector3.UP*0.24,Vector3(0.10,0.50,0.10),Color("#784833"))
			town.rounded(island,pos+Vector3.UP*h*0.74,Vector3(0.43,h*0.8,0.43),Color("#259457") if h>0.7 else Color("#5bb742"),0.065)

func spin() -> void:
	if motion:
		turn_left += PI/2
	else:
		yaw += PI/2

func _process(delta: float) -> void:
	var step := turn_left*(1.0-exp(-12.0*delta))
	yaw += step
	turn_left -= step
	clock += delta
	age += delta
	_pose()

func _pose() -> void:
	if not island: return
	var drift := 0.12*sin(clock*0.7) if motion else 0.0
	var lift := 0.09*sin(clock*1.8) if motion else 0.0
	var pop := 1.0 + 0.11*sin(age*13.0)*exp(-age*6.5) if motion else 1.0
	island.scale = Vector3.ONE*pop
	island.position.y = lift
	island.rotation.y = yaw + drift
	# Four straights joined by quarter circles. The car stays tangent to the loop.
	var run := fposmod(3.1 + clock*2.7,24.0+PI)
	var corner := Vector2(-3.5,2.5)
	var heading := 0.0
	for length in [7.0,5.0,7.0,5.0]:
		var along := Vector2.RIGHT.rotated(heading)
		var outward := Vector2.DOWN.rotated(heading)
		if run <= length:
			corner += along*run + outward*0.5
			break
		corner += along*length
		run -= length
		if run < PI/4:
			heading -= run*2.0
			corner += Vector2.DOWN.rotated(heading)*0.5
			break
		run -= PI/4
		heading -= PI/2
	car.position = Vector3(corner.x,0.016,corner.y)
	car.rotation.y = -PI/2 - heading
	for i in range(clouds.size()):
		var x := fposmod((i*0.37+0.20)*(span+5)+clock*(0.20+i*0.04),span+5)-(span+5)/2
		var y := lens.size*(0.38-0.17*i)
		clouds[i].position = lens.position - lens.basis.z*(lens.size+55) + Vector3.RIGHT*x + lens.basis.y*y
