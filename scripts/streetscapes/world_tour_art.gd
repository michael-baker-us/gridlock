class_name WorldTourArt
extends Streetscape
## Authored district landmarks and shared street furniture. Site selection is
## deterministic and checks the same road and camera envelopes as City.

const District := preload("res://scripts/streetscapes/tour_district.gd")
const Ground := preload("res://scripts/streetscapes/tour_ground.gd")
const SANDSTONE := Color("#d9bf91")
const BRICK := Color("#bb8065")
const SLATE := Color("#70878b")
const STEEL := Color("#c0d0ca")

# Form follows the district, even in the last row cut off by the frame.
const TOWERS := ["OperaHouse","ScienceWorld","Costanera","PearlTower","PalaceGate","VegasSphere","GrandMosque","KICC","BayKarsts"]
const TILED := ["Rialto","Colosseum","HagiaSophia","CharlesBridge","Parthenon","ViennaOpera","Parliament","Boudha","ClockGate","Basil","YasakaPagoda","WatArun"]
const BALCONIES := ["Capitolio","StLouis","ClockGate","WonderHouse","BlueVillage","Parthenon","Huaca","TahitianPeaks"]
const GABLES := ["CanalRow","Nyhavn","Hallgrim"]
const TROPICAL := ["SplitGate","Iguazu","Kukulkan","AngkorWat","Falls","SunTerraces"]
const ARID := ["Canyon","Treasury","LuxorPylons","Balloons"]

var ground_plan := Ground.new()

func build() -> void:
	var feature: String = board.tour.feature
	var kind: String = board.tour.kind
	if feature in ["desert", "pass", "skerries", "stacks", "safari", "tunnel", "wildbridge", "cedars", "spiralrail"]:
		frontage(town.ground_color.darkened(0.08), 0.29)
	else:
		frontage(town.pavement_color.lightened(0.16), 0.55)
	TourLandmarks.new().build(self)
	District.new().build(self)
	_shoreline()
	match feature:
		"eixample": _eixample()
		"rio": _promenade()
		"shibuya", "times": _screen_district(feature)
		"stadium", "oval": _stadium(feature)
		"river": _river_office()
		"tram", "streetcar", "doubletram", "brt", "railstation", "railmarket": _transit(feature)
		"octagon", "arch", "market", "cycle": _plaza(feature)
		"bica", "lombard", "hotel", "arches": _hillside()
		"ferry", "airport", "terminals": _terminal(feature)
		"palm": _palms()
		"safari": _waterhole()
		"gondola", "magic": _engineering(feature)
	_destination_details(feature)
	ground_plan.build(self)
	extend_frontage(kind, 46 if kind in ["city", "shops", "terminal"] or feature == "rio" else 26)
	if kind in ["city", "terminal", "shops", "works"] or feature in ["bica","hotel","lombard","arches","gondola"]:
		_extend_blocks(kind)
	_fill_district()
	ground_plan.finish()
	ground_plan.art=null
	# Keep the foreground low while extending local vegetation and lots
	# beyond frame. A fixed grid is only the set of candidate planting sites.
	for x in range(-16, 17, 3):
		for z in range(-18, 17, 3):
			var at := point(float(x) + sin(z * 1.9) * 0.55, float(z) + cos(x * 1.7) * 0.55)
			if feature not in ARID and feature not in ["desert","pass","skerries","safari"] and _land(at, 0.5) and town._visible_scenery(at) and (kind in ["forest", "farm", "park", "homes", "coast"] or (x + z) % 5 == 0):
				tree(at, 0.8 if kind in ["city", "works"] else 1.0, kind == "forest" and feature not in TROPICAL)

## Continue existing buildings from their party walls, with gaps for alleys.
## Use the original property rotation so the roof lines follow the street.
func _extend_blocks(kind: String) -> void:
	var added := 0
	var frame := town.scenery_focus
	var basis := town.camera.global_basis
	if footprints.is_empty(): return
	var landmark: Dictionary = footprints.front()
	var view_center := Vector2(landmark.position.dot(basis.x), landmark.position.dot(basis.y))
	var properties := footprints.duplicate()
	for lot: Dictionary in properties:
		if not lot.role.begins_with("Outer") or lot.height < 1.0: continue
		for direction in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD]:
			var size := Vector2(3.4,2.65)
			var spacing: float = (lot.size.x + size.x)*0.5 + 0.13 if direction.x != 0.0 else (lot.size.y + size.y)*0.5 + 0.45
			var at: Vector3 = lot.position + direction.rotated(Vector3.UP,lot.yaw)*spacing
			var projected := Vector2(at.dot(basis.x),at.dot(basis.y))
			if not frame.grow(1.2).has_point(projected): continue
			# Leave the skyline behind the landmark legible.
			if projected.distance_to(view_center)<landmark.size.x*0.55+2.8: continue
			var height := clampf(float(lot.height), 1.91, 3.75) if projected.y > frame.get_center().y else 1.91
			if not conflicts(at,size,lot.yaw,height).is_empty() or _hides_approach(at,size,lot.yaw,height): continue
			var group := site("Outer" + kind.capitalize(), at, size, height, lot.yaw)
			if group:
				frontage_lot(group,size,kind,height,added+3)
				added += 1
				if added==8: return

## Find a genuine parcel close to the camera's reference frame. Preferred
## coordinates are tried first. All authored geometry remains in the lot.
func _parcel(role: String, size: Vector2, height: float, preferred: Vector2 = Vector2.ZERO) -> Node3D:
	var at := point(preferred.x, preferred.y)
	if town._visible_scenery(at) and conflicts(at, size, 0.0, height).is_empty() and not _hides_approach(at, size, 0.0, height):
		return site(role, at, size, height)
	var candidates: Array[Vector3] = []
	for x in range(-14, 15, 2):
		for z in range(-14, 15, 2):
			var candidate := point(x, z)
			if town._visible_scenery(candidate):
				candidates.append(candidate)
	candidates.sort_custom(func(a: Vector3, b: Vector3) -> bool:
		var focus := town.scenery_focus.get_center()
		var pa := Vector2(a.dot(town.camera.global_basis.x), a.dot(town.camera.global_basis.y))
		var pb := Vector2(b.dot(town.camera.global_basis.x), b.dot(town.camera.global_basis.y))
		return pa.distance_squared_to(focus) < pb.distance_squared_to(focus))
	for candidate in candidates:
		if conflicts(candidate, size, 0.0, height).is_empty() and not _hides_approach(candidate, size, 0.0, height):
			return site(role, candidate, size, height)
	return null

func _slab(group: Node3D, size: Vector2, tint: Color = WALK) -> void:
	town.box(group, Vector3(0, 0.026, 0), Vector3(size.x, 0.052, size.y), tint)

func _block(group: Node3D, center: Vector3, size: Vector3, tint: Color, floors: int = 2) -> void:
	if center.y < 0.20:
		var cast := Vector3(0.28,0,0.42).rotated(Vector3.UP,-group.rotation.y)*minf(2.0,size.y*0.52)
		town._shadow(group,Vector3(center.x,0.069,center.z)+cast,Vector2(size.x+0.81+size.y*0.19,size.z+0.69+size.y*0.32))
	town.box(group, center + Vector3.UP * size.y / 2, size, tint)
	town.box(group, center + Vector3.UP * (size.y + 0.05), Vector3(size.x+0.07, 0.1, size.z+0.07), tint.darkened(0.17))
	for f in range(floors):
		var y := center.y + (f + 0.55) * size.y / floors
		for side in [-1, 1]:
			for i in range(maxi(1, floori(size.x / 0.65))):
				var x := center.x - size.x / 2 + (i+0.5)*size.x/maxi(1, floori(size.x / 0.65))
				glass(group, Vector3(x, y, center.z + side*(size.z/2+0.016)), Vector3(0.32, 0.32, 0.025))
			for i in range(maxi(1, floori(size.z / 0.65))):
				var z := center.z - size.z/2 + (i+0.5)*size.z/maxi(1,floori(size.z/0.65))
				glass(group, Vector3(center.x+side*(size.x/2+0.016),y,z),Vector3(0.025,0.32,0.32))

func _eixample() -> void:
	# Place the central Eixample block first, then continue the same
	# chamfered perimeter across neighboring parcels.
	var centers: Array[Vector2] = [Vector2.ZERO,Vector2(7.4,0),Vector2(-7.4,0),Vector2(0,-7.6),Vector2(0,7.6)]
	for i in range(centers.size()):
		var at := point(centers[i].x,centers[i].y)
		var size := Vector2(4.55,4.55)
		var height := 2.35 if i>0 else 1.42
		while height>=0.82 and (not conflicts(at,size,0,height).is_empty() or _hides_approach(at,size,0,height)):
			height -= 0.22
		if height<0.82 or not town._visible_scenery(at):
			continue
		var group := site("EixampleCourt",at,size,height)
		if not group: continue
		_slab(group,size)
		town.box(group,Vector3(0,0.06,0),Vector3(2.05,0.06,2.05),LAWN)
		# Faceted corner wings enclose a real shared garden.
		for j in range(8):
			var angle := j * PI / 4.0
			var wing := Node3D.new()
			group.add_child(wing)
			wing.position = Vector3(sin(angle)*1.65,0.06,cos(angle)*1.65)
			wing.rotation.y = angle
			var width := 1.94 if j%2==0 else 1.22
			var h := height-0.22-minf(0.47,height*0.22)*float((j+2*i)%5)/4.0
			var floors := maxi(1,roundi(h/0.60))
			_block(wing,Vector3.ZERO,Vector3(width,h,0.98),[SANDSTONE,Color("#c8a58a"),Color("#e1c6a1"),BRICK][(i+j)%4],floors)
			for floor in range(1,floors):
				town.box(wing,Vector3(0,floor*h/floors,0.53),Vector3(width-0.16,0.07,0.22),STEEL)
				if (j+floor+i)%3 == 1:
					town.box(wing,Vector3(0,floor*h/floors+0.08,0.55),Vector3(width*0.7,0.12,0.18),Color("#43835a"))
					for pot in [-1,0,1]:
						town.box(wing,Vector3(pot*0.22,floor*h/floors+0.16,0.58),Vector3(0.16,0.10,0.14),Color("#ee5260"))
			town.box(wing,Vector3(0,h+0.08,0),Vector3(width-0.05,0.10,0.94),Color("#a46a53"))
			town.box(wing,Vector3(0,0.23,0.49),Vector3(width-0.12,0.23,0.05),Color("#6d8b83"))
			if j%2==0:
				town.box(wing,Vector3(0,h+0.12,0),Vector3(width*0.68,0.08,0.57),Color("#e6b67b") if j==0 else Color("#b3553e"))
				town.box(wing,Vector3(0.53,h+0.14,0),Vector3(0.29,0.16,0.46),Color("#e4d2ab"))
				town.box(wing,Vector3(0,0.48,0.53),Vector3(1.23,0.09,0.16),Color("#307e69") if i%2 else Color("#bb4333"))
		town._cylinder(group,Vector3(0,0.18,0),0.50,0.24,Color("#83a27b"))
		for j in 3:
			var corner := Vector3(cos(j*2.1+i)*0.59,0.08,sin(j*2.1+i)*0.59)
			_grove(group,corner,height*(0.80+0.06*j),1.03,i+j)
		town.box(group,Vector3(0,0.32,0),Vector3(0.61,0.04,0.61),Color("#53bec2"))

