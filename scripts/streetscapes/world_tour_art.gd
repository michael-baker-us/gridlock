class_name WorldTourArt
extends Streetscape
## Authored district landmarks and shared street furniture. Site selection is
## deterministic and checks the same road and camera envelopes as City.

const SANDSTONE := Color("#d9bf91")
const BRICK := Color("#bb8065")
const SLATE := Color("#70878b")
const STEEL := Color("#c0d0ca")

func build() -> void:
	var feature: String = board.tour.feature
	var kind: String = board.tour.kind
	if feature in ["desert", "pass", "skerries", "stacks", "safari"]:
		frontage(Color("#d8c6a1"), 0.35)
	else:
		frontage(Color("#dfd3b9"), 0.55)
	match feature:
		"eixample": _eixample()
		"rio": _promenade()
		"shibuya", "times": _screen_district(feature)
		"stadium", "oval": _stadium(feature)
		"river", "towerbridge", "cable", "harbour": _waterfront(feature)
		"tram", "streetcar", "doubletram", "brt", "railstation", "railmarket": _transit(feature)
		"octagon", "obelisk", "arch", "market", "cycle": _plaza(feature)
		"bica", "lombard", "hotel", "arches": _hillside(feature)
		"ferry", "airport", "terminals": _terminal(feature)
		"palm": _palms()
		"skerries", "stacks", "pass", "cedars", "desert", "safari", "tunnel": _open_country(feature)
		"gondola", "monorail", "spiralrail", "wildbridge", "viaduct", "highpark", "aqueduct", "runway", "diamond", "smart", "magic": _engineering(feature)
	_destination_details(feature)
	extend_frontage(kind, 38 if kind in ["city", "shops", "terminal"] or feature == "rio" else 26)
	# Keep the foreground low while extending local vegetation and lots
	# beyond frame. A fixed grid is only the set of candidate planting sites.
	for x in range(-16, 17, 3):
		for z in range(-18, 17, 3):
			var at := point(float(x) + sin(z * 1.9) * 0.55, float(z) + cos(x * 1.7) * 0.55)
			if _land(at, 0.5) and town._visible_scenery(at) and (kind in ["forest", "farm", "park", "homes", "coast"] or (x + z) % 5 == 0):
				tree(at, 0.8 if kind in ["city", "works"] else 1.0, kind == "forest")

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
		town._shadow(group,Vector3(center.x+0.18,0.047,center.z+0.24),Vector2(size.x+size.y*0.40,size.z+size.y*0.48))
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
			var h := height-0.22
			var floors := maxi(1,roundi(h/0.60))
			_block(wing,Vector3.ZERO,Vector3(width,h,0.98),[SANDSTONE,Color("#c8a58a"),Color("#e1c6a1"),BRICK][(i+j)%4],floors)
			for floor in range(1,floors):
				town.box(wing,Vector3(0,floor*h/floors,0.53),Vector3(width-0.16,0.07,0.22),STEEL)
			town.box(wing,Vector3(0,h+0.08,0),Vector3(width-0.05,0.10,0.94),Color("#a46a53"))
			town.box(wing,Vector3(0,0.23,0.49),Vector3(width-0.12,0.23,0.05),Color("#6d8b83"))
		town._cylinder(group,Vector3(0,0.18,0),0.50,0.24,Color("#83a27b"))
		for x in [-0.52,0.52]:
			town.box(group,Vector3(x,0.36,0.58),Vector3(0.29,0.56,0.29),Color("#7d9d69"))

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
	var group := _parcel("CopacabanaHotel",Vector2(4.1,3.1),4.3,Vector2(0,4))
	if group:
		_slab(group,Vector2(4.1,3.1))
		_block(group,Vector3(0,0.07,-0.25),Vector3(3.7,3.85,2.18),Color("#e3c9a3"),6)
		for y in range(1,7):
			town.box(group,Vector3(0,y*0.54,0.94),Vector3(3.8,0.09,0.25),STEEL)