func _promenade() -> void:
	var coast := float(board.tour.water)
	zone(-24,coast+1.8,24,-1.75,Color("#f1e6d2"),1)
	# A shaded promenade, beach furniture, swimming markers and surf
	# keep the large water area visually connected to the neighborhood.
	for i in range(-10,11):
		var x:=i*2.65
		for j in range(3):
			town.box(town,Vector3(x+j*0.62,-0.235,coast-0.48-j*0.59),Vector3(0.54,0.013,0.09),Color("#a2d8d9"))
		if i%2==0:
			person(town,town,Vector3(x,0.047,coast+3.55),Traffic.PALETTE[posmod(i,6)])
			town.box(town,Vector3(x,0.12,coast+4.2),Vector3(0.63,0.17,0.29),Color("#ae9376"))
		else:
			town.box(town,Vector3(x,0.06,coast+3.82),Vector3(0.90,0.10,0.045),Color("#f1e4bf"))
	for x in [-11.0,9.0]:
		var at:=Vector3(x,-0.13,coast-2.3)
		town.box(town,at,Vector3(1.24,0.22,0.47),Color("#f4e7c4"))
		town.box(town,at+Vector3.UP*0.44,Vector3(0.40,0.67,0.035),Color("#fbefd4"))
	for i in range(-125,126):
		var x := i * 0.24
		for row in range(2):
			var z := coast+2.30+row*0.62+sin(x*1.64)*0.26
			town.box(town,Vector3(x,0.022,z),Vector3(0.25,0.019,0.23),Color("#536a6c"))
	for i in range(-8,9):
		var at := Vector3(i*2.3,0,coast+0.75+cos(i*2.1)*0.33)
		if town._visible_scenery(at):
			town.box(town,at+Vector3.UP*0.30,Vector3(0.038,0.60,0.038),SANDSTONE)
			town._cylinder(town,at+Vector3.UP*0.64,0.37,0.10,[Color("#e2735f"),Color("#edd89e"),Color("#4c96a6")][posmod(i,3)],8)
			town.box(town,at+Vector3(0.40,0.045,0),Vector3(0.38,0.07,0.17),Color("#d38c6d"))
	for i in range(-6,7):
		var at := Vector3(i*3.47,0.02,coast+4.98)
		if town._visible_scenery(at) and _road_clear(at,Vector2(1.9,1.9),0,1.88):
			town._palm(at,1.34+0.18*posmod(i,3))
	var group := _parcel("CopacabanaHotel",Vector2(4.1,3.1),4.3,Vector2(0,4))
	if group:
		_slab(group,Vector2(4.1,3.1))
		_block(group,Vector3(0,0.07,-0.25),Vector3(3.7,3.85,2.18),Color("#e3c9a3"),6)
		for y in range(1,7):
			town.box(group,Vector3(0,y*0.54,0.94),Vector3(3.8,0.09,0.25),STEEL)

# Broadway tapers through two pedestrian blocks between the avenues.
# Reserve them before buildings and pavement details compete for the space.
func _broadway() -> void:
	for i in 2:
		var a: Vector3 = board.centers[i]
		var b: Vector3 = board.centers[i+4]
		var center := a.lerp(b,0.5)
		var size := Vector2(absf(b.x-a.x)-2.78,absf(b.z-a.z)-2.78)
		var lot := site("BroadwayPlaza",center,size,0.74)
		if not lot: continue
		var sign_value := 1.0 if i==0 else -1.0
		town.box(lot,Vector3(0,0.047,0),Vector3(size.x,0.04,size.y),Color("#6a7d8d"))
		for j in 12:
			var z := (j-5.5)*0.39
			var width := 1.49+z*0.52*sign_value
			town.box(lot,Vector3((size.x-width)*0.5-0.08,0.078,z),Vector3(width,0.018,0.38),Color("#b4c0c7").lightened(0.08*(j%3)))
			if j%2==0:
				town.box(lot,Vector3(-1.43,0.19,z),Vector3(0.09,0.27,0.09),STEEL)
		town.box(lot,Vector3(-0.84,0.16,1.04*sign_value),Vector3(0.24,0.21,2.08),STEEL).rotation.y=-0.49*sign_value
		for j in 3:
			# The inside corner now belongs to the walk queue.
			if j==0: continue
			var at := Vector3(0.51-0.27*j,0.1,(-1.46+j*1.42)*sign_value)
			var red := Color("#da3646")
			town._cylinder(lot,at+Vector3.UP*0.27,0.28,0.07,red,8)
			town.box(lot,at+Vector3.UP*0.12,Vector3(0.07,0.3,0.07),SLATE)
			for side in [-1,1]:
				town.box(lot,at+Vector3(0.42*side,0.10,0),Vector3(0.26,0.2,0.24),red)
				person(town,lot,at+Vector3(0.42*side,0.19,0),Traffic.PALETTE[j+side+1],true)
			person(town,lot,Vector3(1.18,0.09,j*1.36-1.63),Traffic.PALETTE[j])
			person(town,lot,Vector3(-1.12,0.09,j*0.68-1.78),STEEL if j==1 else BRICK)

func _screen_district(feature: String) -> void:
	if feature=="times": _broadway()
	if feature=="shibuya":
		var plinth := _parcel("HachikoSquare",Vector2(2.25,2.1),1.92,Vector2(-3,-1.65))
		if plinth:
			_slab(plinth,Vector2(2.25,2.1))
			town._cylinder(plinth,Vector3(0,0.31,0),0.72,0.52,SLATE,8)
			var bronze := Color("#42665c")
			town._ellipsoid(plinth,Vector3(0,0.97,-0.09),Vector3(0.65,0.93,0.72),bronze)
			town._ellipsoid(plinth,Vector3(0,1.47,0.19),Vector3(0.61,0.58,0.53),bronze)
			town.box(plinth,Vector3(0,1.40,0.48),Vector3(0.31,0.24,0.33),bronze)
			for side in [-1,1]:
				town.box(plinth,Vector3(side*0.18,0.86,0.26),Vector3(0.15,0.69,0.17),bronze)
				town.box(plinth,Vector3(side*0.18,1.71,0.15),Vector3(0.17,0.32,0.15),bronze).rotation.z=0.24*side
	var group := _parcel("ScreenCorner",Vector2(4.2,3.2),5.8,Vector2(4,-5))
	if not group: group = _parcel("ScreenCorner",Vector2(2.5,2.5),3.6)
	if not group: return
	var lot: Vector2 = footprints.back().size
	_slab(group,lot)
	_block(group,Vector3(0,0.07,-0.1),Vector3(lot.x-0.45,3.1,lot.y-0.6),Color("#b9c8c7"),4)
	for i in range(4):
		var tint: Color = [Color("#e4a665"),Color("#91c4c3"),Color("#dc7772"),Color("#556681")][i]
		town.box(group,Vector3(0,0.87+i*0.56,lot.y/2-0.12),Vector3(lot.x-0.7,0.43,0.08),tint).set_meta("weather_surface",TownConditions.Surface.DISPLAY)
		town.box(group,Vector3(-0.23,0.87+i*0.56,lot.y/2-0.066),Vector3(0.58,0.10,0.025),Color("#fff1c8"))
	if feature == "times":
		for i in range(3):
			town.box(group,Vector3(0,0.10+i*0.15,lot.y/2-0.22-i*0.20),Vector3(lot.x-0.35,0.14,0.26),Color("#b85a50"))

func _stadium(feature: String) -> void:
	var group := _parcel("StadiumConcourse",Vector2(7.0,6.3),2.0,Vector2(6,-2))
	if not group: group = _parcel("StadiumConcourse",Vector2(5.4,4.8),1.82)
	if not group: return
	var lot: Vector2 = footprints.back().size
	_slab(group,lot,Color("#c6c8b7"))
	var shell := town._cylinder(group,Vector3(0,0.56,0),1.0,1.03,Color("#b6c5c5"),48)
	shell.scale = Vector3(lot.x*0.46,1,lot.y*0.44)
	var pitch := town._cylinder(group,Vector3(0,1.10,0),1.0,0.06,Color("#7ba773"),48)
	pitch.scale = Vector3(lot.x*0.35,1,lot.y*0.33)
	for i in range(28):
		var angle := i*TAU/28.0
		for row in range(3):
			var scale_value := 0.34 + row*0.032
			var at := Vector3(cos(angle)*lot.x*scale_value,1.16+row*0.13,sin(angle)*lot.y*scale_value)
			var seat := town.box(group,at,Vector3(0.26,0.12,0.47),Color("#a0b9bc") if i%2==0 else Color("#7b9c9e"))
			seat.rotation.y = -angle
		if i%3!=0:
			var canopy:=town.box(group,Vector3(cos(angle)*lot.x*0.43,1.70,sin(angle)*lot.y*0.41),Vector3(0.51,0.15,0.82),Color("#d7e1db"))
			canopy.rotation.y=-angle
	town.box(group,Vector3(0,1.15,0),Vector3(lot.x*0.36,0.025,lot.y*0.42),Color("#70aa6e"))
	var chalk := Color("#f8f3d9")
	if feature=="stadium":
		for end in [-1,0,1]:
			town.box(group,Vector3(0,1.17,end*lot.y*0.21),Vector3(lot.x*0.36,0.014,0.033),chalk)
			if end == 0: continue
			town.box(group,Vector3(end*lot.x*0.18,1.17,0),Vector3(0.033,0.014,lot.y*0.42),chalk)
			for side in [-1,1]:
				town.box(group,Vector3(side*0.26,1.30,end*lot.y*0.21),Vector3(0.04,0.26,0.04),chalk)
			town.box(group,Vector3(0,1.43,end*lot.y*0.21),Vector3(0.56,0.04,0.04),chalk)
	else:
		town.box(group,Vector3(0,1.2,0),Vector3(0.32,0.018,lot.y*0.38),Color("#d6b88b"))
		for end in [-1,1]:
			town.box(group,Vector3(0,1.214,end*lot.y*0.14),Vector3(0.43,0.012,0.036),chalk)
			town.box(group,Vector3(0,1.29,end*lot.y*0.17),Vector3(0.085,0.16,0.034),chalk)

func _river_office() -> void:
	var group := _parcel("WaterfrontStructure",Vector2(3.2,3.1),4.3,Vector2(5,-7))
	if not group: return
	_slab(group,Vector2(3.2,3.1))
	_block(group,Vector3.ZERO,Vector3(2.8,3.8,2.5),Color("#a6b6b2"),6)

func _transit(feature: String) -> void:
	var group := _parcel("TransitPlatform",Vector2(4.6,2.6),2.1,Vector2(4,3))
	if not group: return
	_slab(group,Vector2(4.6,2.6),Color("#c9c7b3"))
	for x in [-1.8,0.0,1.8]:
		town.box(group,Vector3(x,0.68,-0.50),Vector3(0.12,1.35,0.12),SLATE)
	town.box(group,Vector3(0,1.38,-0.12),Vector3(4.25,0.15,1.6),Color("#b55a48") if feature=="railmarket" else STEEL)
	for i in range(5):
		town.box(group,Vector3((i-2)*0.64,0.28,-0.23),Vector3(0.50,0.13,0.31),BRICK)
		town.box(group,Vector3((i-2)*0.64,0.47,0.54),Vector3(0.19,0.61,0.23),Traffic.PALETTE[i])
	if feature in ["doubletram","railstation"]:
		_block(group,Vector3(0,0.05,0.93),Vector3(3.9,0.75,0.47),Color("#8fa8a8"),1)

func _plaza(feature: String) -> void:
	var group := _parcel("CivicSquare",Vector2(4.3,4.3),0.82 if feature=="octagon" or feature=="arch" else 3.0)
	if not group: group = _parcel("CivicSquare",Vector2(3.0,3.0),2.5)
	if not group: return
	var lot: Vector2 = footprints.back().size
	_slab(group,lot,Color("#d6c9ae"))
	match feature:
		"arch":
			for x in [-1.0, 1.0]:
				town.box(group,Vector3(x,0.14,0),Vector3(0.44,0.24,2.5),HEDGE)
				for z in [-0.9,0,0.9]:
					town.box(group,Vector3(x,0.46,z),Vector3(0.38,0.84,0.38),Color("#809d73"))
		"market":
			for x in [-0.82,0.82]:
				for z in [-0.82,0.82]:
					town.box(group,Vector3(x,0.27,z),Vector3(1.30,0.44,1.30),BRICK)
					for side in [-1,1]:
						town.box(group,Vector3(x+side*0.58,0.85,z),Vector3(0.05,1.1,0.05),SLATE)
					town.box(group,Vector3(x,1.38,z),Vector3(1.4,0.10,1.4),Color("#dfb55d") if x>0 else Color("#82a59b"))
		_:
			town._cylinder(group,Vector3(0,0.14,0), minf(lot.x,lot.y)*0.36,0.23,Color("#99b77f"),8)
			for x in [-1,1]:
				town.box(group,Vector3(x,0.21,0.86),Vector3(0.70,0.12,0.30),BRICK)

func _hillside() -> void:
	var group := _parcel("TerracedHouses",Vector2(4.4,3.6),3.3,Vector2(5,-4))
	if not group: return
	_slab(group,Vector2(4.4,3.6))
	for i in range(3):
		var h := 0.45*i
		var x := (i-1)*1.35
		town.box(group,Vector3(x,h/2+0.08,0),Vector3(1.32,h+0.16,3.2),SANDSTONE)
		_block(group,Vector3(x,h+0.12,-0.23),Vector3(1.20,1.58,1.9),[BRICK,SANDSTONE,Color("#a9c3b5")][i],2)
		for step in range(4):
			town.box(group,Vector3(x,h*step/4.0,1.31-step*0.20),Vector3(0.5,0.13+h*step/2.0,0.21),Color("#c8c3ad"))

func _terminal(feature: String) -> void:
	var group := _parcel("TerminalHall",Vector2(5.2,3.5),2.65,Vector2(6,-4))
	if not group: group = _parcel("TerminalHall",Vector2(3.3,2.7),2.25)
	if not group: return
	var lot: Vector2 = footprints.back().size
	_slab(group,lot)
	_block(group,Vector3(0,0.07,-0.25),Vector3(lot.x-0.45,1.46,lot.y-0.9),Color("#9db7b7"),2)
	for i in range(3):
		var x := (i-1)*lot.x/3
		town.box(group,Vector3(x,1.18,lot.y/2-0.18),Vector3(0.16,2.24,0.16),STEEL)
	town.box(group,Vector3(0,2.28,0),Vector3(lot.x-0.1,0.18,lot.y-0.1),STEEL)
	if feature=="ferry":
		town.box(group,Vector3(0,0.15,lot.y/2-0.27),Vector3(lot.x-0.25,0.13,0.35),Color("#e3aa60"))

func _palms() -> void:
	var group := _parcel("PalmCrescent",Vector2(4.4,4.4),2.1)
	if not group: return
	_slab(group,Vector2(4.4,4.4),SANDSTONE)
	for i in range(5):
		var a := -PI/2+i*PI/4
		var at := Vector3(cos(a)*1.4,0.09,sin(a)*1.4)
		town.box(group,at,Vector3(0.68,0.18,1.36),Color("#e8d1ad")).rotation.y = -a
		town.box(group,at+Vector3.UP*0.60,Vector3(0.10,1.2,0.10),Color("#9e815b"))
		for n in range(5):
			var angle := n*TAU/5
			town.box(group,at+Vector3(cos(angle)*0.25,1.28,sin(angle)*0.25),Vector3(0.65,0.10,0.23),HEDGE).rotation.y = -angle

func _waterhole() -> void:
	var group := _parcel("Waterhole",Vector2(4.8,3.6),0.5,Vector2(5,-3))
	if not group: return
	town._cylinder(group,Vector3(0,0.07,0),1.32,0.10,Color("#7faeb2")).scale.x = 1.53
	for i in range(5):
		town.box(group,Vector3(-1.4+i*0.67,0.19,1.22),Vector3(0.38,0.3,0.31),Color("#b5a18c"))

func _beam(group: Node3D, a: Vector3, b: Vector3, width: float, tint: Color) -> void:
	var beam := town.box(group,(a+b)/2,Vector3(width,width,a.distance_to(b)),tint)
	beam.look_at(group.to_global(b),Vector3.UP if absf((b-a).normalized().y)<0.99 else Vector3.RIGHT)

func _engineering(feature: String) -> void:
	var group := _parcel("EngineeredLandmark",Vector2(4.5,3.5),3.1)
	if not group: group = _parcel("EngineeredLandmark",Vector2(3.1,2.8),2.5)
	if not group: return
	var lot: Vector2 = footprints.back().size
	_slab(group,lot,Color("#b8c2af"))
	match feature:
		"gondola":
			for x in [-lot.x*0.38,lot.x*0.38]:
				town.box(group,Vector3(x,1.28,0),Vector3(0.17,2.56,0.17),SLATE)
				town.box(group,Vector3(x,2.55,0),Vector3(0.25,0.12,0.7),STEEL)
			_beam(group,Vector3(-lot.x*0.38,2.55,0.25),Vector3(lot.x*0.38,2.55,0.25),0.035,SLATE)
			for x in [-0.65,0.65]:
				town.box(group,Vector3(x,2.0,0.25),Vector3(0.61,0.65,0.68),Color("#79a68b"))
				glass(group,Vector3(x,2.1,0.60),Vector3(0.5,0.32,0.025))
		"magic":
			for i in range(5):
				var a := i*TAU/5
				town._cylinder(group,Vector3(cos(a)*1.0,0.15,sin(a)*1.0),0.31,0.23,LAWN,16)
			town._cylinder(group,Vector3(0,0.16,0),0.53,0.24,STEEL)

func frontage_height(kind: String, at: Vector3, row: int, variant: int) -> float:
	var feature: String = board.tour.feature
	if feature in GABLES or feature in TILED or feature in BALCONIES:
		return 2.32+0.35*posmod(variant+board.level,4)
	if feature in TOWERS:
		return 3.35+posmod(variant*3+board.level,5)*0.89+row*0.52
	if feature in ["shibuya","times","monorail","doubletram","river","viaduct","highpark","airport","palm","cable","rio","harbour"]:
		# The buildings behind the board can rise above the frame. Low
		# foreground blocks keep cars visible. The parent checks sightlines.
		return (4.8 + float((variant * 7 + board.level) % 6) * 0.72 + row*0.65)
	if feature in ["eixample","arch","obelisk","tram","bica","arches","hotel","lombard","octagon","market","streetcar","cycle","gondola","terminal","railmarket"]:
		return 2.45 + float(variant % 3) * 0.30
	return super.frontage_height(kind, at, row, variant)

func frontage_fallback_height(kind: String, height: float) -> float:
	if height > 3.7: return 2.65
	if height > 2.3: return 1.95
	return super.frontage_fallback_height(kind, height)

func _local_color(tint: Color, variant: int) -> Color:
	if not board.tour.has("colors"): return tint
	match board.tour.feature:
		"BlueVillage","GrandMosque": return Color("#f9efdc").lerp(Color("#98bdd8"),0.08*(variant%4))
		"CanalRow": return [Color("#784437"),Color("#874b3c"),Color("#564743"),Color("#b66745")][variant%4]
		"Nyhavn","StLouis","ClockGate","Capitolio","Hallgrim":
			return [Color("#d0594b"),Color("#f0b74b"),Color("#63a6aa"),Color("#f4d2a2"),Color("#e09683")][variant%5]
		"YasakaPagoda": return [Color("#ad795a"),Color("#e4cead"),Color("#936046")][variant%3]
		"WonderHouse","Treasury","LuxorPylons": return Color("#d9bc8d").lightened((variant%4)*0.08)
	return tint.lerp(Color(board.tour.colors[variant%2]),0.35 if board.tour.feature in TOWERS else 0.61)

func _gabled_row(group: Node3D, base: Vector3, width: float, depth: float, h: float, variant: int) -> void:
	var n := 3 if width>3 else 2
	for i in n:
		var w := width/n
		var x := w*(i+0.5)-width/2
		var tint := _local_color(BRICK,variant+i)
		town.box(group,base+Vector3(x,h/2,depth/2+0.06),Vector3(w-0.03,h,0.12),tint)
		for j in 3:
			town.box(group,base+Vector3(x,h+0.047+j*0.095,depth/2+0.05),Vector3(w*(0.88-j*0.24),0.10,0.17),tint)
		for j in maxi(1,floori(h/0.63)):
			for side in [-1,1]:
				glass(group,base+Vector3(x+side*w*0.21,0.42+j*0.63,depth/2+0.13),Vector3(w*0.21,0.38,0.03))