func _screen_district(feature: String) -> void:
	var group := _parcel("ScreenCorner",Vector2(4.2,3.2),5.8,Vector2(4,-5))
	if not group: group = _parcel("ScreenCorner",Vector2(2.5,2.5),3.6)
	if not group: return
	var lot: Vector2 = footprints.back().size
	_slab(group,lot)
	_block(group,Vector3(0,0.07,-0.1),Vector3(lot.x-0.45,3.1,lot.y-0.6),Color("#b9c8c7"),4)
	for i in range(4):
		var tint: Color = [Color("#e4a665"),Color("#91c4c3"),Color("#dc7772"),Color("#556681")][i]
		town.box(group,Vector3(0,0.87+i*0.56,lot.y/2-0.12),Vector3(lot.x-0.7,0.43,0.08),tint)
		town.box(group,Vector3(-0.23,0.87+i*0.56,lot.y/2-0.066),Vector3(0.58,0.10,0.025),Color("#fff1c8"))
	if feature == "times":
		for i in range(3):
			town.box(group,Vector3(0,0.10+i*0.15,lot.y/2-0.22-i*0.20),Vector3(lot.x-0.35,0.14,0.26),Color("#b85a50"))

func _stadium(feature: String) -> void:
	var group := _parcel("StadiumConcourse",Vector2(7.0,6.3),2.0,Vector2(6,-2))
	if not group: group = _parcel("StadiumConcourse",Vector2(5.4,4.8),1.6)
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
	town.box(group,Vector3(0,1.17,0),Vector3(0.045,0.014,lot.y*0.42),Color("#e8e4c9"))
	if feature=="oval":
		town.box(group,Vector3(0,1.2,0),Vector3(0.18,0.018,lot.y*0.48),Color("#d6b88b"))

func _waterfront(feature: String) -> void:
	var group := _parcel("WaterfrontStructure",Vector2(3.2,3.1),4.3,Vector2(5,-7))
	if not group: return
	_slab(group,Vector2(3.2,3.1))
	if feature == "towerbridge":
		for side in [-1,1]:
			_block(group,Vector3(side*0.92,0,0),Vector3(0.92,2.8,1.38),Color("#adad98"),4)
			town.box(group,Vector3(side*0.92,2.95,0),Vector3(1.02,0.3,1.5),SLATE)
		town.box(group,Vector3(0,2.35,0),Vector3(1.9,0.22,0.55),STEEL)
	elif feature in ["cable","harbour"]:
		town.box(group,Vector3(0,1.9,0),Vector3(0.36,3.8,0.45),STEEL)
		for i in range(5):
			var a := Vector3(0,3.4,0)
			var b := Vector3(1.3,0.35+i*0.20,-1.12+i*0.45)
			_beam(group,a,b,0.045,STEEL)
		town.box(group,Vector3(0,0.28,0),Vector3(3.0,0.33,1.2),SLATE)
	else:
		_block(group,Vector3(0,0,0),Vector3(2.8,3.8,2.5),Color("#a6b6b2"),6)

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
		"obelisk":
			town.box(group,Vector3(0,0.12,0),Vector3(1.1,0.22,1.1),STEEL)
			town.box(group,Vector3(0,1.4,0),Vector3(0.50,2.5,0.50),Color("#e4dfc9"))
			var cap := town.box(group,Vector3(0,2.73,0),Vector3(0.34,0.34,0.34),Color("#e9e1cc"))
			cap.rotation.z = PI/4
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

func _hillside(feature: String) -> void:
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
	if feature == "bica":
		town.box(group,Vector3(0,1.0,1.04),Vector3(1.2,0.68,0.62),Color("#e9bd50"))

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