func frontage_lot(group: Node3D, size: Vector2, kind: String, height: float, variant: int) -> void:
	var feature: String = board.tour.feature
	var modern: bool = feature in TOWERS or feature=="CanalLocks" or feature in ["towerbridge","smart","ferry","brt","shibuya","times","monorail","doubletram","river","viaduct","highpark","airport","palm","cable","rio","harbour","terminals","railstation"]
	var historic: bool = (board.tour.has("walk") and not modern) or feature in ["eixample","arch","obelisk","tram","bica","arches","hotel","lombard","octagon","streetcar","cycle","gondola","market","railmarket"]
	if not modern and not historic:
		super.frontage_lot(group,size,kind,height,variant)
		return
	_slab(group,size,Color("#c6c4b2"))
	var base := Vector3(0,0.06,-0.22)
	var width := size.x-0.24
	var depth := size.y-0.86
	# Step party walls and roof heights without exceeding the reserved view.
	var h := height-0.36-minf(height*0.19,0.76)*float((variant*3+board.level)%5)/4.0
	var tint: Color
	var roof: Color
	match feature:
		"towerbridge": tint = [Color("#ac6950"),Color("#95574b"),Color("#d0b895")][variant%3]
		"smart": tint = [Color("#84abb3"),Color("#81b0aa"),Color("#c2cdc0")][variant%3]
		"ferry": tint = [Color("#926957"),Color("#60949f"),Color("#bac5be")][variant%3]
		"brt": tint = [Color("#c57543"),Color("#e2b757"),Color("#c5a385")][variant%3]
		"cable":
			tint = [Color("#b7684e"),Color("#7a9dae"),Color("#6a9196")][variant%3] if board.level==34 else [Color("#cb9259"),Color("#ebc892"),Color("#dea38c")][variant%3]
		"viaduct": tint = [Color("#cb985f"),Color("#dfbc8a"),Color("#b98864")][variant%3]
		"highpark": tint = [Color("#ecad84"),Color("#93c7ac"),Color("#e1ceaa")][variant%3]
		"airport": tint = [Color("#6e9da3"),Color("#89bcb6"),Color("#bbd2cf")][variant%3]
		"terminals": tint = [Color("#ac8666"),Color("#d0ac7a"),Color("#b3836e")][variant%3]
		"rio": tint = [Color("#f1dfc1"),Color("#c2d3cb"),Color("#e7c2a6")][variant%3]
		"shibuya","doubletram","monorail": tint = [Color("#b5c5c6"),Color("#d3d1bc"),Color("#8da7ae")][variant%3]
		"times","river": tint = [Color("#aababc"),Color("#bda68e"),Color("#87a7ab")][variant%3]
		"eixample","obelisk","arch": tint = [Color("#d5b28d"),Color("#e0c9a3"),Color("#c69c7f")][variant%3]
		"bica","arches","hotel": tint = [Color("#e4c47d"),Color("#9cbeb3"),Color("#df9b78"),Color("#e5d5ba")][variant%4]
		"gondola": tint = [Color("#bd7759"),Color("#a96e55"),Color("#c09277")][variant%3]
		"market","railmarket": tint = [Color("#bd8b65"),Color("#dfc2a0"),Color("#c9a278")][variant%3]
		"tram","octagon","streetcar": tint = [Color("#bd8e69"),Color("#b27a63"),Color("#d4c2a6")][variant%3]
		_: tint = [Color("#c8c9b8"),Color("#b5c9cc"),Color("#a9b7ad")][variant%3]
	tint = _local_color(tint,variant)
	roof = tint.darkened(0.26)
	if feature in ["market","viaduct","brt","terminals"]:
		roof = tint.lightened(0.05)
	elif feature in ["doubletram","monorail","river","shibuya"]:
		roof = Color("#506575")
	if board.level in [21,29,30,31,39,56]:
		tint = tint.lerp([Color("#e26c58"),Color("#ffc558"),Color("#429fa7"),Color("#ea947a")][variant%4],0.46)
	var floors := maxi(1,roundi(h/0.61))
	var setback := modern and h>=1.45 and (feature in TOWERS or variant%3!=1)
	if setback:
		_terrace_block(group,base,width,depth,h,tint,variant)
	else:
		_block(group,base,Vector3(width,h,depth),tint,floors)
	if modern and not setback:
		if feature in ["rio","monorail","doubletram","highpark","viaduct","BayKarsts","Costanera"]:
			for f in range(floors):
				town.box(group,base+Vector3(0,(f+0.80)*h/floors,depth/2+0.10),Vector3(width-0.10,0.08,0.22),STEEL)
		elif feature in ["shibuya","times"]:
			for f in range(mini(floors,5)):
				var sign: Color = [Color("#d97668"),Color("#79abae"),Color("#e2b960"),Color("#748baf")][(f+variant)%4]
				town.box(group,base+Vector3(width*0.18,(f+0.48)*h/floors,depth/2+0.04),Vector3(width*0.48,0.32,0.04),sign).set_meta("weather_surface",TownConditions.Surface.DISPLAY)
				town.box(group,base+Vector3(width*0.18,(f+0.48)*h/floors,depth/2+0.07),Vector3(width*0.20,0.08,0.015),Color("#fff0c6")).set_meta("weather_surface",TownConditions.Surface.DISPLAY)
		else:
			for f in range(floors):
				glass(group,base+Vector3(0,(f+0.53)*h/floors,depth/2+0.03),Vector3(width-0.32,0.34,0.025))
		if feature in ["shibuya","times","doubletram","VegasSphere","PalaceGate"]:
			var sign_color: Color = [Color("#d13a53"),Color("#328eb0"),Color("#ed9e37")][variant%3]
			for side in [-1,1]:
				town.box(group,base+Vector3(side*(width/2+0.043),h*0.58,0),Vector3(0.066,h*0.54,depth*0.8),sign_color).set_meta("weather_surface",TownConditions.Surface.DISPLAY)
				for j in range(3):
					town.box(group,base+Vector3(side*(width/2+0.081),h*(0.46+j*0.12),0),Vector3(0.02,h*0.055,depth*(0.52-j*0.12)),Color("#ffebba")).set_meta("weather_surface",TownConditions.Surface.DISPLAY)
		if feature in ["towerbridge","times","river","smart","doubletram","shibuya","airport","railstation","cable"]:
			# Recessed plant, rooftop terraces and signs break up continuous slabs.
			var rim: Color = [SLATE,STEEL,Color("#435867")][variant%3]
			town.box(group,base+Vector3(0,h+0.13,0),Vector3(width*0.91,0.065,depth*0.91),rim)
			for x in [-0.33,0.33]:
				town.box(group,base+Vector3(width*x,h+0.207,0),Vector3(0.26,0.10,depth*0.54),STEEL)
		if height>4.0:
			town.box(group,base+Vector3(0,h+0.15,0),Vector3(width*0.50,0.22,depth*0.56),roof)
	elif not modern:
		if feature in BALCONIES or feature in ["eixample","arch","obelisk","bica","hotel","lombard"]:
			for f in range(1,floors):
				for x in [-width*0.25,width*0.25]:
					town.box(group,base+Vector3(x,f*h/floors,depth/2+0.095),Vector3(width*0.35,0.07,0.22),Color("#c8c6b5"))
					town.box(group,base+Vector3(x,f*h/floors+0.12,depth/2+0.18),Vector3(width*0.34,0.14,0.025),Color("#536e6a"))
		if feature in TILED or feature in ["bica","arches","hotel","eixample","lombard"]:
			var clay: Color = [Color("#aa5235"),Color("#995043"),Color("#c0714c"),Color("#ce8861")][posmod(variant+roundi(group.position.x+group.position.z),4)]
			if feature=="YasakaPagoda": clay=Color("#464557")
			for side in [-1,1]:
				var roof_panel := town.box(group,base+Vector3(0,h+0.16,side*depth*0.25),Vector3(width+0.08,0.07,depth*0.53),clay)
				roof_panel.set_meta("weather_surface",TownConditions.Surface.TERRACOTTA)
				roof_panel.rotation.x=side*0.27
		elif feature in GABLES:
			_gabled_row(group,base,width,depth,h,variant)
		elif feature=="arch":
			town.box(group,base+Vector3(0,h+0.15,0),Vector3(width*0.92,0.22,depth*0.82),Color("#485c71"))
			for side in [-1,1]:
				town.box(group,base+Vector3(side*width*0.36,h+0.23,0),Vector3(0.18,0.24,0.3),BRICK)
		elif feature=="market":
			# Riad roofs surround an inset court with a pool or a pergola.
			town.box(group,base+Vector3(0,h+0.11,0),Vector3(width*0.54,0.06,depth*0.68),Color("#684e42"))
			var pool := Color("#33abac") if variant%2 else HEDGE
			town.box(group,base+Vector3(0,h+0.15,0),Vector3(width*0.33,0.04,depth*0.39),pool)
			if variant%3!=0:
				for i in 4:
					town.box(group,base+Vector3(width*(0.09*i-0.23),h+0.24,0),Vector3(width*0.056,0.085,depth*0.69),Color("#edc290"))
		if feature=="market" or feature=="railmarket":
			for i in range(7):
				var cloth: Color = Color("#f1dbac") if i%2==0 else Color("#b96d57")
				town.box(group,base+Vector3((i-3)*width/7,0.79,depth/2+0.11),Vector3(width/7+0.015,0.10,0.29),cloth)
	var roof_style := posmod(variant+roundi(group.position.x*2.0-group.position.z*3.0),11)
	if not setback:
		_roofline(group,feature,base+Vector3.UP*(h+0.13),width,depth,roof_style)
	# Keep a clear door and a canopy over the end of the sidewalk.
	if width > 2.0 and variant%3 != 1 and height > 1.2:
		var corner := Vector3(-width*0.4,0.05,size.y/2-0.27)
		town.box(group,corner+Vector3.UP*0.09,Vector3(0.51,0.18,0.49),SANDSTONE)
		town.box(group,corner+Vector3.UP*0.43,Vector3(0.10,0.77,0.10),Color("#875c42"))
		var leaf := Color("#e9ae39") if feature=="shibuya" else Color("#4e9c64")
		town._ellipsoid(group,corner+Vector3.UP*0.81,Vector3(0.61,0.65,0.56),leaf)
		town._ellipsoid(group,corner+Vector3(0.10,1,0),Vector3(0.38,0.32,0.37),leaf.lightened(0.21))
	# Varied storefront bays and entrances have actual paving and people.
	for i in range(maxi(1,floori(width/1.3))):
		var count := maxi(1,floori(width/1.3))
		var x := (i+0.5)*width/count-width/2
		town.box(group,base+Vector3(x,0.32,depth/2+0.025),Vector3(0.42,0.58,0.035),Color("#597477"))
		if i%2==0:
			town.box(group,base+Vector3(x,0.80,depth/2+0.10),Vector3(0.68,0.10,0.20),roof)
	if variant%2==0:
		person(town,group,Vector3(width*0.2,0.06,size.y/2-0.15),Traffic.PALETTE[variant%Traffic.PALETTE.size()])
	access_links.append({"id":str(group.name),"door":group.to_global(base+Vector3(0,-0.06,depth/2)),"end":group.to_global(Vector3(0,0,size.y/2))})

## Local landmarks use real district features and their own compositions.
## These are placed before frontage so their grounds stay connected.
func _destination_details(feature: String) -> void:
	match feature:
		"shibuya": _station_facade("ShibuyaStation",Color("#c6d0cc"),Color("#597e79"),false)
		"streetcar": _station_facade("QueenStreetArcade",Color("#b97e64"),Color("#5e8f83"),false)
		"railstation": _station_facade("ElevatedRailEntrance",Color("#c5b69f"),STEEL,false)
		"brt": _station_facade("PetersenStation",Color("#bdbca8"),Color("#5a9c97"),false)
		"ferry": _station_facade("ColmanDock",Color("#9fc1c0"),Color("#456d7c"),false)
		"airport": _station_facade("ChangiArrival",Color("#c1d6d1"),Color("#6299a3"),false)
		"river", "times", "monorail", "doubletram", "viaduct", "highpark":
			_skyline(feature)
		"stadium", "oval": _spectator_plaza(feature)
		"octagon": _station_facade("DunedinCivicHall",Color("#bdb69b"),Color("#667c80"),true)
		"obelisk": _station_facade("MetrobusCanopy",Color("#c7c9b6"),Color("#a98168"),false)
		"eixample": _balcony_corners()
		"arch": _station_facade("ParisMansard",Color("#dbcfb5"),Color("#6d7c83"),false)
		"market": _market_court(false)
		"railmarket": _market_court(true)
		"bica": _station_facade("AzulejoHouses",Color("#e4d3aa"),Color("#9daeb6"),false)
		"lombard": _flower_terraces()
		"hotel": _station_facade("FairmontTerrace",Color("#e4d8c1"),Color("#76939b"),false)
		"arches": _masonry_arches()
		"gondola": _hillside_neighborhood()
		"palm": _seafront_villas()
		"towerbridge": _bridge_houses()
		"skerries", "stacks": _coastal_rocks(feature)
		"desert": _desert_lookout()
		"cedars", "wildbridge", "tunnel", "pass": _mountain_edge(feature)
		"safari": _safari_camp()
		"cycle": _cycle_plaza()
		"aqueduct": _water_trough()
		"diamond": _freeway_edge()
		"smart": _retention_pond()
		"terminals": _station_facade("OshodiSkywalk",Color("#c6c8ba"),Color("#669b9c"),false)
		"magic": _stadium("oval")

func _station_facade(role: String, facade: Color, roof: Color, dome: bool) -> void:
	var group := _parcel(role,Vector2(6.2,3.3),3.4 if dome else 2.5,Vector2(4.7,-4.3))
	if not group: group = _parcel(role,Vector2(4.2,2.6),3.1 if dome else 2.2)
	if not group: return
	var lot: Vector2 = footprints.back().size
	_slab(group,lot)
	var w := lot.x-0.35
	var d := lot.y-0.66
	_block(group,Vector3(0,0.07,-0.18),Vector3(w,1.48,d),facade,2)
	for i in range(maxi(3,floori(w/0.67))):
		var count := maxi(3,floori(w/0.67))
		var x := (i+0.5)*w/count-w/2
		town.box(group,Vector3(x,0.51,d/2-0.13),Vector3(0.36,0.83,0.05),Color("#638181"))
		town.box(group,Vector3(x,0.95,d/2-0.11),Vector3(0.46,0.12,0.08),facade.lightened(0.19))
	town.box(group,Vector3(0,1.61,-0.18),Vector3(w+0.07,0.12,d+0.17),roof)
	if dome:
		town.box(group,Vector3(0,1.92,0.19),Vector3(1.12,0.74,1.17),facade)
		for i in range(5):
			var radius := 0.61-i*0.094
			town._cylinder(group,Vector3(0,2.31+i*0.13,0.19),radius,0.16,roof,12)
		town._cylinder(group,Vector3(0,3.02,0.19),0.07,0.20,roof,8)
		var clock := town._cylinder(group,Vector3(0,2.02,0.802),0.24,0.055,Color("#f6edcd"),24)
		clock.rotation.x=PI/2
		town.box(group,Vector3(0,2.05,0.84),Vector3(0.025,0.19,0.025),SLATE)
	else:
		town.box(group,Vector3(0,1.75,lot.y/2-0.17),Vector3(w,0.18,0.3),roof)
		for side in [-1,1]:
			town.box(group,Vector3(side*(w/2-0.1),0.86,lot.y/2-0.17),Vector3(0.15,1.72,0.15),STEEL)
	if role in ["ShibuyaStation","ColmanDock","ChangiArrival","PetersenStation","OshodiSkywalk"]:
		var name: String = {"ShibuyaStation":"SHIBUYA","ColmanDock":"COLMAN DOCK","ChangiArrival":"CHANGI","PetersenStation":"PETERSEN","OshodiSkywalk":"OSHODI"}[role]
		town._roof_sign(group,Vector3(0,1.70,lot.y/2-0.48),name,Color("#314d56"),0.011 if w>4.0 else 0.008)
	for i in range(4):
		person(town,group,Vector3((i-1.5)*w/4,0.06,lot.y/2-0.16),Traffic.PALETTE[(i+board.level)%6])