func _open_country(feature: String) -> void:
	var group := _parcel("LandscapeFeature",Vector2(4.8,3.6),2.6,Vector2(5,-3))
	if not group: return
	_slab(group,Vector2(4.8,3.6),Color("#c6b68c"))
	if feature=="desert":
		for x in [-0.68,0.68]:
			for z in [-0.6,0.6]:
				town.box(group,Vector3(x,1.02,z),Vector3(0.14,2.04,0.14),SLATE)
		town.box(group,Vector3(0,1.94,0),Vector3(1.86,0.2,1.68),STEEL)
		town.box(group,Vector3(0,2.29,0),Vector3(1.94,0.08,0.14),STEEL)
	elif feature=="safari":
		town._cylinder(group,Vector3(0,0.09,0),1.25,0.10,Color("#7faeb2"))
		for i in range(5):
			town.box(group,Vector3(-1.4+i*0.67,0.19,1.22),Vector3(0.38,0.3,0.31),Color("#b5a18c"))
	elif feature in ["stacks","skerries","pass","tunnel"]:
		for i in range(4):
			var h := 0.5 + 0.43*i
			var at := Vector3((i-1.5)*1.0,h/2,0.06*sin(i*2.1))
			town.rounded(group,at,Vector3(0.84,h,1.3),Color("#c5b28d") if feature=="stacks" else Color("#9aa298"),0.13)
	else:
		for i in range(5):
			var x := (i-2)*0.78
			town.box(group,Vector3(x,0.43,0),Vector3(0.12,0.86,0.12),BRICK)
			town._cylinder(group,Vector3(x,1.1,0),0.33,0.95,HEDGE,5)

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
		"monorail":
			_block(group,Vector3(0,0,0),Vector3(lot.x-0.4,0.88,lot.y-0.6),Color("#91a5a2"),1)
			for x in [-lot.x*0.3,lot.x*0.3]:
				town.box(group,Vector3(x,1.30,0),Vector3(0.24,1.2,0.25),STEEL)
			_block(group,Vector3(0,1.8,0),Vector3(lot.x-0.4,0.83,lot.y-0.6),Color("#c0bfa8"),2)
			town.box(group,Vector3(0,1.1,0),Vector3(lot.x-0.15,0.17,0.7),SLATE)
			town.box(group,Vector3(0,1.37,0),Vector3(lot.x-0.2,0.45,0.51),Color("#d2e2da"))
		"magic":
			for i in range(5):
				var a := i*TAU/5
				town._cylinder(group,Vector3(cos(a)*1.0,0.15,sin(a)*1.0),0.31,0.23,LAWN,16)
			town._cylinder(group,Vector3(0,0.16,0),0.53,0.24,STEEL)
		"aqueduct", "wildbridge", "highpark":
			for x in [-lot.x*0.36,lot.x*0.36]:
				town.box(group,Vector3(x,0.75,0),Vector3(0.35,1.4,0.6),STEEL)
			town.box(group,Vector3(0,1.53,0),Vector3(lot.x-0.12,0.35,1.25),STEEL)
			town.box(group,Vector3(0,1.75,0),Vector3(lot.x-0.3,0.12,1.05),WATER if feature=="aqueduct" else LAWN)
		_:
			for x in [-lot.x*0.33,0.0,lot.x*0.33]:
				town.box(group,Vector3(x,0.72,0),Vector3(0.29,1.4,0.65),SANDSTONE)
			town.box(group,Vector3(0,1.54,0),Vector3(lot.x-0.1,0.30,1.05),STEEL)
			if feature=="spiralrail":
				town.box(group,Vector3(0,1.9,0),Vector3(lot.x-0.2,0.45,0.63),Color("#bc5348"))

func frontage_height(kind: String, at: Vector3, row: int, variant: int) -> float:
	var feature: String = board.tour.feature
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