func _skyline(feature: String) -> void:
	# Real floor heights set the skyline apart from the residential kit.
	# A cluster stretches beyond the camera, with low bases and differing roofs.
	for i in range(4):
		var height := 6.5+float(i%3)*1.4
		var tint: Color = [Color("#809fa6"),Color("#b3b7a7"),Color("#7e939e"),Color("#d1c6ac")][i]
		var group := _parcel("SkylineTower",Vector2(3.2,3.1),height,Vector2(5+i*3,-8-i*1.25))
		if not group: group = _parcel("SkylineTower",Vector2(2.7,2.7),4.8)
		if not group: continue
		var lot: Vector2 = footprints.back().size
		height = float(footprints.back().height)-0.34
		_slab(group,lot)
		_block(group,Vector3(0,0.06,0),Vector3(lot.x-0.28,0.91,lot.y-0.28),tint.darkened(0.18),1)
		var breadth := lot-Vector2(0.58,0.58)
		town._tower_section(group,0.97,height-1.46,breadth,tint,Color("#628a93"),i%2==0)
		var top := height-0.49
		if feature=="river" and i==0:
			town._tower_section(group,top,0.41,breadth*0.54,tint,Color("#628a93"),false)
			for side in [-1,1]:
				town.box(group,Vector3(side*0.28,top+0.38,0),Vector3(0.055,0.60,0.055),SLATE)
		else:
			town.box(group,Vector3(0,top+0.13,0),Vector3(breadth.x*0.65,0.22,breadth.y*0.7),SLATE)

func _balcony_corners() -> void:
	for i in range(3):
		var group := _parcel("ChamferedCorner",Vector2(3.5,3.5),2.9,Vector2(i*5-5,-7.5))
		if not group: continue
		_slab(group,Vector2(3.5,3.5))
		_block(group,Vector3(0,0.06,0),Vector3(2.95,2.3,2.95),[SANDSTONE,BRICK,Color("#dfcbb0")][i],4)
		for floor in range(1,4):
			for side in [-1,1]:
				town.box(group,Vector3(0,floor*0.55,side*1.58),Vector3(2.6,0.075,0.25),STEEL)
		town.box(group,Vector3(0,2.46,0),Vector3(2.95,0.18,2.95),Color("#a36e57"))

func _spectator_plaza(feature: String) -> void:
	var group := _parcel("SpectatorForecourt",Vector2(4.0,3.0),0.75,Vector2(5,5))
	if not group: return
	_slab(group,Vector2(4.0,3.0))
	for i in range(12):
		var x := (i%4-1.5)*0.60
		var z := (i/4-1.0)*0.62
		person(town,group,Vector3(x,0.06,z),Traffic.PALETTE[(i+board.level)%6])
	for side in [-1,1]:
		town.box(group,Vector3(side*1.57,0.22,0),Vector3(0.25,0.35,2.2),Color("#90a580"))
	if feature=="stadium":
		var at := board.centers[board.roundabout]
		for side in [-1,1]:
			town.box(town,Vector3(at.x+side*1.48,at.y/2-0.12,at.z),Vector3(0.35,at.y-0.2,0.58),Color("#b6b7aa"))

func _market_court(rail: bool) -> void:
	var group := _parcel("MarketStalls",Vector2(5,3.2),1.55,Vector2(-5,2))
	if not group: return
	_slab(group,Vector2(5,3.2),Color("#ccb38d"))
	for i in range(5):
		var x := (i-2)*0.87
		var z := -0.62
		town.box(group,Vector3(x,0.29,z),Vector3(0.76,0.54,0.78),BRICK)
		for j in range(4):
			town.box(group,Vector3(x+(j%2-0.5)*0.29,0.63,z+(j/2-0.5)*0.27),Vector3(0.20,0.21,0.20),[Color("#dd9455"),Color("#91aa67"),Color("#d96c4e"),SANDSTONE][j])
		for side in [-1,1]:
			town.box(group,Vector3(x+side*0.32,0.76,z),Vector3(0.045,1.45,0.045),SLATE)
		var fabric: Color = Color("#bf765a") if i%2==0 else Color("#e5c687")
		town.box(group,Vector3(x,1.29,z),Vector3(0.84,0.09,1.1),fabric)
		person(town,group,Vector3(x,0.06,0.65),Traffic.PALETTE[i])
	if rail:
		town.box(group,Vector3(0,0.07,1.35),Vector3(4.8,0.08,0.17),SLATE)

func _flower_terraces() -> void:
	var group := _parcel("LombardGardens",Vector2(4.7,3.4),1.25,Vector2(4,-1))
	if not group: return
	_slab(group,Vector2(4.7,3.4),Color("#c8b596"))
	for i in range(4):
		var z := -1.2+i*0.8
		var h := 0.16+i*0.20
		town.box(group,Vector3(0,h/2,z),Vector3(4.4,h,0.72),Color("#a8b58a"))
		town.box(group,Vector3(0,h+0.07,z),Vector3(4.1,0.13,0.42),HEDGE)
		for j in range(8):
			town.box(group,Vector3((j-3.5)*0.45,h+0.16,z),Vector3(0.20,0.11,0.20),Color("#df9b69") if (i+j)%2==0 else Color("#eacb75"))

func _masonry_arches() -> void:
	var group := _parcel("GuanajuatoStoneArcade",Vector2(4.9,2.9),2.15)
	if not group: return
	_slab(group,Vector2(4.9,2.9))
	for i in range(5):
		var x := (i-2)*1.02
		town.box(group,Vector3(x,0.79,0),Vector3(0.32,1.58,0.88),SANDSTONE)
	town.box(group,Vector3(0,1.72,0),Vector3(4.6,0.28,0.9),SANDSTONE)
	for i in range(4):
		var x := (i-1.5)*1.02
		for step in range(5):
			var angle := step*PI/4
			var block := town.box(group,Vector3(x+cos(angle)*0.35,1.30+sin(angle)*0.35,0),Vector3(0.24,0.28,0.88),SANDSTONE.lightened(0.05))
			block.rotation.z=angle-PI/2

func _hillside_neighborhood() -> void:
	var group := _parcel("LaPazTerrace",Vector2(5.1,3.8),2.9)
	if not group: return
	_slab(group,Vector2(5.1,3.8),SANDSTONE)
	for row in range(2):
		for i in range(4):
			var h := 0.18+row*0.62
			var x := (i-1.5)*1.17
			var z := -0.88+row*1.63
			town.box(group,Vector3(x,h/2,z),Vector3(1.12,h,1.3),SANDSTONE)
			_block(group,Vector3(x,h,z),Vector3(1.06,1.18,1.25),[BRICK,Color("#9f6954"),Color("#b98768")][i%3],2)

func _seafront_villas() -> void:
	var group := _parcel("PalmVillaPlots",Vector2(5.3,3.6),1.65)
	if not group: return
	_slab(group,Vector2(5.3,3.6),SANDSTONE)
	for i in range(3):
		var x := (i-1)*1.64
		_block(group,Vector3(x,0.06,-0.64),Vector3(1.42,1.25,1.52),Color("#e6d2ae"),2)
		town.box(group,Vector3(x,0.10,0.88),Vector3(1.15,0.13,1.03),Color("#c5b797"))
		town.box(group,Vector3(x,0.17,0.88),Vector3(0.88,0.035,0.77),WATER)

func _bridge_houses() -> void:
	for i in range(2):
		var group := _parcel("BridgeKeeper",Vector2(2.4,2.2),2.65,Vector2(3.4,-3.8+i*7.6))
		if not group: continue
		_slab(group,Vector2(2.4,2.2))
		_block(group,Vector3.ZERO,Vector3(1.8,1.9,1.6),Color("#c8c5ad"),3)
		for x in [-0.72,0.72]:
			town.box(group,Vector3(x,2.16,0),Vector3(0.40,0.42,0.60),SLATE)

func _coastal_rocks(feature: String) -> void:
	# Natural forms gather along the actual shoreline, outside the lots.
	var z := float(board.tour.water) - 2.4 if board.tour.water != null else -10.5
	for i in range(5):
		var x := (i-2)*3.7
		var h := 1.5+float((i*7)%4)*0.75
		if feature=="stacks" and board.tour.water!=null:
			var base := Vector3(x,-0.28,z+sin(i*2.2)*1.64)
			for layer in range(5):
				var tint := Color("#bf8954").lightened(0.065*layer)
				var stratum := town._cylinder(town,base+Vector3(0.06*layer,(layer+0.5)*h/5,0),0.99-0.10*layer,h/5+0.02,tint,7)
				stratum.scale.z = 0.79+sin(i*1.9)*0.27
			for j in range(6):
				var a := j*TAU/6
				town.box(town,base+Vector3(1.24*cos(a),0.06,1.08*sin(a)),Vector3(0.12,0.04,0.63),Color("#c2e7df")).rotation.y = -a
		else:
			var group := _parcel("RockOutcrop",Vector2(2.8,2.4),h,Vector2(x,z))
			if group:
				_faceted_rock(group,2.7,2.2,h*0.84,Color("#7c8785"),i)

func _desert_lookout() -> void:
	var group := _parcel("ObservationTower",Vector2(3.4,2.8),3.4,Vector2(3,0))
	if not group: return
	_slab(group,Vector2(3.4,2.8),Color("#c8b18c"))
	town._shadow(group,Vector3(0.42,0.06,0.39),Vector2(2.7,2.38))
	for x in [-0.77,0.77]:
		for z in [-0.65,0.65]:
			town.box(group,Vector3(x,1.43,z),Vector3(0.13,2.86,0.13),SLATE)
	town.box(group,Vector3(0,2.69,0),Vector3(1.95,0.15,1.65),STEEL)
	for side in [-1,1]:
		town.box(group,Vector3(0,2.95,side*0.75),Vector3(1.93,0.42,0.06),STEEL)
		person(town,group,Vector3(side*0.40,2.78,0),Traffic.PALETTE[4])

func _faceted_rock(group: Node3D, width: float, depth: float, height: float, tint: Color, variant: int) -> void:
	var rings: Array[PackedVector3Array] = []
	for layer in range(4):
		var radius: float = [0.98,0.85,0.54,0.22][layer]
		var ring := PackedVector3Array()
		for i in range(8):
			var angle := i*TAU/8.0
			var irregular := 0.83+0.14*sin(i*2.9+variant*1.7+layer)
			ring.append(Vector3(cos(angle)*width*0.5*radius*irregular+layer*0.035,height*layer/3.0,sin(angle)*depth*0.5*radius*irregular-layer*0.05))
		rings.append(ring)
	for layer in range(3):
		for i in range(8):
			var next := (i+1)%8
			var surface := SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			town._triangle(surface,rings[layer][i],rings[layer+1][next],rings[layer+1][i])
			town._triangle(surface,rings[layer][i],rings[layer][next],rings[layer+1][next])
			town._mesh(group,Vector3.ZERO,surface.commit(),town._material(tint.lightened(0.05*(i%3)-0.03*layer)))
	var top := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(8):
		town._triangle(top,rings[3][i],rings[3][(i+1)%8],Vector3(0.11,height,-0.15))
	town._mesh(group,Vector3.ZERO,top.commit(),town._material(tint.lightened(0.14)))

func _mountain_edge(feature: String) -> void:
	for i in range(5):
		var height := 3.4+float(i%3)*0.9
		var group := _parcel("MountainShelf",Vector2(5.5,4.4),height,Vector2(7+i*2.5,-6-i))
		if not group: group = _parcel("MountainShelf",Vector2(3.8,3.2),2.2+float(i%2))
		if not group: continue
		var lot: Vector2 = footprints.back().size
		height = float(footprints.back().height)
		_faceted_rock(group,lot.x,lot.y,height-0.13,Color("#8f9f98") if feature!="pass" else Color("#ac9c7d"),i)

func _safari_camp() -> void:
	var group := _parcel("SafariLodge",Vector2(4.4,3.4),1.8)
	if not group: return
	_slab(group,Vector2(4.4,3.4),Color("#c9b48e"))
	for x in [-1.25,1.25]:
		town.box(group,Vector3(x,0.48,-0.15),Vector3(1.65,0.92,1.52),SANDSTONE)
		town._cylinder(group,Vector3(x,1.25,-0.15),0.92,0.48,Color("#a38e62"),8)
	town.box(group,Vector3(0,0.25,0.8),Vector3(0.76,0.4,0.67),Color("#768f6a"))

func _cycle_plaza() -> void:
	var group := _parcel("SundayCycleway",Vector2(4.7,3.2),0.8)
	if not group: return
	_slab(group,Vector2(4.7,3.2),Color("#a1b8a3"))
	town.box(group,Vector3(0,0.05,0),Vector3(4.6,0.04,1.25),Color("#a95d51"))
	for i in range(5):
		var x := (i-2)*0.78
		for side in [-1,1]:
			var wheel := town._cylinder(group,Vector3(x+side*0.21,0.17,0),0.13,0.05,SLATE,12)
			wheel.rotation.x=PI/2
		town.box(group,Vector3(x,0.28,0),Vector3(0.45,0.055,0.06),Traffic.PALETTE[i])
		person(town,group,Vector3(x,0.25,0),Traffic.PALETTE[i])

func _water_trough() -> void:
	var group := _parcel("VeluwemeerMarina",Vector2(5.2,3.2),0.9)
	if not group: return
	_slab(group,Vector2(5.2,3.2),STEEL)
	town.box(group,Vector3(0,0.09,0),Vector3(4.8,0.08,2.6),WATER)
	for z in [-1.45,1.45]:
		town.box(group,Vector3(0,0.18,z),Vector3(5.0,0.25,0.13),Color("#bd7856"))
	for x in [-1.6,0.1,1.8]:
		town.box(group,Vector3(x,0.24,0),Vector3(0.87,0.20,0.36),Color("#eee5cb"))
		town.box(group,Vector3(x,0.58,0),Vector3(0.04,0.66,0.04),SLATE)

func _freeway_edge() -> void:
	var group := _parcel("FreewayServiceArea",Vector2(4.9,3.2),1.3)
	if not group: return
	_slab(group,Vector2(4.9,3.2),Color("#a0aaa4"))
	for i in range(5):
		town.box(group,Vector3((i-2)*0.86,0.06,-0.02),Vector3(0.70,0.035,1.6),Color("#c4c5b8"))
		if i%2==0:
			town.box(group,Vector3((i-2)*0.86,0.29,0),Vector3(0.56,0.46,1.18),Traffic.PALETTE[i])

func _retention_pond() -> void:
	var group := _parcel("StormwaterBasin",Vector2(4.8,3.3),0.6)
	if not group: return
	_slab(group,Vector2(4.8,3.3),Color("#b2b6a3"))
	town.box(group,Vector3(0,0.08,0),Vector3(4.3,0.08,2.7),WATER)
	for side in [-1,1]:
		town.box(group,Vector3(side*2.18,0.18,0),Vector3(0.18,0.32,2.8),SLATE)
		town.box(group,Vector3(0,0.18,side*1.45),Vector3(4.5,0.32,0.18),SLATE)

# Ground forms continue through the edge of the board. Keep the road-facing
# terraces low even where there is no room for a full-height group.
func planting_lot(group: Node3D, size: Vector2, kind: String, variant: int) -> void:
	var feature: String = board.tour.feature
	var h: float = footprints.back().height
	if feature in ["Horseshoe","GreatWall","Moai","TajMahal","Capitol"]:
		# Continue the lawns and formal avenues past the monument. Give the
		# rim and island irregular planting instead of rectangular planters.
		var formal := feature in ["TajMahal","Capitol"]
		if formal:
			town.box(group,Vector3(0,0.04,0),Vector3(size.x,0.05,0.46),SANDSTONE)
			for side in [-1,1]:
				town.box(group,Vector3(0,0.12,side*0.56),Vector3(size.x-0.18,0.19,0.44),town.tree_colors[0])
		for j in 2:
			var x := (j-0.5)*size.x*0.49
			var z := 0.1 if formal else 0.53*sin(j*3.91+variant*5.23)
			var leaf: Color = town.tree_colors[(variant+j)%3]
			var rise := minf(2.21,h*(0.77+0.09*j))
			if feature=="Moai": rise*=0.39
			town.box(group,Vector3(x,rise*0.29,z),Vector3(0.11,rise*0.58,0.13),BRICK)
			town._ellipsoid(group,Vector3(x,rise*0.68,z),Vector3(1.19,rise*0.65,1.16),leaf)
		return
	if feature in ARID:
		# Sedimentary shelves, wind-cut cones and river palms replace cropland.
		var stone := Color(board.tour.colors[0])
		if feature=="LuxorPylons":
			for side in [-1,1]:
				town.box(group,Vector3(side*0.55,h*0.4,0),Vector3(0.16,h*0.8,0.16),BRICK)
				for j in 6:
					var a := j*TAU/6
					town.box(group,Vector3(side*0.55,h*0.78,0)+Vector3(0,0,0.34).rotated(Vector3.UP,a),Vector3(0.29,0.08,0.76),town.tree_colors[j%3]).rotation=Vector3(0.2,a,0)
		elif feature=="Balloons":
			_faceted_rock(group,1.52,1.68,h*0.91,Color("#d5ac84"),variant)
			town._cylinder(group,Vector3(0,h*0.91,0),0.36,h*0.13,stone,6)
		else:
			for i in 4:
				var band := stone.lerp(SANDSTONE,0.25 if i%2 else 0.65)
				town._cylinder(group,Vector3(0,(i+0.5)*h*0.23,0),minf(size.x,size.y)*(0.459-0.041*i),h*0.23,band,7)
		return
	if feature in TROPICAL:
		if feature in ["SplitGate","SunTerraces"] and variant%3!=1:
			for i in 4:
				var rise := (i+1)*h*0.13
				var z := size.y*(0.375-0.25*i)
				town.box(group,Vector3(0,rise/2,z),Vector3(size.x,rise,size.y*0.25),Color("#887048"))
				town.box(group,Vector3(0,rise,z),Vector3(size.x,0.09,size.y*0.24),town.tree_colors[1+i%2])
		else:
			for j in 3:
				var x := (j-1)*size.x*0.27
				var z := sin(variant+j*2.2)*0.58
				var rise := h*(0.51+0.11*((variant+j)%3))
				town.box(group,Vector3(x,rise/2,z),Vector3(0.15,rise,0.14),BRICK)
				town._ellipsoid(group,Vector3(x,rise,z),Vector3(1.35,h*0.52,1.39),town.tree_colors[(variant+j)%3])
		return
	match feature:
		"stadium","oval","magic","cycle":
			# Public greens and walking paths around the sports grounds.
			town.box(group, Vector3(0,0.018,0),Vector3(size.x,0.036,size.y),Color("#89b370"))
			town.box(group, Vector3(0,0.052,0),Vector3(size.x,0.035,0.49),WALK)
			for side in [-1,1]:
				if variant%2==0:
					town.box(group,Vector3(0,0.18,side*0.82),Vector3(size.x*0.67,0.32,0.52),HEDGE)
				else:
					town.box(group,Vector3(side*0.68,0.14,0.53),Vector3(0.76,0.21,0.35),BRICK)
				if h>1.2:
					town.box(group,Vector3(side*0.86,0.54,-0.67),Vector3(0.14,1.04,0.14),SLATE)
					town._ellipsoid(group,Vector3(side*0.86,1.13,-0.67),Vector3(0.89,0.94,0.87),HEDGE)
				else:
					person(town,group,Vector3(side*0.83,0.07,0),Traffic.PALETTE[(variant+side+1)%6])
		"desert":
			# Fainter straight tracings and triangular clearings on the pampa.
			var pale := Color("#d99c60")
			if variant%3==0:
				town._shadow(group,Vector3(0.09,0.035,0.12),size*0.72)
				_faceted_rock(group,size.x*0.8,size.y*0.93,h*0.84,Color("#995939"),variant)
				return
			for side in [-1,1]:
				_beam(group,Vector3(-size.x*0.46,0.05,side*0.06),Vector3(size.x*0.46,0.05,side*(0.5+0.19*(variant%4))),0.055,pale)
			for i in range(3):
				town.rounded(group,Vector3((i-1)*0.74,0.09,0.89),Vector3(0.32,0.18,0.27),Color("#925a3c"))
		"pass", "skerries":
			town._shadow(group,Vector3(0.15,0.036,0.12),size*0.87)
			_faceted_rock(group,size.x*0.94,size.y*0.88,h*0.83,Color("#9a7953") if feature=="pass" else Color("#707f79"),variant)
		"safari":
			for i in range(8):
				var x := size.x*0.397*cos(i*1.79+variant)
				var z := 0.95*sin(i*3.85+variant)
				town._cylinder(group,Vector3(x,0.11,z),0.21,0.22,Color("#938543"),5)
			if h>1.0 and size.x>3.0:
				town._shadow(group,Vector3(0.27,0.04,0.29),Vector2(2.8,1.56))
				town.box(group,Vector3(0,0.61,0),Vector3(0.12,1.22,0.14),BRICK)
				for side in [-1,1]:
					town._ellipsoid(group,Vector3(side*0.54,1.31,0),Vector3(1.65,0.57,1.5),Color("#687e3e"))
		"cedars", "wildbridge", "tunnel", "spiralrail":
			# Mixed-age clumps with an uneven fringe and an open side.
			var count := 4+variant%3
			for i in count:
				var angle := i*2.39996+variant*1.41
				var r := sqrt((i+0.16)/count)
				var x := cos(angle)*r*(size.x-1.12)*0.5
				var z := sin(angle)*r*(size.y-1.10)*0.5
				var tint: Color = town.tree_colors[(variant+i)%3].lerp(Color("#26564a"),0.25)
				var rise := h*(0.94-0.41*r+0.11*cos(i*0.84+variant))
				town._shadow(group,Vector3(x+0.12,0.043,z+0.20),Vector2(1.02,1.14))
				town.box(group,Vector3(x,rise*0.31,z),Vector3(0.15,rise*0.62,0.14),BRICK)
				if feature=="cedars":
					town._ellipsoid(group,Vector3(x,rise*0.67,z),Vector3(1.06,rise*0.69,1.04),tint)
				else:
					for layer in 3:
						var key := "fir-tier-"+str(layer)
						if not town.meshes.has(key):
							var crown := CylinderMesh.new()
							crown.bottom_radius = 0.50-layer*0.095
							crown.top_radius = 0.12 if layer<2 else 0.015
							crown.height = 0.43
							crown.radial_segments = 7
							crown.rings = 0
							town.meshes[key] = crown
						var tone := tint.lerp(Color("#92c74f"),0.11*layer)
						var tree := town._mesh(group,Vector3(x,rise*(0.39+layer*0.19),z),town.meshes[key],town._material(tone))
						var spread := 1.08-r*0.32
						tree.scale = Vector3(spread,rise,spread)
						tree.rotation.y = angle
						tree.set_meta("weather_surface",TownConditions.Surface.FOLIAGE)
		_:
			super.planting_lot(group,size,kind,variant)

# Continue the ends of a landmark span onto its own abutments. The
# miniature is separate from the playable lane network.
func _landings(lot: Dictionary) -> void:
	var scale: float = lot.size.x/6
	var span: Vector3 = Vector3.RIGHT.rotated(Vector3.UP,lot.yaw)
	var y := 1.08*scale
	var pavement := Color("#33404c")
	for side in [-1,1]:
		var length := 0.0
		for step in range(1,10):
			var reach := 0.48*step
			var center: Vector3 = lot.position+span*side*(lot.size.x/2+reach/2+0.005)
			var area := Vector2(reach,2.21*scale)
			if not conflicts(center,area,lot.yaw,y+0.15).is_empty() or super._hides_approach(center,area,lot.yaw,y+0.15): break
			length=reach
		if length<0.48: continue
		var at: Vector3 = lot.position+span*side*(lot.size.x/2+length/2+0.005)
		var group := site("BridgeLanding",at,Vector2(length,2.21*scale),y+0.15,lot.yaw)
		if not group: continue
		for j in 5:
			var x: float = (j-2)*side*length/5
			var rise := y*(1-j*0.185)
			town.box(group,Vector3(x,rise/2,0),Vector3(length/5,rise,scale*(2.12-0.12*j)),STONE)
			town.box(group,Vector3(x,rise,0),Vector3(length/5,0.06,1.13*scale),pavement)
			for s in [-1,1]:
				town.box(group,Vector3(x,rise+0.05,0.57*scale*s),Vector3(length/5,0.11,0.09),STEEL)