func frontage_lot(group: Node3D, size: Vector2, kind: String, height: float, variant: int) -> void:
	var feature: String = board.tour.feature
	var modern := feature in ["shibuya","times","monorail","doubletram","river","viaduct","highpark","airport","palm","cable","rio","harbour","terminals","railstation"]
	var historic := feature in ["eixample","arch","obelisk","tram","bica","arches","hotel","lombard","octagon","streetcar","cycle","gondola","market","railmarket"]
	if not modern and not historic:
		super.frontage_lot(group,size,kind,height,variant)
		return
	_slab(group,size,Color("#c6c4b2"))
	var base := Vector3(0,0.06,-0.22)
	var width := size.x-0.24
	var depth := size.y-0.86
	var h := height-0.36
	var tint: Color
	var roof: Color
	match feature:
		"rio": tint = [Color("#f1dfc1"),Color("#c2d3cb"),Color("#e7c2a6")][variant%3]
		"shibuya","doubletram","monorail": tint = [Color("#b5c5c6"),Color("#d3d1bc"),Color("#8da7ae")][variant%3]
		"times","river": tint = [Color("#aababc"),Color("#bda68e"),Color("#87a7ab")][variant%3]
		"eixample","obelisk","arch": tint = [Color("#d5b28d"),Color("#e0c9a3"),Color("#c69c7f")][variant%3]
		"bica","arches","hotel": tint = [Color("#e4c47d"),Color("#9cbeb3"),Color("#df9b78"),Color("#e5d5ba")][variant%4]
		"gondola": tint = [Color("#bd7759"),Color("#a96e55"),Color("#c09277")][variant%3]
		"market","railmarket": tint = [Color("#bd8b65"),Color("#dfc2a0"),Color("#c9a278")][variant%3]
		"tram","octagon","streetcar": tint = [Color("#bd8e69"),Color("#b27a63"),Color("#d4c2a6")][variant%3]
		_: tint = [Color("#c8c9b8"),Color("#b5c9cc"),Color("#a9b7ad")][variant%3]
	roof = tint.darkened(0.26)
	var floors := maxi(1,roundi(h/0.61))
	_block(group,base,Vector3(width,h,depth),tint,floors)
	if modern:
		if feature in ["rio","monorail","doubletram","highpark","viaduct"]:
			for f in range(floors):
				town.box(group,base+Vector3(0,(f+0.80)*h/floors,depth/2+0.10),Vector3(width-0.10,0.08,0.22),STEEL)
		elif feature in ["shibuya","times"]:
			for f in range(mini(floors,5)):
				var sign: Color = [Color("#d97668"),Color("#79abae"),Color("#e2b960"),Color("#748baf")][(f+variant)%4]
				town.box(group,base+Vector3(width*0.18,(f+0.48)*h/floors,depth/2+0.04),Vector3(width*0.48,0.32,0.04),sign)
				town.box(group,base+Vector3(width*0.18,(f+0.48)*h/floors,depth/2+0.07),Vector3(width*0.20,0.08,0.015),Color("#fff0c6"))
		else:
			for f in range(floors):
				glass(group,base+Vector3(0,(f+0.53)*h/floors,depth/2+0.03),Vector3(width-0.32,0.34,0.025))
		if height>4.0:
			town.box(group,base+Vector3(0,h+0.15,0),Vector3(width*0.50,0.22,depth*0.56),roof)
	else:
		if feature in ["eixample","arch","obelisk","bica","hotel","lombard"]:
			for f in range(1,floors):
				for x in [-width*0.25,width*0.25]:
					town.box(group,base+Vector3(x,f*h/floors,depth/2+0.095),Vector3(width*0.35,0.07,0.22),Color("#c8c6b5"))
					town.box(group,base+Vector3(x,f*h/floors+0.12,depth/2+0.18),Vector3(width*0.34,0.14,0.025),Color("#536e6a"))
		if feature in ["bica","arches","hotel","eixample","lombard"]:
			for side in [-1,1]:
				var roof_panel := town.box(group,base+Vector3(0,h+0.16,side*depth*0.25),Vector3(width+0.08,0.07,depth*0.53),Color("#a76650"))
				roof_panel.rotation.x=side*0.27
		elif feature=="arch":
			town.box(group,base+Vector3(0,h+0.15,0),Vector3(width*0.92,0.22,depth*0.82),Color("#637881"))
		if feature=="market" or feature=="railmarket":
			for i in range(7):
				var cloth: Color = Color("#f1dbac") if i%2==0 else Color("#b96d57")
				town.box(group,base+Vector3((i-3)*width/7,0.79,depth/2+0.11),Vector3(width/7+0.015,0.10,0.29),cloth)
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
		"tram": _station_facade("FlindersStreet",Color("#d1ad67"),Color("#8a9c7f"),true)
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
		"cable", "harbour": _bridge_towers(feature)
		"towerbridge": _bridge_houses()
		"skerries", "stacks": _coastal_rocks(feature)
		"desert": _desert_lookout()
		"cedars", "wildbridge", "tunnel", "pass": _mountain_edge(feature)
		"safari": _safari_camp()
		"spiralrail": _rail_viaduct()
		"cycle": _cycle_plaza()
		"aqueduct": _water_trough()
		"runway": _rock_of_gibraltar()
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
	if role in ["ShibuyaStation","FlindersStreet","ColmanDock","ChangiArrival","PetersenStation","OshodiSkywalk"]:
		var name: String = {"ShibuyaStation":"SHIBUYA","FlindersStreet":"FLINDERS STREET","ColmanDock":"COLMAN DOCK","ChangiArrival":"CHANGI","PetersenStation":"PETERSEN","OshodiSkywalk":"OSHODI"}[role]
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