func _shoreline() -> void:
	if footprints.size()<2: return
	var site_info: Dictionary = footprints[1]
	if footprints[0].role in ["Rialto","CharlesBridge","Falls","Iguazu","Horseshoe","BayKarsts","CanalLocks"]:
		site_info = footprints[0]
	if site_info.role not in ["Rialto","CharlesBridge","Falls","Iguazu","Horseshoe","BayKarsts","CanalLocks","Junks","Dhows","Feluccas","Longtails","Lagoon","Riverboat","Earnslaw","CanadaPlace","GreatWheel","Waitemata","PortHercule","StarFerry","CanalLock","CoastLight","LakeTorii","ValleySwingBridge","LondonArch"]:
		return
	if site_info.position.y < -0.2: return
	if site_info.role in ["ValleySwingBridge","CharlesBridge"]:
		_landings(site_info)
	var yaw: float = site_info.yaw
	var anchor: Vector3 = site_info.position
	var lot: Vector2 = site_info.size
	var width := lot.x
	var depth := 0.0
	var upper := anchor.dot(town.camera.global_basis.y)>town.scenery_focus.get_center().y
	var direction := (Vector3.FORWARD if upper else Vector3.BACK).rotated(Vector3.UP,yaw)
	# Find the longest unobstructed reach out toward the nearest screen edge.
	for step in range(1,18):
		var distance := step*0.94
		var center := anchor + direction*(lot.y/2+distance/2+0.01)
		if not conflicts(center,Vector2(width,distance),yaw,0.16).is_empty(): break
		depth=distance
	if depth<0.9: return
	var at := anchor+direction*(lot.y/2+depth/2+0.01)
	for i in range(6):
		if not conflicts(at,Vector2(width+1.6,depth),yaw,0.16).is_empty(): break
		width+=1.6
	var falls := str(site_info.role) in ["Falls","Horseshoe","Iguazu"]
	var water := site("Rapids" if falls else "Quay",at,Vector2(width,depth),0.16,yaw)
	if not water: return
	# Flare the banks out from the actual edges of the span. A separate
	# water strip avoids squaring off the inlet behind the landmark.
	var wild := str(site_info.role) in ["ValleySwingBridge","LondonArch","CoastLight","LakeTorii","Falls","Horseshoe","Iguazu","Earnslaw"]
	var path := PackedVector2Array()
	var axis := Vector3.RIGHT.rotated(Vector3.UP,yaw)
	for side in [-1,1]:
		for k in range(13):
			var t := (k if side<0 else 12-k)/12.0
			var radius := lerpf(lot.x*0.49,width/2-0.18,smoothstep(0.0,0.57,t))
			if wild: radius-=0.42*absf(sin(t*11+side))*t
			var edge := anchor+direction*(lot.y/2-0.04+t*(depth+0.05))+axis*float(side)*radius
			path.append(Vector2(edge.x,edge.z))
			if wild and k%2==0 and k>0 and k<12:
				town._cylinder(water,water.to_local(edge)+Vector3.UP*0.07,0.16,0.13,SLATE,7)
	town._flat_patch(path,0.043,TourLandmarks.SEA).set_meta("weather_surface",TownConditions.Surface.WATER)
	if not wild:
		for side in [-1,1]:
			town.box(water,Vector3(side*(width/2-0.16),0.071,0),Vector3(0.17,0.13,depth),STONE)
	if falls:
		for i in range(floori(depth)*2):
			var z := (i*0.5+0.36-depth/2)*(-1.0 if upper else 1.0)
			town.box(water,Vector3(cos(i*2.8)*lot.x*0.34,0.067,z),Vector3(0.17+0.08*(i%3),0.029,0.47),Color("#c4ede4")).rotation.y=0.16*sin(i)
	for i in range(floori(depth*1.7)):
		town.box(water,Vector3(sin(i*7.9)*lot.x*0.31,0.057,0.3+i*0.57-depth/2),Vector3(0.44,0.014,0.06),Color("#97dce8"))

func conflicts(at: Vector3, size: Vector2, yaw: float, height: float) -> PackedStringArray:
	if ground_plan.protected_water(self,at,size,yaw): return PackedStringArray(["water"])
	return super.conflicts(at,size,yaw,height)

func _hides_approach(at: Vector3, size: Vector2, yaw: float, height: float) -> bool:
	if footprints.size()>=2 and height>1.2 and _in_silhouette(at,height):
		return true
	return super._hides_approach(at,size,yaw,height)

func _in_silhouette(at: Vector3, h: float) -> bool:
	var basis := town.camera.global_basis
	for index in range(mini(2,footprints.size())):
		var lot := footprints[index]
		var delta: Vector3 = lot.position-at
		if absf(delta.dot(basis.x))<lot.size.x*0.46+1.2 and delta.dot(basis.y)>-0.3 and delta.dot(basis.y)<h*basis.y.y+1.3:
			return true
	return false

# Continue the streets around both landmarks, including the far corners of a
# tall screen. Small plots beside the traffic stay low and share the curb.
func _fill_district() -> void:
	var feature: String = board.tour.feature
	var natural: bool = (board.tour.has("walk") and board.tour.kind in ["farm","forest","park"]) or feature in ["pass","cedars","safari","desert","skerries","tunnel","wildbridge","spiralrail","stacks"]
	var suburbs := feature in ["stadium","oval","magic","cycle","railmarket","runway","aqueduct","diamond"]
	var frame := town.scenery_focus
	var basis := town.camera.global_basis
	var done := 0
	var offset: Vector3 = board.centers[0]
	var candidates: Array[Vector3] = []
	for x in range(-14,15):
		for z in range(-14,15):
			var at := point(offset.x+3.18*(x+0.5),offset.z+3.18*(z+0.5))
			var camera_point := Vector2(at.dot(basis.x),at.dot(basis.y))
			if not frame.grow(3.75 if suburbs or natural else 1.6).has_point(camera_point) or not _land(at,1.31): continue
			if natural:
				at.x += sin(z*3.85+x)*0.52
				at.z += sin(x*2.35-z)*0.49
			candidates.append(at)
	# Alternate the two edges so a tall board fills evenly on both sides.
	candidates.sort_custom(func(a: Vector3,b: Vector3) -> bool:
		return absf(a.dot(basis.y)-frame.get_center().y) < absf(b.dot(basis.y)-frame.get_center().y))
	for at in candidates:
		if done>=(70 if suburbs or natural else 44): break
		var variant := posmod(roundi(at.x*17+at.z*41),17)
		var size := Vector2(3.02,2.91)
		if not conflicts(at,size,0.0,0.28).is_empty(): continue
		var h := 1.96+0.29*(variant%4)
		if natural: h = 1.72+0.54*(variant%5)
		elif suburbs: h=1.63+0.26*(variant%3)
		elif board.tour.kind=="city" and at.dot(basis.y)>frame.get_center().y: h+=1.3+(variant%3)*0.96
		if _hides_approach(at,size,0,h) or not conflicts(at,size,0,h).is_empty(): h=0.46
		if natural and h<0.6: continue
		var group := site("OuterDistrict",at,size,h)
		if not group: continue
		done+=1
		if h<0.6:
			courtyard_lot(group,size,board.tour.kind,variant)
		elif natural:
			if feature in ["pass","desert","stacks","skerries"] or (feature not in ARID and feature not in TROPICAL and feature not in ["safari","TajMahal","Capitol"] and variant%4==0):
				var rock: Color = {"desert":Color("#985330"),"pass":Color("#92633d"),"stacks":Color("#b98553")}.get(feature,Color("#657f77"))
				_faceted_rock(group,2.8,2.7,h*0.87,rock,variant)
			else:
				planting_lot(group,size,board.tour.kind,variant)
		elif suburbs:
			# Rear gardens share a lane. Use a low hedge on the back boundary
			# and a path on the side facing the houses across the block.
			super.frontage_lot(group,size,"homes",h,variant)
			town.box(group,Vector3(0,0.12,-1.38),Vector3(2.99,0.22,0.13),Color("#628354"))
			town.box(group,Vector3(0,0.078,1.23),Vector3(3.13,0.036,0.36),Color("#cebc96"))
		else:
			_district_row(group,h,variant)

# Work inside the parcel tested for occlusion. A setback opens onto the
# sidewalk, with the upper storeys over the rear of the shops.
func _terrace_block(group: Node3D, base: Vector3, w: float, d: float, h: float, tint: Color, style: int) -> void:
	var podium := h * (0.36 if h>3.0 else 0.49)
	var side := -1.0 if style%2 else 1.0
	var stone := tint.lerp(Color("#ede3c8"),0.54)
	var frame := tint.lerp(Color("#23445a"),0.63)
	var trim := Color("#417454") if style%3 else Color("#8ea943")
	town._shadow(group,Vector3(0.14,0.07,0.19),Vector2(w+0.68,d+0.82))
	town.box(group,base+Vector3.UP*podium*0.5,Vector3(w,podium,d),frame)
	var rows := maxi(1,roundi(podium/0.64))
	for i in rows:
		glass(group,base+Vector3.UP*(i+0.5)*podium/rows,Vector3(w+0.04,podium/rows*0.63,d+0.04))
	for column in 4:
		town.box(group,base+Vector3((column-1.5)*w*0.316,podium*0.5,d*0.5+0.04),Vector3(0.085,podium,0.10),stone)
	town.box(group,base+Vector3.UP*podium,Vector3(w+0.11,0.10,d+0.11),stone)
	var garden := base+Vector3.UP*(podium+0.07)
	town.box(group,garden+Vector3(0,0,d*0.37),Vector3(w*0.96,0.06,d*0.22),Color("#bd8961"))
	for j in 3:
		town.box(group,garden+Vector3((j-1)*w*0.32,0.06,d*0.445),Vector3(w*0.29,0.17,d*0.11),trim.lightened(0.05*j))
	var lift := h-podium
	var roof := Vector3(w*(0.67+0.065*(style%3)),lift,d*0.67)
	var core := base+Vector3((w-roof.x)*side*0.40,podium+lift*0.5,-d*0.105)
	town.box(group,core,roof,tint)
	rows = maxi(1,roundi(lift/0.59))
	for f in rows:
		var y := ((f+0.50)/rows-0.5)*lift
		glass(group,core+Vector3.UP*y,Vector3(roof.x+0.04,lift/rows*0.74,roof.z+0.04))
		if style%3==1:
			town.box(group,core+Vector3.UP*(y-lift/rows*0.42),Vector3(roof.x+0.15,0.066,roof.z+0.15),stone)
	if style%3!=1:
		for j in [-1,1]:
			town.box(group,core+Vector3(j*roof.x*0.36,0,0),Vector3(0.083,lift,roof.z+0.115),frame)
	var crown := core+Vector3.UP*lift*0.5
	town.box(group,crown,Vector3(roof.x+0.12,0.11,roof.z+0.12),stone)
	town.box(group,crown+Vector3.UP*0.068,Vector3(roof.x*0.91,0.047,roof.z*0.88),frame)
	match style%3:
		0:
			town.box(group,crown+Vector3(roof.x*0.17,0.16,0),Vector3(roof.x*0.44,0.18,roof.z*0.65),tint)
			for j in 3:
				town.box(group,crown+Vector3(-roof.x*0.23,0.12,roof.z*0.19*(j-1)),Vector3(roof.x*0.22,0.075,roof.z*0.15),STEEL)
		1:
			town.box(group,crown+Vector3.UP*0.103,Vector3(roof.x*0.80,0.06,roof.z*0.76),trim)
			for j in 4:
				town.box(group,crown+Vector3(roof.x*(0.11*j-0.29),0.181,0),Vector3(roof.x*0.07,0.11,roof.z*0.62),SANDSTONE)
		2:
			glass(group,crown+Vector3.UP*0.14,Vector3(roof.x*0.62,0.16,roof.z*0.67))
			town.box(group,crown+Vector3.UP*0.235,Vector3(roof.x*0.69,0.054,roof.z*0.75),frame.lightened(0.16))
	if board.tour.feature in ["shibuya","times","VegasSphere","doubletram"] and h>1.88:
		# Printed colour fields run up the exposed sides of the upper storeys.
		# A disk, rays or stacked bars read even when the signs are 15 px wide.
		for flank in [-1,1]:
			var panel := Node3D.new()
			group.add_child(panel)
			panel.position=core+Vector3(flank*(roof.x*0.5+0.096),0,0)
			panel.rotation.y=flank*PI/2
			var bright: Color = [Color("#e32e69"),Color("#179bba"),Color("#6e48bd"),Color("#ff8242")][style%4]
			var ink: Color = [Color("#ffe080"),Color("#abffe4"),Color("#ff9abc")][style%3]
			var width := roof.z*0.78
			var height := lift*0.80
			town.box(panel,Vector3.ZERO,Vector3(width,height,0.045),bright).set_meta("weather_surface",TownConditions.Surface.DISPLAY)
			if style%2:
				var disk := town._cylinder(panel,Vector3(0,height*0.15,0.04),minf(width,height)*0.29,0.04,ink,12)
				disk.rotation.x=PI/2
				disk.set_meta("weather_surface",TownConditions.Surface.DISPLAY)
			for j in (2 if style%2 else 4):
				var center := Vector3(0,height*((0.12*j-0.36) if style%2 else (0.18*j-0.27)),0.046)
				var bar := town.box(panel,center,Vector3(width*(0.76-j*0.12),height*0.067,0.03),ink)
				bar.rotation.z = 0.0 if style%2 else 0.35
				bar.set_meta("weather_surface",TownConditions.Surface.DISPLAY)

# Open one side of a residential court onto a planted lane. Keeping the
# back wall continuous lets the neighbouring row share a party wall.
func _garden_house(group: Node3D, h: float, wall: Color, clay: Color, style: int) -> void:
	var side := 1.0 if style%2==0 else -1.0
	var rise := h-0.44
	_block(group,Vector3(0,0.06,-0.73),Vector3(2.78,rise,1.24),wall,maxi(1,roundi(rise/0.68)))
	_block(group,Vector3(side*0.83,0.06,0.51),Vector3(1.12,rise*0.76,1.21),wall.lightened(0.15),maxi(1,roundi(rise)))
	for sign_value in [-1,1]:
		var tile := town.box(group,Vector3(0,rise+0.22,-0.73+sign_value*0.32),Vector3(2.91,0.085,0.73),clay)
		tile.rotation.x = sign_value*0.39
		tile.set_meta("weather_surface",TownConditions.Surface.TERRACOTTA)
	town.box(group,Vector3(0,rise+0.36,-0.73),Vector3(2.91,0.08,0.11),clay.lightened(0.17))
	town.box(group,Vector3(side*0.83,rise*0.76+0.16,0.51),Vector3(1.08,0.12,1.14),clay)
	town.box(group,Vector3(-side*0.73,0.074,0.63),Vector3(1.41,0.05,1.14),Color("#78a45e"))
	town.box(group,Vector3(side*0.25,0.43,0.51),Vector3(0.28,0.07,1.04),Color("#e99c48"))
	_grove(group,Vector3(-side*0.75,0.10,0.60),minf(1.63,h-0.15),1.11,style)

func _grove(group: Node3D, at: Vector3, h: float, w: float, style: int) -> void:
	town.box(group,at+Vector3.UP*h*0.31,Vector3(w*0.12,h*0.62,w*0.12),Color("#82583b"))
	var green: Color = [Color("#328057"),Color("#57983f"),Color("#16866b"),Color("#739539")][style%4]
	for j in 3:
		var turn := style*0.82+j*2.41
		var center := at+Vector3(cos(turn)*w*0.15,h*(0.52+0.109*j),sin(turn)*w*0.16)
		var scale_value := 1.0-0.09*j
		var tint := green.lerp(Color("#bede55"),j*0.18)
		town._ellipsoid(group,center,Vector3(w*0.73,h*0.56,w*0.72)*scale_value,tint).set_meta("weather_surface",TownConditions.Surface.FOLIAGE)

func _district_row(group: Node3D, h: float, variant: int) -> void:
	var feature: String = board.tour.feature
	var glazed: bool = feature in TOWERS or feature in ["shibuya","times","airport","railstation","smart","harbour","doubletram","monorail","river","cable","highpark","palm"]
	var earth := feature in ["market","viaduct","brt","gondola","terminals"]
	var walls := [Color("#d8b486"),Color("#b96952"),Color("#d89062"),Color("#eed6b0")]
	if glazed: walls = [Color("#618999"),Color("#4b7587"),Color("#83afb6"),Color("#8c9399")]
	elif earth: walls = [Color("#c37f51"),Color("#dc9758"),Color("#eabd88"),Color("#a86b49")]
	elif feature in ["arches","bica","hotel","lombard","rio"]: walls = [Color("#e7a04e"),Color("#65a6a5"),Color("#d56053"),Color("#f4d69e")]
	_slab(group,Vector2(3,2.9),Color("#cfbca4"))
	var tint: Color = _local_color(walls[variant%4],variant)
	var top := h-0.46-0.13*(variant%3)
	var clay: Color = [Color("#a24936"),Color("#be6d49"),Color("#975042"),Color("#c6895e")][variant%4]
	var roof := Color("#45505b") if feature in GABLES or feature in ["YasakaPagoda","towerbridge","arch","streetcar","tram","octagon"] else clay
	var style := posmod(roundi(group.position.x*3.17-group.position.z*4.72)+board.level,19)
	if style%6==0 and feature not in ARID and not earth:
		# A small planted square breaks up the roofline without changing a lot.
		town.box(group,Vector3(0,0.08,-0.37),Vector3(2.74,0.12,1.88),Color("#669352"))
		for j in 3:
			_grove(group,Vector3((j-1)*0.87,0.14,-0.37+cos(j*3.4)*0.42),minf(2.23,h-0.16)*(1.0-0.12*j),1.27,style+j)
		town.box(group,Vector3(0,0.19,0.58),Vector3(2.74,0.18,0.17),SANDSTONE)
		person(town,group,Vector3(-0.66,0.06,0.94),Traffic.PALETTE[variant%6])
		return
	if glazed and style%4!=0:
		_terrace_block(group,Vector3(0,0.06,-0.23),2.78,2.20,h-0.35,tint,style)
		town.box(group,Vector3(0,0.63,1.06),Vector3(1.74,0.11,0.39),[Color("#288778"),Color("#cf4b32"),Color("#efab39")][style%3])
		return
	if not glazed and (not earth or feature=="market") and style%3!=0:
		_garden_house(group,h,tint,roof,style)
		return
	town._shadow(group,Vector3(0.28,0.071,0.24),Vector2(4.1,3.91))
	town.box(group,Vector3(0,top/2+0.06,-0.23),Vector3(2.8,top,2.19),tint)
	var floors := maxi(1,floori(top/0.64))
	for i in range(floors):
		var y := (i+0.51)*top/floors+0.08
		if glazed:
			town.box(group,Vector3(0,y,-0.23),Vector3(2.83,0.32,2.23),GLASS if i%2 else Color("#95bfcb"))
		else:
			for j in range(4):
				glass(group,Vector3((j-1.5)*0.64,y,0.878),Vector3(0.34,0.38,0.028))
				glass(group,Vector3(-1.41,y,(j-1.5)*0.54-0.23),Vector3(0.035,0.35,0.29))
	if glazed or earth:
		town.box(group,Vector3(0,top+0.12,-0.23),Vector3(2.88,0.13,2.28),tint.lightened(0.25))
		town.box(group,Vector3(-0.34,top+0.28,-0.33),Vector3(1.63,0.25,1.13),tint.darkened(0.16))
		if feature in ["times","shibuya","doubletram"]:
			for i in range(3):
				town.box(group,Vector3(0.33,top*(i+0.5)/3,0.94),Vector3(1.87,top*0.29,0.12),[Color("#db4369"),Color("#2e93b8"),Color("#ffbd41")][(variant+i)%3]).set_meta("weather_surface",TownConditions.Surface.DISPLAY)
	else:
		for s in [-1,1]:
			town.box(group,Vector3(0,top+0.21,-0.23+s*0.55),Vector3(2.9,0.09,1.2),roof).rotation.x=s*0.24
	_roofline(group,feature,Vector3(0,top+0.23,-0.23),2.8,2.19,variant)
	town.box(group,Vector3(0,0.76,1.09),Vector3(2.37,0.1,0.42),[Color("#288778"),Color("#bf4c34"),Color("#e2ac42")][variant%3])
	person(town,group,Vector3(0.73,0.06,1.34),Traffic.PALETTE[variant%6])

# Roof uses follow the district. Each course is inside the site's original
# silhouette, including its fallback height beside the near approach.
func _roofline(group: Node3D, feature: String, at: Vector3, w: float, d: float, i: int) -> void:
	if feature in ["shibuya","times","doubletram","monorail","cable","railstation","smart","river"]:
		if i%3==1:
			# Shared terrace, planted perimeter and a timber shade canopy.
			town.box(group,at+Vector3(0,0.045,0),Vector3(w*0.78,0.055,d*0.80),Color("#487d64"))
			for side in [-1,1]:
				town.box(group,at+Vector3(0,0.093,side*d*0.36),Vector3(w*0.78,0.12,d*0.12),Color("#75a449"))
			for j in 4:
				town.box(group,at+Vector3(w*(j*0.09-0.20),0.145,0),Vector3(w*0.057,0.07,d*0.43),SANDSTONE)
			return
		for side in [-1,1]:
			town.box(group,at+Vector3(w*0.47*side,0.015,0),Vector3(0.08,0.16,d*0.95),STEEL)
		if i%2==0:
			town.box(group,at+Vector3(w*0.29,0.07,0),Vector3(w*0.21,0.14,d*0.76),SLATE)
			for panel in range(4):
				glass(group,at+Vector3(w*0.29,0.15,(panel-1.5)*d*0.18),Vector3(w*0.18,0.04,d*0.15))
	if feature in ["eixample","bica","arches","hotel","lombard","obelisk"]:
		if i%3==0:
			for side in [-1,1]:
				for column in range(2):
					var pane := town.box(group,at+Vector3(w*(column*0.26-0.17),0.095,side*d*0.24),Vector3(w*0.195,0.065,d*0.21),Color("#497385"))
					pane.rotation.x=side*0.27
		town.box(group,at+Vector3(0,0.13,0),Vector3(w,0.08,0.13),Color("#e49b6c"))
		if i%3==2:
			for j in range(3):
				town.box(group,at+Vector3(w*(0.19+j*0.09),0.14,0.25*d),Vector3(0.09,0.085,d*0.38),Color("#ffdfa0"))
	if i%5==2: return
	match feature:
		"towerbridge","tram","octagon","streetcar","arch","eixample","bica","hotel","lombard","arches","obelisk":
			# Paired chimney pots and offset dormers along the party walls.
			for side in ([-1,1] if i%3==0 else [1]):
				var edge: float = w*0.39*side
				town.box(group,at+Vector3(edge,0.083,-0.23),Vector3(0.28,0.27,0.26),BRICK)
				town.box(group,at+Vector3(edge,0.213,-0.23),Vector3(0.34,0.044,0.33),SANDSTONE)
			if i%3!=1:
				var trim := Color("#405262") if feature in ["arch","towerbridge","tram","streetcar","octagon"] else Color("#a3543d")
				town.box(group,at+Vector3(-0.14,0.095,d*0.25),Vector3(w*0.37,0.16,0.47),trim)
				glass(group,at+Vector3(-0.14,0.178,d*0.25),Vector3(w*0.31,0.024,0.34))
		"highpark","rio","palm","smart","airport","viaduct","cable","harbour","doubletram","market","terminals","gondola","brt","railmarket":
			# Open roof terraces, planters, shaded laundry frames and water tanks.
			var green := feature in ["highpark","smart","airport","palm","rio","harbour"]
			var tint := Color("#4b9269") if green else Color("#a45b42")
			if i%3!=2:
				town.box(group,at+Vector3(0,0.066,0.41*d),Vector3(w*0.84,0.12,0.21),tint)
				for j in range(3):
					town.box(group,at+Vector3(w*(0.17+0.1*j),0.177,0.08),Vector3(0.082,0.078,d*0.58),WALK)
			else:
				town._cylinder(group,at+Vector3(-w*0.32,0.11,0.32),0.32,0.23,SLATE,8)
				town.box(group,at+Vector3(0.2*w,0.114,-0.18),Vector3(w*0.36,0.14,d*0.55),Color("#48a1b4") if green else SANDSTONE)
		"times","shibuya","monorail","river","railstation","ferry":
			if i%3==1: return
			var count := 1+i%3
			for j in range(count):
				var vent := at+Vector3(-w*0.25+j*0.45,0.14,d*0.28)
				town.box(group,vent,Vector3(0.41,0.14,0.39),STEEL)
				town._cylinder(group,vent+Vector3.UP*0.078,0.137,0.024,Color("#36465a"),8)