func _bridge_towers(feature: String) -> void:
	var group := _parcel("BridgeApproachPark",Vector2(4.6,3.1),3.6)
	if not group: return
	_slab(group,Vector2(4.6,3.1),Color("#b5c3b2"))
	if feature=="cable":
		for x in [-1.55,1.55]:
			town.box(group,Vector3(x,1.52,0),Vector3(0.28,3.04,0.38),STEEL)
			for i in range(4):
				_beam(group,Vector3(x,2.8,0),Vector3(x*0.1,0.28,(i-1.5)*0.73),0.035,STEEL)
		town.box(group,Vector3(0,0.22,0),Vector3(3.8,0.20,1.25),SLATE)
	else:
		for i in range(4):
			var a:=Vector3(-1.98+i*0.98,0.2,0)
			var b:=a+Vector3(0.55,1.2+sin(i*PI/3)*1.1,0)
			_beam(group,a,b,0.14,SLATE)
			_beam(group,b,a+Vector3(0.98,0,0),0.14,SLATE)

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
			town.rounded(town,Vector3(x,h/2-0.22,z+sin(i*2.2)*0.9),Vector3(1.42,h,1.60),Color("#d5b78e"),0.20)
			town.rounded(town,Vector3(x,h-0.28,z+sin(i*2.2)*0.9),Vector3(1.12,0.30,1.30),Color("#c2aa81"),0.14)
		else:
			var group := _parcel("RockOutcrop",Vector2(2.8,2.4),h,Vector2(x,z))
			if group:
				town.rounded(group,Vector3(0,h*0.45,0),Vector3(2.6,h*0.90,2.2),Color("#9ea79b"),0.18)

func _desert_lookout() -> void:
	var group := _parcel("ObservationTower",Vector2(3.4,2.8),3.4,Vector2(3,0))
	if not group: return
	_slab(group,Vector2(3.4,2.8),Color("#c8b18c"))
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

func _rail_viaduct() -> void:
	var group := _parcel("BrusioViaduct",Vector2(7.5,6.5),3.1,Vector2(7,-3))
	if not group: group = _parcel("BrusioViaduct",Vector2(5.6,4.8),2.6)
	if not group: return
	var lot: Vector2 = footprints.back().size
	var height: float = footprints.back().height
	_slab(group,lot,LAWN)
	var radius := minf(lot.x,lot.y)*0.37
	# A continuous rising stone viaduct, with arches following the loop.
	for i in range(24):
		var angle := i*TAU/24.0
		var at := Vector3(cos(angle)*radius,0,sin(angle)*radius)
		var h := 0.28+(height-0.70)*i/23.0
		town.box(group,at+Vector3.UP*h/2,Vector3(0.31,h,0.42),SANDSTONE)
		var span := town.box(group,at+Vector3.UP*h,Vector3(0.69,0.25,0.74),SANDSTONE)
		span.rotation.y=-angle
		for side in [-1,1]:
			var rail := town.box(group,at+Vector3(cos(angle),0,sin(angle))*side*0.21+Vector3.UP*(h+0.17),Vector3(0.045,0.06,0.74),SLATE)
			rail.rotation.y=-angle
		if i in [15,16,17]:
			var carriage:=town.box(group,at+Vector3.UP*(h+0.39),Vector3(0.51,0.47,0.72),Color("#bd6054"))
			carriage.rotation.y=-angle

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

func _rock_of_gibraltar() -> void:
	var group := _parcel("LimestoneRidge",Vector2(6.3,4.9),5.0,Vector2(6,-6))
	if not group: group = _parcel("LimestoneRidge",Vector2(4.0,3.7),3.1)
	if not group: return
	var lot: Vector2=footprints.back().size
	var height: float=footprints.back().height
	for i in range(3):
		var h := height*(1.0-i*0.23)-0.1
		var rock := Node3D.new()
		group.add_child(rock)
		rock.position.x=(i-1)*lot.x*0.28
		_faceted_rock(rock,lot.x*0.36,lot.y*(0.8-i*0.14),h,Color("#b6b6a3"),i)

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
