extends RefCounted
## Ground plans use board coordinates (x,z). The same centreline lays out the
## paving, its borders, and the activity on its edges. Keep the spaces between
## the two landmarks open before building the surrounding streets.
var art: Streetscape
var town: Town
var board: Traffic
var banks: Array[PackedVector2Array] = []
var land: Array[PackedVector2Array] = []
var route_index := 0
var serial := 0
var clay := Color("#b66245")
var evergreen := Color("#528552")
var linen := Color("#f2dfb7")
var iron := Color("#43585a")
var accent := Color("#df713b")
var shade := Color("#227873")

func build(owner: Streetscape) -> void:
	art = owner
	town = owner.town
	board = owner.board
	if town._has_river():
		_strip(-50,town._river_center()-town._river_half())
		_strip(town._river_center()+town._river_half(),50)
	elif board.tour.feature=="palm":
		_strip(-50,50,-3.95,3.95)
		for pt in board.centers:
			_strip(pt.z-2.59,pt.z+2.59,3.95,50)
			_strip(pt.z-2.59,pt.z+2.59,-50,-3.95)
	else:
		_strip(-50 if board.tour.water==null else float(board.tour.water)+1.8,50)
	_arrival_curbs()
	_layout(board.tour.name)
	_grounds()

# Give each local rush a physical source on the inbound curb. Use the
# tangent of the playable street, with the driver's side of the road
# preferred. A steep section or sightline can move the stop up the block.
func _arrival_curbs() -> void:
	var lanes: Array = board.city.service[1]
	# The SMART Tunnel diversion uses the upper deck. Place the passenger
	# stop at the surface portals, clear of the reversible ramp.
	if board.tour.feature=="smart": lanes=[3,0,4,0,5,0]
	var used := {}
	for index in [0,2,4]:
		var lane: int = lanes[index]
		if used.has(lane): continue
		used[lane] = true
		for distance in [2.7,4.6,1.6,6.4]:
			var p := board.stop_for(lane)-float(distance)
			var origin := board.world(lane,p)
			if absf(origin.y)>0.05: continue
			var tangent := board.heading_at(lane,p)
			if absf(tangent.y)>0.04: continue
			var normal := tangent.cross(Vector3.UP).normalized()
			var built := false
			for side in ([-1,1] if board.tour.left else [1,-1]):
				var at: Vector3 = origin+normal*side*2.09
				if not town._visible_scenery(at): continue
				var facing: Vector3 = -normal*side
				var yaw := atan2(facing.x,facing.z)
				var size := Vector2(2.28,1.08)
				if not _clear(at,size,yaw,1.08): continue
				var stop := art.site("Arrival"+str(lane),at,size,1.08,yaw)
				if not stop: continue
				_curb_detail(stop)
				built = true
				break
			if built: break

func _curb_detail(stop: Node3D) -> void:
	var tint: Color = Color(board.tour.colors[0]) if board.tour.has("colors") else town.pavement_color.darkened(0.27)
	var use := "stop"
	match board.tour.name:
		"Barcelona","Marrakesh","Mae Klong","Amsterdam","Kathmandu","Panama City","Chongqing": use="cart"
		"San Francisco","Nikkō","Agra","Kyoto","Tunis","Seoul","Vienna","Lima","Washington DC","Mexico City","Paris","Abu Dhabi","Reykjavík": use="planters"
		"Rio de Janeiro","Chicago","Atlantic Road","Rotterdam","Monte Carlo","Harderwijk","Auckland","Dubai","Copenhagen","Prague","Budapest","Havana","Zanzibar","Tahiti","Cartagena","Queenstown","Hạ Long": use="rail"
		"Brusio","Sani Pass","Port Campbell","Nazca","Banff","Kruger","Milford Road","Petra","Chichén Itzá","Machu Picchu","Beijing","Siem Reap","Victoria Falls","Grand Canyon","Mount Fuji","Cappadocia","Iguazú","Rapa Nui","Bali","Niagara Falls": use="lookout"
		"New York","Tokyo","Las Vegas","Los Angeles","Buenos Aires","Berlin","Moscow","Accra","Rome","Athens","Singapore","Gibraltar","Shanghai","Santiago": use="pickup"
		"Melbourne","Bogotá","Toronto","London","Vancouver","Swindon","Dunedin","New Orleans","São Paulo": use="cycle"
	var paving := town.pavement_color if use!="lookout" else town.ground_color.darkened(0.12)
	town.box(stop,Vector3(0,0.052,0),Vector3(2.27,0.06,1.07),paving)
	match use:
		"cart":
			town.box(stop,Vector3(-0.38,0.33,-0.12),Vector3(1.16,0.36,0.52),clay)
			for j in 3:
				town.box(stop,Vector3(-0.76+0.38*j,0.54,-0.12),Vector3(0.35,0.15,0.48),[tint,evergreen,linen][j])
			for x in [-0.8,0.04]: town._cylinder(stop,Vector3(x,0.22,0.14),0.15,0.07,iron,8).rotation.x=PI/2
		"planters":
			for side in [-1,1]:
				town.box(stop,Vector3(side*0.74,0.21,-0.15),Vector3(0.76,0.29,0.51),linen)
				for k in 3:
					var pos := Vector3(side*0.74+(k-1)*0.21,0.37,-0.15)
					town._ellipsoid(stop,pos,Vector3(0.28,0.28,0.41),town.tree_colors[k])
					town.box(stop,pos+Vector3.UP*0.14,Vector3(0.15,0.14,0.13),Color("#df6483") if k%2 else linen)
		"rail","lookout":
			var post := clay if use=="lookout" else iron
			for i in 4: town.box(stop,Vector3(i*0.68-1.02,0.29,-0.44),Vector3(0.08,0.53,0.1),post)
			town.box(stop,Vector3(0,0.56,-0.44),Vector3(2.25,0.08,0.1),post)
			if use=="lookout":
				town.box(stop,Vector3(-0.68,0.39,-0.12),Vector3(0.09,0.64,0.09),iron)
				town.box(stop,Vector3(-0.68,0.73,-0.12),Vector3(0.25,0.22,0.39),linen).rotation.x=0.23
		"cycle":
			for i in 3:
				var x := -0.83+i*0.39
				for z in [-0.26,0.22]:
					town._cylinder(stop,Vector3(x,0.21,z),0.14,0.04,iron,8).rotation.z=PI/2
				town.box(stop,Vector3(x,0.34,0),Vector3(0.08,0.08,0.52),tint)
				town.box(stop,Vector3(x,0.44,0.22),Vector3(0.08,0.24,0.06),iron)
				town.box(stop,Vector3(x,0.58,0.22),Vector3(0.25,0.05,0.05),iron)
		"pickup":
			var strip := Color("#efae24") if board.tour.feature=="times" else linen
			for j in 6: town.box(stop,Vector3(j*0.36-0.90,0.088,0.43),Vector3(0.28,0.02,0.17),strip)
			town.box(stop,Vector3(-0.86,0.57,-0.26),Vector3(0.07,1,0.07),iron)
			town.box(stop,Vector3(-0.86,0.91,-0.26),Vector3(0.46,0.28,0.1),strip)
		_:
			town.box(stop,Vector3(-0.31,0.56,-0.39),Vector3(1.53,0.96,0.08),shade)
			town.box(stop,Vector3(-0.31,1.01,-0.08),Vector3(1.58,0.11,0.79),tint)
			town.box(stop,Vector3(-0.31,0.27,-0.21),Vector3(1.47,0.11,0.26),linen)
	if use!="planters": Streetscape.person(town,stop,Vector3(0.79,0.09,0.17),tint)

func _strip(z0: float,z1: float,x0 := -50.0,x1 := 50.0) -> void:
	land.append(PackedVector2Array([Vector2(x0,z0),Vector2(x1,z0),Vector2(x1,z1),Vector2(x0,z1)]))

func _paint(poly: PackedVector2Array, color: Color, y: float) -> void:
	for domain in land:
		for part in Geometry2D.intersect_polygons(poly,domain):
			if part.size()>2:
				var surface := town._flat_patch(part,y,color)
				if color in [Color("#40adad"),Color("#438da8"),Color("#4bafbf"),Color("#70a697")]:
					surface.set_meta("weather_surface",TownConditions.Surface.WATER)

func _points(coords: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in range(0,coords.size(),2):
		result.append(Vector2(coords[i],coords[i+1]))
	return result

func _band(path: PackedVector2Array,width: float,tint: Color,y: float) -> void:
	for poly in Geometry2D.offset_polyline(path,width*0.5,Geometry2D.JOIN_SQUARE,Geometry2D.END_SQUARE):
		if y<0:
			town._flat_patch(poly,y,tint).set_meta("weather_surface",TownConditions.Surface.WATER)
		else:
			_paint(poly,tint,y)

func _plaza(x: float,z: float,rx: float,rz: float,edge: String,inside: String,n := 12) -> void:
	for ring in range(2):
		var points := PackedVector2Array()
		for i in range(n):
			var angle := (i+0.5)*TAU/n
			points.append(Vector2(x,z)+Vector2(cos(angle),sin(angle))*Vector2(rx,rz)*(1.0-ring*0.14))
		_paint(points,Color(edge if ring==0 else inside),0.002+ring*0.0018)

func _colors(a: String,b: String,c: String) -> void:
	accent=Color(a)
	shade=Color(b)
	evergreen=Color(c)

# Entrances follow the actual reserved plots even on a differently framed board.
func _entrance(i: int,style: String,width: float,to: Array) -> void:
	var anchor: Vector3 = art.footprints[i].position
	_walk(style,width,[anchor.x,anchor.z]+to)

# Follow the outer sidewalks of the actual streets, including bends.
# A short path from each entrance ends at the nearest sampled sidewalk.
func _district_paths() -> void:
	var colors: Array = board.tour.colors
	_colors(colors[0],colors[1],colors[2])
	var style: String = board.tour.walk
	var outer := "flowers"
	match board.tour.kind:
		"city","works": outer = "tactile" if style != "tactile" else "arcade"
		"farm","forest": outer = "ridge" if style != "ridge" else "hike"
		"coast": outer = "palm" if style != "palm" else "pier"
		"shops","homes": outer = "terrace" if style != "terrace" else "tile"
	if board.tour.plan == "quay":
		_surf(0.6)
		var z := float(board.tour.water)+2.7
		_walk(style,1.35,[-32,z,32,z])
	var paths := PackedVector3Array()
	for lane in board.lane_count():
		if board.tour.roads[lane][0]=="T": continue
		var limits := town._road_limits(lane)
		for side in [-1,1]:
			if board.tour.roads[lane][2] and (side == 1) == board.tour.left: continue
			var line := []
			var p := maxf(-34,limits.x)
			while p <= minf(52,limits.y):
				var at := board.world(lane,p) + board.heading_at(lane,p).cross(Vector3.UP)*float(side)*2.55
				if absf(at.y)<0.1 and art._land(at,0.4):
					line.append_array([at.x,at.z])
					paths.append(at)
				elif not line.is_empty():
					if line.size()>=4: _walk(outer,0.92,line)
					line=[]
				p+=2.1
			if line.size()>=4: _walk(style if lane==0 else outer,0.92,line)
	for index in 2:
		var lot := art.footprints[index]
		if lot.position.y < -0.2 or lot.role in ["Erasmusbrug","GoldenGate","ChainBridge","ValleySwingBridge","Horseshoe","Iguazu","Falls","CharlesBridge","CanalLocks"]: continue
		var door: Vector3 = lot.position+Vector3.BACK.rotated(Vector3.UP,lot.yaw)*(lot.size.y*0.5+0.45)
		var closest := door
		var best := INF
		for candidate in paths:
			var dist := door.distance_squared_to(candidate)
			if dist < best:
				best=dist
				closest=candidate
		if best>0.04 and best<INF:
			_entrance(index,style,1.25,[door.x,door.z,closest.x,closest.z])

func _layout(city: String) -> void:
	if board.tour.has("walk"):
		_district_paths()
		return
	match city:
		"Barcelona":
			_colors("d95831","197f75","719642")
			_plaza(8.8,-11.7,5.3,4.8,"bb996e","99ad69",8)
			_entrance(0,"garden",1.6,[8.8,-6,5.2,-3.8])
			_entrance(1,"rambla",2.4,[-13,9,-8,3.8])
			for x in [-7.4,0,7.4]:
				_walk("terrace",1.2,[x-2.8,2.52,x+2.8,2.52])
				_walk("garden",1.1,[x-2.8,-2.52,x+2.8,-2.52])
		"Rio de Janeiro":
			_colors("e75e42","158da0","629243")
			_surf(0.4)
			_entrance(0,"hike",1.2,[-13,14,-8,12,-6.1,9,-4.4,7.1])
			_walk("palm",1.8,[-21,2.45,21,2.45])
			_plaza(-5,8,5.9,4.7,"86ad61","629955")
			_walk("terrace",1.35,[-9,5,-3,5,-2,3])
		"Tokyo":
			_colors("ee375b","147fba","638748")
			_plaza(3,-9,9,5,"849198","b5b5b0",8)
			_entrance(0,"tactile",1.75,[4.2,-11,2.7,-9,2.7,8])
			_entrance(1,"arcade",2,[-7,9,-2.7,9,-2.7,-9])
			_walk("tactile",1.8,[-17,-3.36,16,-3.36])
			_walk("arcade",2,[-17,3.4,17,3.4])
		"Cape Town":
			_colors("d7473f","12a6a4","438758")
			_plaza(5,-4,8.1,6.8,"88ae65","7ea662")
			_entrance(0,"hike",1,[7,-9,8,-6,5,-2,1,-2])
			_walk("fans",2.3,[-17,4,-7,3,-3,1,3,-4,9,-4,14,-2])
			_entrance(1,"terrace",1.4,[-6,8,0,8])
		"Chicago":
			_colors("bf573e","307795","598d61")
			_entrance(0,"steps",1.9,[6.1,-6.9])
			_walk("riverwalk",1.52,[-21,-6.98,21,-6.98])
			_walk("terrace",1.57,[-21,-1.18,21,-1.18])
			_entrance(1,"platform",1.9,[-7,8,-6,3,10,3])
		"Melbourne":
			_colors("dfae38","187865","648938")
			_entrance(0,"arcade",1.6,[11.6,-10.2,6,-10.2,6,-7])
			_entrance(1,"platform",1.75,[-5,9,-2,6,-2,1])
			_walk("terrace",1.8,[-10,-3.9,3,-3.9,5,-2,8,-2,12,-4])
			_walk("garden",1.4,[1.9,-11,1.9,8])
		"Dunedin":
			_colors("b54839","2d766b","488853")
			_plaza(0,0,6.2,4.6,"a18267","78a455",8)
			_walk("terrace",1.5,[-10,-2,-4,-2,-2,-3,2,-3,4,-2,11,-2])
			_walk("garden",1.4,[-11,2,-4,2,-2,3,2,3,4,2,10,2])
			_walk("rambla",0.8,[-5.4,0,5.4,0])
			_entrance(0,"steps",2,[7,-7,3,-3])
			_entrance(1,"rambla",1.6,[-7,8,-3,3])
		"Buenos Aires":
			_colors("e8a821","529fa6","7168a2")
			_plaza(9,-9,6.5,4.8,"a29481","d3c9ac",8)
			_entrance(0,"rambla",2,[8.1,-8,8.1,6])
			_entrance(1,"garden",2.3,[-7.8,7,-7.8,-8])
			_walk("platform",1.6,[-16,-2.8,17,-2.8])
			_walk("garden",1.6,[-14,2.5,11,2.5])
		"Lisbon":
			_colors("ffc13a","277492","679444")
			_entrance(0,"steps",1.6,[6,-7,3,-7,3,2,1,3,-2,3])
			_entrance(1,"tile",2.2,[-6,8,-1,7,5,7])
			_walk("tile",1.9,[-7,-1.5,-1,-1.5,-1,6])
			_walk("terrace",1.7,[7,-5,7,4,4,7])
		"Marrakesh":
			_colors("bf4228","167e73","728841")
			_plaza(0,0,4.8,4.1,"bc8151","e1a868",8)
			_entrance(0,"palm",2,[7,-7,1,-6,1,-1])
			_entrance(1,"souk",2.25,[-8,13,-6,6,-1,2,-1,-2])
			_walk("souk",2.1,[-15,6.8,11,6.8])
			_walk("terrace",1.6,[-9,-2,8,-2])
		"San Francisco":
			_colors("cf517a","935795","488449")
			_entrance(0,"flowers",2,[5,-7,4,-4,1,-2,1,1,-0.5,5,-2,8])
			_walk("steps",1.3,[-1,-9,-1,-5,-4,-2,-4,3,-6,7])
			_walk("hike",1.2,[-8,6,-8,4,-7,2,-3,-1])
			_walk("flowers",1.6,[-8,-4,-4,-4,-1,-6])
		"Paris":
			_colors("c74836","286e59","537b3f")
			_plaza(0,-8,6,5.7,"bcaa8b","d9cbb0",16)
			_entrance(0,"garden",2.4,[0,-8,-10,-2])
			_entrance(1,"rambla",2.4,[-7,8,-2,4,-2,-6])
			_walk("terrace",1.6,[2,-7,2,9])
			_walk("garden",1.65,[-16,2.25,13,2.25])
		"Seattle":
			_colors("d66343","286568","427764")
			_entrance(0,"garden",1.8,[4,-7,2.3,-4,2.3,8])
			_entrance(1,"pier",2.1,[-7,8,-5,4,-2,3,-2,-8])
			_walk("pier",1.9,[-17,8.4,7,8.4])
			_walk("platform",1.7,[-12,3,12,3])
		"Rotterdam":
			_colors("e8b72a","227497","59845b")
			_entrance(0,"pier",2.1,[7,-6,3,-5,-2,-2,-12,-2])
			_entrance(1,"cycle",1.3,[-12,14,-8,9,-4,5,9,7])
			_walk("cycle",1.4,[-18,2.1,14,2.1])
			_walk("arcade",1.4,[2,-8,2,8])
		"Dubai":
			_colors("d48e4b","288d91","719c46")
			for side in [-1,1]:
				_walk("palm",1.55,[side*2.46,-24,side*2.46,24])
			for pt in board.centers:
				_walk("pool",1.1,[-18,pt.z+1.95,20,pt.z+1.95])
				var start := 5.0 if pt.z<=0 else -13.0
				_walk("terrace",1.16,[start,pt.z-1.92,start+8,pt.z-1.92])
			_islands()
		"Mumbai":
			_colors("ecac28","296c8d","487d4b")
			_entrance(0,"palm",2.3,[6,-8,3,-7,2,-3,2,5])
			_entrance(1,"platform",2.1,[-12,12,-10,6,-6,3,7,3])
			_walk("souk",1.7,[-15,-2.4,14,-2.4])
			_walk("garden",1.3,[-5,-10,-5,9])
		"Atlantic Road":
			_colors("b24130","466e75","597768")
			_entrance(0,"pier",1.5,[6,-9,3,-9,-14,-9])
			_entrance(1,"hike",1,[-7,10,-3,7,-5,4,-4,0])
			_walk("tide",2.3,[-24,-1.4,-7,-1.4,-4,-0.1,0,-1,5,0,13,-1.2,24,-1.2])
			_walk("tide",2.7,[-18,-12,-7,-10,-2,-13,8,-13,17,-11,32,-16])
		"Auckland":
			_colors("d4513d","307f9d","41795a")
			_entrance(0,"garden",1.7,[6,-10,4,-6,2,-4,2,6])
			_entrance(1,"pier",2.2,[-8,11,-3,11,-2,7])
			_walk("pier",1.5,[-18,10.6,11,10.6])
			_walk("cycle",1.3,[-13,4,-2,4,2,3,14,3])
		"La Paz":
			_colors("d54a32","308593","77985a")
			_plaza(10,-11,8,6,"a38561","937355")
			_entrance(0,"ridge",3,[5,-8,3,-9,-2,-7,-8,-9])
			_entrance(1,"steps",1.9,[-7,10,-7,8,-4,8,-2,5,-2,-3])
			_walk("souk",1.7,[-10,3,0,3,5,2,14,2])
			_walk("steps",1.6,[5,-8,5,1,8,4])
		"Chongqing":
			_colors("cf4739","288fa1","538858")
			_entrance(0,"platform",2.1,[7,-9,7,-5,2,-3,-8,-3])
			_entrance(1,"steps",1.7,[-12,12,-9,12,-9,8,-7,6,-7,2,1,2])
			_walk("garden",2,[-2,-9,-2,2,0,4,3,4,8,7])
			_walk("arcade",1.6,[2,-5,2,11])
		"Brusio":
			_colors("ca403b","426e67","447351")
			_plaza(4,-3.4,5,3.6,"91ab61","aab86d")
			_entrance(0,"hike",0.9,[3,-1,-2,1,-4,5,-6,6,-8,11])
			_walk("stream",2.2,[-23,24,-12,10,-7,6,-6,0,-3,-4,-5,-9,0,-13,12,-29])
			_walk("ridge",3,[0,-14,4,-10,10,-9,12,-6,16,-4])
			_walk("garden",1.3,[-11,9,-4,9,-2,7,2,7])
		"Sani Pass":
			_colors("ab542d","805a3f","788246")
			_plaza(6,-4,5,3.8,"bb8b4d","cfab68",9)
			_walk("ridge",4.6,[-18,9,-10,8,-7,7,-4,2,-3,-4,3,-9,6,-14,19,-16])
			_walk("ridge",3.6,[-6,16,-1,12,3,5,7,3,9,-2,14,-7])
			_entrance(0,"hike",1,[3,-3,1,-1,-2,3,-6,3.4])
			_walk("wash",1.5,[-16,14,-10,10,-6,10,-2,6,2,4,4,0,8,-1,11,-5])
		"Nikkō":
			_colors("bc4326","915331","c55529")
			_entrance(0,"stream",2.5,[6,-9,5,-6,1,-4,-1,1,-5,3,-5,7,-10,12])
			_entrance(1,"hike",1,[-7,9,-7,6,-4,2,-2,-2,4,-6,8,-7])
			_walk("ridge",3.2,[-3,-16,1,-11,6,-12,11,-9,13,-4])
			_walk("garden",1.7,[-12,2,-4,2,0,3,9,3])
		"Monte Carlo":
			_colors("d65040","35796e","367456")
			_plaza(5,-5,5.2,4.8,"a5897d","e0b996",16)
			_entrance(0,"flowers",1.5,[5,-3,2,-2,0,-2,-3,0,-6,0])
			_entrance(1,"pier",1.7,[-7,9,-5,8,1,8])
			_walk("palm",1.7,[-14,4.5,13,4.5])
			_walk("terrace",1.5,[-8,8,-8,-2,-4,-5])
		"Toronto":
			_colors("cf3733","326d75","629246")
			_entrance(0,"arcade",2,[5,-10,2.7,-10,2.7,8])
			_entrance(1,"platform",2,[-8,9,-3,9,-3,-7.2])
			_walk("platform",1.7,[-16,-5.3,18,-5.3])
			_walk("terrace",1.6,[-15,3,15,3])
		"Dakar":
			_colors("eabc39","218ba9","4e873f")
			_plaza(-11,9,6,5,"c9834f","ddac6e")
			_entrance(0,"steps",2.4,[-9,6,-4,3,0,3])
			_entrance(1,"platform",2.5,[7,-5,4,-3,-13,-3])
			_walk("souk",2.1,[-16,3,11,3])
			_walk("palm",1.6,[3,-10,3,8])
		"Bogotá":
			_colors("bd383c","16746b","43844f")
			_entrance(0,"hike",1.4,[-9,10,-4,9,-1,6,4,6])
			_entrance(1,"platform",2,[7,-6,-4,-6])
			_walk("cycle",1.8,[-16,7,-6,7,-2,3,-2,-2,1,-7,2,-12])
			_walk("garden",1.4,[-12,1,0,1,3,0,11,0])
		"Hong Kong":
			_colors("dc3654","269881","497659")
			_entrance(0,"tactile",1.6,[6,-6,6,3,2,7,-6,9])
			_entrance(1,"pier",2.1,[-7,11,-6,7,-6,3])
			_walk("platform",1.48,[-18,-1.8,14,-1.8])
			_walk("arcade",1.75,[-18,2.8,15,2.8])
		"Addis Ababa":
			_colors("439456","386fa7","5a8859")
			_entrance(0,"garden",2.7,[9,-9,6,-7,4,-3,-10,-3])
			_entrance(1,"platform",2.3,[-10,9,-7,6,-5,3,11,3])
			_walk("steps",1.6,[-3,-11,-3,8])
			_walk("souk",1.3,[4,-8,4,10])
		"Mae Klong":
			_colors("169989","d14d3e","5a883d")
			_plaza(8,-9,6,4.8,"c4a67b","deb882")
			_entrance(0,"tile",1.9,[6,-6,6,3])
			_entrance(1,"souk",1.75,[-8,10,-6,8,-6,-2])
			_walk("souk",1.8,[-18,-2.1,18,-2.1])
			_walk("souk",1.8,[-18,-6.35,18,-6.35])
			_walk("palm",1.4,[-11,2.8,12,2.8])
		"Port Campbell":
			_colors("a35833","74874f","798748")
			_surf(1.3)
			_entrance(0,"ridge",4,[-11,12,-6,11,-3,7,1,6,7,5])
			_walk("hike",1.4,[-20,-4,-11,-5,-7,-3,-1,-4,4,-5,8,-3,15,-4])
			_walk("hike",1.2,[-15,17,-9,10,-5,9,-3,4,3,3,5,-4])
		"Nazca":
			_colors("b06a3b","85462d","bb8641")
			_walk("wash",3.6,[-23,9,-12,6,-9,1,-5,-2,-1,-10,6,-13,10,-17])
			_walk("ridge",3.7,[-8,19,-3,11,3,5,6,4,11,-1,16,-7])
			_entrance(0,"trace",1.5,[1,3,-7,10.3])
			_walk("trace",2.6,[-16,12,6,-4,15,-8])
		"Banff":
			_colors("c84c33","357978","2c644e")
			_entrance(0,"stream",3.7,[11,-11,9,-7,4,-6,-1,-7,-6,-4,-10,1,-10,7,-15,11,-21,17,-26,22,-41,32])
			_entrance(1,"hike",1.3,[-7,11,-7,6,-2,5,0,3,0,-3,5,-5,8,-4,15,-10])
			_walk("ridge",5.6,[-3,-16,3,-12,8,-13,15,-17,21,-14])
			_walk("garden",1.45,[-14,10,-6,10,-3,9,4,9])
		"Kruger":
			_colors("b17539","887444","647c34")
			_plaza(6,-8,6.7,4.7,"c69846","d7af60",9)
			_plaza(-7,11,7.7,4.2,"ceb463","bda34f",10)
			_walk("wash",4.7,[-20,14,-14,13,-10,9,-5,7,-4,3,0,1,3,-3,5,-4,7,-9,13,-12,18,-18])
			_walk("stream",1.35,[17,-17,12,-12,11,-8,7,-5,4,-5,3,-3,2,-2])
			_entrance(0,"spoor",1.1,[-6,9,-1,6,3,4,5,1,3,-4,9,-9])
		"Milford Road":
			_colors("678370","2c5862","356858")
			_entrance(0,"stream",3.35,[7,-10,3,-7,4,-3,2,1,-3,4,-5,8,-10,9,-13,14,-17,17])
			_walk("ridge",6.8,[-9,-14,-5,-9,-1,-10,6,-17,10,-16,15,-9,19,-6])
			_walk("ridge",5.2,[-17,3,-13,4,-9,2,-4,0,-3,-6])
			_entrance(1,"hike",1.1,[-14,11,-8,8,-3,8,1,5,2,2,6,-3,6,-9])
		"Guanajuato":
			_colors("e98625","17a39b","708d47")
			_plaza(4,-6,5.2,4.9,"ab6a4b","deab69",8)
			_entrance(0,"tile",1.8,[4,-5,2,-2,-2,-2,-5,1])
			_entrance(1,"steps",1.7,[-8,7,-6,7,-6,5,-2,5,-2,-2])
			_walk("terrace",1.7,[-11,4,0,4,4,6,11,6])
			_walk("flowers",1.6,[7,-9,7,2,4,5])
		"New York":
			_colors("dc3244","2481b4","547c4e")
			_paint(_points([-4.6,10,-4.6,-10,-1.3,-10,-1.3,-3]),Color("#b05950"),0.004)
			_entrance(0,"arcade",2.4,[2.2,-10,2.2,10])
			_entrance(1,"rambla",2.3,[-12,10,-5,6,-3,2,-3,-11])
			_walk("terrace",1.76,[-18,4,12,4])
			_walk("tactile",1.7,[-15,-4,13,-4])
		"Adelaide":
			_colors("a52e3b","315b78","538644")
			_plaza(6,-7,9,6.7,"86a953","73a161",16)
			_walk("stream",3.5,[-42,26,-31,20,-23,14,-17,11,-12,8,-8,8,-2,6,6,7,13,10])
			_entrance(0,"fans",2.8,[6,-8,3,-3,-6,-3,-12,-6])
			_entrance(1,"fans",2,[-10,12,-5,10,-2,4,3,2])
			_walk("garden",1.3,[-15,5,-4,3,5,4,13,6])
			_walk("cycle",1.3,[-32,25,-23,20,-15,19,-2,13])
			_walk("garden",2.4,[2,-22,14,-21,19,-16,26,-13])
		"Cairo":
			_colors("bf6941","287e84","658346")
			_entrance(0,"palm",2,[9,-10,6,-8,2,-4,-9,-4])
			_walk("tide",4.8,[-38,3,-19,1,-9,3,0,3.6,7,3.6,19,5,33,3])
			_walk("riverwalk",1.7,[-17,-1,-8,1,0,1.45,9,1.45,17,3])
			_entrance(1,"ridge",3.3,[-7,13,-1,14,3,11,11,10])
		"Lagos":
			_colors("efae24","306b78","4a7b42")
			_entrance(0,"platform",2.7,[9,-7,4,-3,-14,-3])
			_entrance(1,"arcade",2.4,[-9,12,-3,9,-3,-5])
			_walk("platform",2.4,[-18,3.3,14,3.3])
			_walk("souk",1.8,[3.3,-10,3.3,10,-8,10])
		"Singapore":
			_colors("df6957","339796","468646")
			_plaza(6,-8,6,5.6,"87b069","5a9655",16)
			_entrance(0,"garden",2.7,[3,-6,1,-3,-2,-2,-5,-3,-8,-6])
			_entrance(1,"platform",2.1,[-7,8,-7,4,11,4])
			_walk("pool",1.9,[-12,6,-5,6,-1,8,8,8])
			_walk("palm",1.8,[-12,-1,-5,0,4,0,8,-5])
		"São Paulo":
			_colors("cf4e43","3d88a7","407746")
			_entrance(0,"cycle",1.5,[6,-11,2,-8,2,1,-1,4,-1,9])
			_entrance(1,"steps",1.8,[-14,14,-11,14,-11,9,-7,9,-7,0])
			_walk("terrace",2.2,[-18,2.5,-8,2.5,-3,0,6,0,11,-3])
			_walk("garden",1.7,[-18,-2.5,15,-2.5])
		"Harderwijk":
			_colors("d3613f","347687","658c49")
			_entrance(0,"cycle",1.4,[9,-10,4,-9,3,-7,3,-2,-10,-2])
			_entrance(1,"pier",1.8,[-6,9,4,9])
			_walk("cycle",1.4,[-17,2.1,17,2.1])
			_walk("flowers",1.9,[-13,7,-4,7,3,7])
		"London":
			_colors("bb3933","2c6f67","618240")
			_plaza(10,-18,7.5,6.1,"978875","81a555")
			_entrance(0,"garden",2,[7,-14,3,-11,3,-3])
			_entrance(1,"terrace",1.7,[-10,12,-5,10,-3,6,-3,3])
			_walk("riverwalk",2.4,[-25,-3.6,25,-3.6])
			_walk("pier",2.05,[-25,3.5,25,3.5])
			_walk("arcade",1.65,[-10,-11,14,-11])
		"Gibraltar":
			_colors("cc5544","368790","548347")
			_entrance(0,"ridge",4.2,[-5,10,-1,11,4,8,12,9])
			_entrance(1,"apron",2.8,[17,-3.6])
			_walk("apron",1.9,[-19,2.9,19,2.9])
			_walk("tide",5,[-16,-11,-2,-11,6,-14,14,-11,21,-11])
		"Springfield":
			_colors("d04a38","209889","809a4c")
			_entrance(0,"apron",2.8,[5,-9,3,-7,3,8])
			_entrance(1,"apron",2.5,[-10,10,-9,7,-9,-3])
			_walk("garden",1.55,[-17,-3,15,-3])
			_walk("terrace",1.8,[-15,8,9,8])
		"Kuala Lumpur":
			_colors("d45e34","229591","377d52")
			_plaza(9,-13,7,6,"79b26c","509653",16)
			_entrance(0,"pool",2.5,[6,-10,2,-10,-3,-7,-6,-8])
			_entrance(1,"palm",1.85,[-15,14,-9,10,-7,4,-7,-5])
			_walk("stream",2.9,[-35,20,-19,9,-10,5,-7,2,-3,1,2,-2,8,-2,14,-7])
			_walk("garden",1.8,[-14,8,-4,4,1,2,6,1,16,-6])
		"Swindon":
			_colors("b04b36","3f7068","689344")
			_entrance(0,"platform",2.15,[7,-8,2,-8,2,-4])
			_entrance(1,"pier",1.4,[-9,9,-5,7,2,7])
			_walk("cycle",1.32,[-14,3,-3,3,2,2,12,2])
			_walk("garden",1.45,[-13,-2,13,-2])

# Border, centre material, spacing. Two superimposed bands keep joins at
# bends continuous and let the real road and curb surfaces mask the ends.
const SURFACES := {
	"garden":["719552","d1bd92",2.28], "flowers":["5e8347","85a95e",1.57],
	"terrace":["b68e71","ddbf94",2.48], "rambla":["b88d71","e2cdac",2.35],
	"tactile":["8c9699","e3ad40",1.94], "arcade":["898887","bfb3a4",2.50],
	"steps":["ac8c71","d7bd94",1.36], "tile":["53595a","f4e3c4",1.37],
	"platform":["7c8e89","b2b9ad",2.34], "souk":["b77545","da9d61",1.73],
	"palm":["749756","a8b86b",2.31], "cycle":["dcc8a3","b85a45",2.14],
	"fans":["a38264","d5bf96",1.91], "riverwalk":["857d6e","c6ae8b",2.15],
	"pier":["785850","b88b63",1.78], "apron":["8c8d7d","a5a69b",1.5],
	"hike":["958656","d6ba7f",2.46], "pool":["e4ce9b","4bafbf",2.9],
	"stream":["488377","40adad",1.74], "tide":["63bfbf","438da8",2.6],
	"ridge":["787f6e","596e62",2.5], "wash":["bd8548","d3a257",2.0],
	"trace":["c68956","f3bd79",3.2], "spoor":["c89f50","e0b867",2.6]
}

func _walk(style: String,width: float,coords: Array) -> void:
	var path := _points(coords)
	var spec: Array = SURFACES[style]
	var rim := Color(spec[0])
	var fill := Color(spec[1])
	var water := style in ["stream","tide","pool"]
	var natural := style in ["hike","stream","wash","spoor","ridge","trace","tide"]
	var y := 0.005+0.0036*route_index
	route_index+=1
	if style=="ridge" and board.tour.feature in ["pass","desert","stacks","viaduct","gondola"]:
		rim=town.ground_color.darkened(0.14)
		fill=rim.darkened(0.11)
	if style=="stream" and board.tour.feature=="safari":
		rim=Color("#849858")
		fill=Color("#70a697")
	if style=="garden":
		rim=evergreen.lightened(0.19)
	if style in ["stream","tide","wash","ridge"] and board.tour.feature not in ["viaduct"]:
		# Form a continuous valley floor with irregular banks. The water,
		# gravel and planting all share the same bends at different widths.
		path = _meander(path,width)
	if water:
		banks.append_array(Geometry2D.offset_polyline(path,width*0.38))
	if natural and style!="trace":
		_band(path,width*1.74,town.ground_color.lerp(rim,0.43),y-0.001)
	_band(path,width,rim,y)
	_band(path,width*(0.15 if style=="tactile" else 0.73),fill,y+0.0013)
	var next := float(spec[2])*0.48
	for k in range(1,path.size()):
		var a := path[k-1]
		var b := path[k]
		var length := a.distance_to(b)
		var along := a.direction_to(b)
		var normal := along.orthogonal()
		var yaw := atan2(-along.y,along.x)
		if style=="trace":
			_band(PackedVector2Array([a,b]),width*0.61,rim,y+0.0025)
			continue
		while next<length:
			var p := a+along*next
			next+=float(spec[2])
			serial+=1
			var side := -1 if serial%2==0 else 1
			if natural:
				p+=along*0.25*sin(serial*1.74)
			if water:
				var glint := p+normal*width*sin(serial*3.8)*0.22
				_band(PackedVector2Array([glint-along*0.28,glint+along*0.28]),0.075,fill.lightened(0.52),y+0.0025)
			if style in ["garden","cycle","flowers","rambla","riverwalk","palm","fans","platform","souk","arcade","terrace","tactile","hike","spoor"] or water:
				p+=normal*width*side*(0.56 if water or natural else 0.33)
			var at := Vector3(p.x,0,p.y)
			if not town._visible_scenery(at): continue
			var detail := style
			if board.tour.has("walk") and serial%3==0 and style in ["terrace","souk","arcade","tile","pier"]:
				detail="garden" if serial%2==0 else "flowers"
			_stop(at,yaw,detail,serial,width)
		next-=length

# Activity beside a walk is a reserved site, with the same clearance and
# visibility constraints as a building. Narrow verges get the low version.
func _stop(at: Vector3,yaw: float,style: String,i: int,w: float) -> void:
	# Leave the four waiting areas free of kiosks and static crowds.
	if board.tour.feature == "shibuya":
		var offset := at - board.centers[1]
		if maxf(absf(offset.x), absf(offset.z)) < 3.9:
			return
	var kind := style
	match style:
		"stream","wash","hike","tide","spoor": kind="bank"
		"pier","riverwalk": kind="rail" if i%4!=0 else ("kiosk" if style=="pier" else "tree")
		"terrace": kind="terrace" if i%3!=1 else "tree"
		"rambla","garden": kind="tree" if i%3!=0 else "seat"
		"arcade","tactile": kind="crowd" if i%3!=1 else ("seat" if style=="tactile" else "kiosk")
		"cycle": kind="racks" if i%3==1 else "tree"
		"pool": kind="palm" if board.tour.feature=="palm" else "flowers"
		"fans": kind="crowd" if i%3!=2 else "kiosk"
		"platform": kind="shelter" if i%2==1 else "crowd"
	# Keep vendors grouped at market walks. Waterfront railings and
	# passenger stops can run a full block without repeating a sales stall.
	if kind in ["kiosk","terrace"]:
		if board.tour.feature in ["times","shibuya","VegasSphere"]: kind="crowd"
		elif board.tour.get("plan","")=="quay": kind="rail" if i%3 else "seat"
		elif i%5 not in [0,1]: kind="seat" if i%2 else "flowers"
	var size := Vector2(1.24,0.82)
	var h := 0.62
	match kind:
		"ridge":
			size=Vector2(2.45,minf(3.1,w))
			h=1.22+0.55*(i%4)
		"tree","palm":
			size=Vector2(1.36,1.36)
			h=1.55+0.16*(i%3)
		"bank":
			size=Vector2(1.0,0.64)
			h=0.39
		"flowers","apron","tile","steps":
			size=Vector2(1.29,w*0.93)
			h=0.31
		"terrace","kiosk","souk","shelter":
			size=Vector2(1.52,1.14)
			h=1.04
		"rail":
			size=Vector2(1.65,0.63)
	if not _clear(at,size,yaw,h):
		if kind=="ridge": return
		if style in ["stream","wash","tide","hike","spoor"]:
			kind="bank"
		elif style in ["palm","flowers","garden","pool"]:
			kind="flowers"
		else:
			kind="crowd"
		size=Vector2(0.83,0.54)
		h=0.32 if kind!="crowd" else 0.57
		if not _clear(at,size,yaw,h): return
	var lot := art.site("Walk"+style.capitalize(),at,size,h,yaw)
	if not lot: return
	var paint := accent if i%3!=1 else shade
	town._shadow(lot,Vector3(0.11,0.036,0.13),size*1.11)
	match kind:
		"bank","flowers":
			for j in range(3):
				var x := 0.25*(j-1)
				var z := 0.11*cos(i+j*4.75)
				var c := evergreen if j!=1 else evergreen.lightened(0.2)
				if style in ["tide","hike","wash","spoor"]: c=town.ground_color.darkened(0.23-0.09*j)
				town._cylinder(lot,Vector3(x,0.105,z),0.157,0.18+0.04*j,c,6)
				if kind=="flowers":
					town.box(lot,Vector3(x,0.258,z),Vector3(0.15,0.1,0.12),paint if j!=1 else linen)
		"tree","palm":
			town.box(lot,Vector3(0,0.07,0),Vector3(0.75,0.12,0.72),evergreen.darkened(0.16))
			town.box(lot,Vector3(0,h*0.37,0),Vector3(0.13,h*0.74,0.13),Color("#856345"))
			if kind=="tree":
				town._ellipsoid(lot,Vector3(0,h-0.53,0),Vector3(1.29,1.07,1.23),evergreen)
				town._ellipsoid(lot,Vector3(0.22,h-0.36,0.17),Vector3(0.79,0.70,0.84),evergreen.lightened(0.12))
			else:
				for j in range(7):
					var a := j*TAU/7.0
					town.box(lot,Vector3(0,h-0.17,0.31).rotated(Vector3.UP,a),Vector3(0.21,0.09,0.64),evergreen.lightened(0.06*(j%3))).rotation=Vector3(0.35,a,0)
		"terrace":
			town._cylinder(lot,Vector3(0,0.34,0),0.32,0.08,linen,8)
			town.box(lot,Vector3(0,0.52,0),Vector3(0.05,0.97,0.05),iron)
			town._cylinder(lot,Vector3(0,0.94,0),0.54,0.12,paint,8)
			town._cylinder(lot,Vector3(0,1.02,0),0.22,0.06,linen,8)
			for s in [-1,1]:
				town.box(lot,Vector3(0.49*s,0.12,0),Vector3(0.24,0.22,0.24),clay)
				Streetscape.person(town,lot,Vector3(0.49*s,0.19,0),shade if s==1 else linen,true)
		"seat","rail","racks":
			for s in [-1,1]:
				town.box(lot,Vector3(s*size.x*0.39,0.22,-0.17),Vector3(0.065,0.44,0.065),iron)
			town.box(lot,Vector3(0,0.43,-0.17),Vector3(size.x,0.06,0.07),iron)
			if kind=="racks":
				for j in range(3):
					town.box(lot,Vector3((j-1)*0.35,0.22,0),Vector3(0.105,0.32,0.56),shade if j==1 else accent)
			elif kind=="seat":
				town.box(lot,Vector3(0,0.21,0),Vector3(1.17,0.09,0.36),clay)
				Streetscape.person(town,lot,Vector3(0.22,0.24,0),paint,true)
			elif i%2==0:
				Streetscape.person(town,lot,Vector3(-0.2,0.04,0.1),paint)
		"apron","tile","steps":
			if kind=="apron":
				town.box(lot,Vector3(0,0.037,0),Vector3(0.06,0.012,size.y),linen)
				town.box(lot,Vector3(0.3,0.09,0),Vector3(0.39,0.11,0.11),paint)
			elif kind=="tile":
				for j in range(3):
					town.box(lot,Vector3((j-1)*0.42,0.041,0),Vector3(0.31,0.018,0.31),iron if j==1 else shade).rotation.y=PI/4
			else:
				for j in range(6):
					var rise := 0.06+j*0.047
					town.box(lot,Vector3((j-2.5)*0.21,0.028+rise/2,0),Vector3(0.208,rise,size.y),linen.darkened(0.036*(j%2)))
		"ridge":
			for j in range(3):
				var rise := h*(0.69+0.15*(j%2)+0.14*sin(i+j))
				var rock := town.ground_color.darkened(0.23+0.07*j)
				var peak := Node3D.new()
				lot.add_child(peak)
				peak.position.x=(j-1)*0.69
				art.call("_faceted_rock",peak,1.1,size.y*0.93,rise,rock,i+j)
		"kiosk","souk","shelter":
			for s in [-1,1]:
				town.box(lot,Vector3(s*0.6,0.48,-0.31),Vector3(0.065,0.96,0.07),iron)
			town.box(lot,Vector3(0,0.94,-0.11),Vector3(1.49,0.105,0.85),paint)
			if kind=="shelter":
				town.box(lot,Vector3(0,0.45,-0.35),Vector3(1.25,0.79,0.05),shade)
				town.box(lot,Vector3(0,0.63,-0.31),Vector3(0.75,0.16,0.05),linen)
			else:
				for j in range(3):
					town.box(lot,Vector3((j-1)*0.44,0.2,-0.1),Vector3(0.41,0.38,0.52),clay)
					town.box(lot,Vector3((j-1)*0.44,0.413,-0.1),Vector3(0.37,0.06,0.42),[evergreen,Color("#eca725"),accent][j])
					town.box(lot,Vector3((j-1)*0.44,1.0,-0.11),Vector3(0.19,0.028,0.86),linen)
			Streetscape.person(town,lot,Vector3(0.24,0.04,0.42),shade)
		"crowd":
			for j in range(2 if size.x<1 else 4):
				Streetscape.person(town,lot,Vector3((j%2-0.5)*0.35+(0.26 if j>1 else 0.0),0.039,0.25*(j/2)-0.08+0.07*sin(j+i)),[shade,accent,linen,iron][j])

func _clear(at: Vector3,size: Vector2,yaw: float,h: float) -> bool:
	return art.conflicts(at,size,yaw,h).is_empty() and not art._hides_approach(at,size,yaw,h)

# Wind-driven wave sets reach the full width of each beach. Port Campbell
# has larger broken water and a rougher edge than the swimming beach.
func _surf(swell: float) -> void:
	var coast := float(board.tour.water)
	for row in range(5):
		var points := PackedVector2Array()
		for i in range(-48,49):
			points.append(Vector2(i,coast-0.9-row*2.08+swell*(0.39*sin(i*0.64+row)+0.22*cos(i*1.38)+0.3*sin(i*0.4+row))))
		_band(points,2.18,Color("#7acdc4").lerp(Color("#38859e"),row/6.0),-0.235+row*0.002)
		for k in range(1+row*2,92,11 if row<2 else 19):
			_band(points.slice(k,k+2+(k+row*2)%3),0.08+swell*0.09,Color("#daefdc"),-0.216)

	if board.tour.get("plan","")=="quay":
		_harbour(coast)
	if board.tour.feature=="rio":
		for pos in [Vector3(11,-0.17,-21),Vector3(16,-0.17,-23),Vector3(22,-0.17,-21.5)]:
			town.box(town,pos,Vector3(1.9,0.31,0.56),linen)
			town.box(town,pos+Vector3.UP*0.94,Vector3(0.052,1.99,0.052),iron)
			for k in range(6):
				town.box(town,pos+Vector3(0.098*(6-k),0.41+k*0.264,0),Vector3(0.18*(6-k),0.269,0.055),accent if k==2 else linen)

# Keep the near bank continuous between the side streets. The far bank
# of the Grand Canal starts at the opposite end of the Rialto steps.
func _harbour(coast: float) -> void:
	var feature: String = board.tour.feature
	var focal := art.footprints[0]
	var companion := art.footprints[1]
	var gap: float = focal.position.x if focal.position.y<0 else float(companion.position.x) if companion.position.y<0 else 7.0
	if feature=="TahitianPeaks": gap=companion.position.x
	for i in range(-16,23):
		var x := i*1.59
		if absf(x-gap)<2.2 or feature=="ClockGate": continue
		var base := Vector3(x,0,coast+0.24)
		if feature=="Capitolio":
			town.box(town,base+Vector3.UP*0.23,Vector3(1.61,0.51,0.46),linen)
			if i%3==0: Streetscape.person(town,town,base+Vector3.UP*0.49,shade,true)
		elif feature=="Rialto":
			town._cylinder(town,base+Vector3(0,0.24,-0.6),0.117,1.24,clay,8)
			town._cylinder(town,base+Vector3(0,0.82,-0.6),0.135,0.18,linen,8)
		else:
			town.box(town,base+Vector3.UP*0.27,Vector3(0.09,0.54,0.11),iron)
			town.box(town,base+Vector3.UP*0.52,Vector3(1.60,0.08,0.08),iron)
		if i%4==1: Streetscape.person(town,town,base+Vector3(0,0.04,0.66),accent)
	if feature=="Rialto":
		var far: float = coast-focal.size.x-0.12
		for row in range(1,5):
			for column in range(-1,10):
				var x := gap+column*3.66
				var z := far-2.11-row*3.71
				var h := 3.35+sin(column*2.7+row)
				town.box(town,Vector3(x,0.28+h/2,z),Vector3(3.48,h,3.29),[linen,accent,shade][posmod(column+row,3)])
				for side in [-1,1]:
					town.box(town,Vector3(x,h+0.53,z+side*0.84),Vector3(3.58,0.19,1.78),clay.darkened(0.09*(row%3))).rotation.x=side*0.33
		town.box(town,Vector3(gap,0,far-12),Vector3(80,0.56,24),linen)
		for i in range(-6,12):
			var x := gap+i*3.05
			var h := 2.4+posmod(i*7,5)*0.48
			var tint: Color = [clay,shade,linen,accent,Color("#e9af67")][posmod(i,5)]
			town.box(town,Vector3(x,h/2+0.24,far-2.2),Vector3(3.03,h,2.93),tint)
			for side in [-1,1]:
				town.box(town,Vector3(x,h+0.55,far-2.2+0.77*side),Vector3(3.03,0.15,1.69),clay.darkened(0.24)).rotation.x=side*0.37
			for j in 3:
				for k in floori(h/0.83):
					town.box(town,Vector3(x+j-1,0.79+k*0.83,far-0.72),Vector3(0.43,0.61,0.08),iron)
		for side in [-1,1]:
			for i in 4:
				var at := Vector3(gap,0.1+i*0.24,(coast if side==1 else far)+side*(1.48-0.44*i))
				town.box(town,at,Vector3(2.67,0.26,0.48),linen)
	elif feature=="OperaHouse":
		var pier: Vector3 = companion.position
		var unit: float = companion.size.x/6
		for side in [-1,1]:
			var length := 3.15 if side==1 else 11.2
			var abutment := pier+Vector3(side*(unit*2.85+length/2),0,0)
			town.box(town,abutment+Vector3.UP*0.57,Vector3(length,1.14,3.7),Color("#b68c62"))
			town.box(town,abutment+Vector3.UP*1.29,Vector3(length,0.42,3.41),evergreen)
			town.box(town,abutment+Vector3.UP*1.56,Vector3(length,0.24,unit*1.39),iron)
			if side==1:
				# The road continues into the headland beyond the bridge.
				for j in 9:
					var along := 2.78+j*2.25
					var w := minf(22,3.6+j*3.21)
					var bank := abutment+Vector3(0,0,-along)
					town.box(town,bank+Vector3.UP*0.69,Vector3(w,1.53,2.32),evergreen)
					for s in [-1,1]:
						var crown := bank+Vector3(s*(w/2-0.47),1.5,0)
						town._ellipsoid(town,crown,Vector3(1.18,1.65,1.84),town.tree_colors[j%3])
						if j<2: continue
						var h := 1.31+posmod(j*3+s,6)*0.48
						var base := bank+Vector3(s*3.16,1.43,0)
						town.box(town,base+Vector3.UP*h/2,Vector3(2.71,h,2.16),linen)
						for k in floori(h/0.56):
							town.box(town,base+Vector3.UP*(0.36+k*0.56),Vector3(2.77,0.31,2.19),Color("#658ba1"))
				town.box(town,abutment+Vector3(0,1.56,-10.54),Vector3(2.33,0.24,21.06),iron)
				for j in 14:
					town.box(town,abutment+Vector3(0,1.695,-1-j*1.47),Vector3(0.051,0.025,0.82),linen)
				continue
			for j in 5:
				town._ellipsoid(town,abutment+Vector3((j-2)*length/5,1.69,-1.47),Vector3(1.23,1.79,1.36),evergreen)
		for i in 5:
			town.box(town,Vector3(gap,0.05+i*0.11,coast+1.5-i*0.46),Vector3(4.9,0.18,0.52),linen)
	elif feature=="ClockGate":
		# The bastions share the promenade, with actual breaks at the gates.
		for i in range(-10,16):
			var x := i*2.1
			if posmod(i,5)==0: continue
			town.box(town,Vector3(x,0.41,coast+0.68),Vector3(2.11,0.78,0.83),Color("#aa744b"))
			for j in range(4):
				town.box(town,Vector3(x+j*0.51-0.78,0.91,coast+0.36),Vector3(0.37,0.23,0.22),linen)
	elif feature=="TahitianPeaks":
		town.box(town,Vector3(gap,0.21,coast-0.37),Vector3(0.85,0.18,1.75),clay)
	if feature in ["BayKarsts","TahitianPeaks"]:
		# Broken limestone stacks or volcanic ridges continuing out to sea.
		for i in 8:
			var p: Vector3 = focal.position+Vector3(4.5*i-9+1.4*cos(i*3.7),0,-8-3.7*sin(i*2.4))
			var rock := Node3D.new()
			town.add_child(rock)
			rock.position = p
			var h := 2.7+1.31*cos(i*2.53)
			var width := 3.1+0.51*sin(i) if feature=="BayKarsts" else 6.4
			art.call("_faceted_rock",rock,width,3.8,h,Color("#54877c") if feature=="BayKarsts" else evergreen.darkened(0.26),i)
			town._ellipsoid(rock,Vector3(0,h*0.78,0),Vector3(width*0.63,0.93,1.87),evergreen)
		return
	if feature=="Capitolio":
		var hill: Vector3 = companion.position
		for i in range(11):
			var p := hill+Vector3(-i*2.2,-0.51,-i*0.79)
			town._cylinder(town,p,4.59,1.25,Color("#917b62"),9)
			town._cylinder(town,p+Vector3.UP*0.65,4.28,0.12,evergreen,9)
			if i>1: town.box(town,p+Vector3.UP*1.03,Vector3(2.3,1.15,1.69),linen)
	if feature=="WonderHouse":
		for j in range(4):
			var x := gap+8+j*2.47
			var z := coast-5-0.7*sin(j*4.7)
			town._ellipsoid(town,Vector3(x,-0.17,z),Vector3(0.68,0.29,2.87),clay)
			town.box(town,Vector3(x,0.76,z),Vector3(0.061,1.78,0.061),iron)
			town.box(town,Vector3(x,0.16,z+1.76),Vector3(0.031,0.031,3.38),linen)
		return
	for i in 3:
		var x: float = gap+[-6.8,7.4,14.8][i]
		var at := Vector3(x,-0.13,coast-2.1-2.3*(i%2))
		if feature=="Rialto":
			town._ellipsoid(town,at,Vector3(3.15,0.35,0.51),iron)
			town.box(town,at+Vector3.UP*0.2,Vector3(0.54,0.19,0.41),accent)
			town.box(town,at+Vector3(-1.26,0.23,0.31),Vector3(0.09,0.08,1.43),clay).rotation.y=0.63
		elif feature=="OperaHouse":
			town._ellipsoid(town,at,Vector3(3.68,0.66,1.16),Color("#157567"))
			for k in 2:
				town.box(town,at+Vector3.UP*(0.36+k*0.36),Vector3(2.48-k*0.61,0.4,0.94),Color("#eeb838"))
				town.box(town,at+Vector3.UP*(0.42+k*0.36),Vector3(2.52-k*0.61,0.18,0.96),iron)
			town.box(town,at+Vector3.UP*0.94,Vector3(2.12,0.09,1.04),linen)
		else:
			at.z-=4.2
			town._ellipsoid(town,at,Vector3(2.36,0.51,0.84),linen)
			for k in 7:
				town.box(town,at+Vector3(0.09*k,1.76-k*0.21,0),Vector3(0.15+0.17*k,0.22,0.055),shade if k==3 else linen)

func _islands() -> void:
	for area: Rect2 in [Town.PALM_MARINA,Town.PALM_BREAKWATER]:
		var p: Vector2=area.get_center()
		for i in range(18):
			var a := (i+0.5)*TAU/18
			var radius := 1.43+0.04*sin(i*2.82)
			var at := p+Vector2(cos(a),sin(a))*area.size*radius*0.5
			town.box(town,Vector3(at.x,-0.319,at.y),Vector3(0.74,0.025,0.11),Color("#91d9d3")).rotation.y=-a-PI/2

func _meander(points: PackedVector2Array,width: float) -> PackedVector2Array:
	var path := PackedVector2Array([points[0]])
	for i in range(1,points.size()):
		var a := points[i-1]
		var b := points[i]
		var n := ceili(a.distance_to(b)/1.48)
		for k in range(1,n+1):
			var t := float(k)/n
			var delta := a.direction_to(b).orthogonal()*sin(t*PI)
			path.append(a.lerp(b,t)+delta*width*(0.15*sin(i*1.7+k*1.2)+0.17*cos(i*4.7)))
	return path

func protected_water(owner: Streetscape,at: Vector3,size: Vector2,yaw: float) -> bool:
	if banks.is_empty(): return false
	var poly := owner._corners(at,size,yaw)
	for bank in banks:
		if not Geometry2D.intersect_polygons(poly,bank).is_empty(): return true
	return false

# The plot's approach, not the screen axes, determines the forecourt.
# Extend the actual entrance plane into the surrounding paths and line its
# sides, leaving an open aisle through the middle of the site.
func _grounds() -> void:
	for index in range(2):
		var lot := art.footprints[index]
		if lot.position.y < -0.2 or lot.role in ["Erasmusbrug","GoldenGate","ChainBridge","ValleySwingBridge","Horseshoe","Iguazu","Falls","CharlesBridge","CanalLocks"]: continue
		var center: Vector3 = lot.position
		var size: Vector2 = lot.size
		var yaw: float = lot.yaw
		var style: String = board.tour.get("walk","garden")
		match lot.role:
			"Hummingbird","PampaSpiral","AtlantisPalm","BurjAlArab": continue
			"GreatWheel","Waitemata","PortHercule","StarFerry","CanalLock","GoldenGate","ValleySwingBridge","LondonArch","LakeTorii","CoastLight": style="pier"
			"MarinaCity","Erasmusbrug","CubeHouses","MASP","RedSteps","CasaRosada","ArcDeTriomf","Obelisco","ShibuyaCylinder","OneTimesSquare","FlindersClocks","StPauls": style="rambla"
			"CoitTower","GuanajuatoBasilica","CasinoMonteCarlo","Koutoubia","MedinaGate","BicaFunicular","BoKaap","Louvre","PaintedSteps": style="flowers"
			"Corcovado","Sugarloaf","TableMountain","KegonFalls","FiordlandFalls","Monserrate","Rockies","RockOfGibraltar","FishingHuts","Illimani","LimestoneCoast","BasothoVillage","ElephantHerd","GiraffeFamily","Giza": style="hike"
			"HeritageTram","ElevatedLoop","QueenStreetcar","RailwayStation","SuburbanRail","MarketTrain","CarRapide","GreenRail","SwindonWorks","DanfoDepot","OshodiTerminal","LizibaStation","TransMilenio","ControlTower","CableStation": style="platform"
			"Route66","ServiceStation","Airfield": style="apron"
			"Jewel","GatewayOfIndia","CairoTower","AfricanRenaissance","Petronas","MenaraKL","WatBanLaem": style="palm"
		if lot.role in ["ElevatedLoop","GreenRail","HeritageTram","SuburbanRail","MarketTrain","QueenStreetcar"]:
			_platform_edges(lot)
		var natural := style=="hike"
		var extent := size*0.5
		var fore := center+Vector3.BACK.rotated(Vector3.UP,yaw)*(extent.y+0.44)
		var axis := Vector3.RIGHT.rotated(Vector3.UP,yaw)
		var edge := Color(SURFACES[style][0])
		var material := Color(SURFACES[style][1])
		if not natural:
			_paint(art._corners(center,size+Vector2(1.3,1.3),yaw),edge,0.0025)
			_paint(art._corners(center,size+Vector2(1.06,1.06),yaw),material,0.0034)
			_paint(art._corners(fore,Vector2(size.x+0.94,1.43),yaw),material,0.0044)
		else:
			var tint := town.ground_color
			_plaza(center.x,center.z,extent.x*1.49,extent.y*1.52,tint.darkened(0.075).to_html(false),tint.darkened(0.14).to_html(false),11)
		for side in [-1,1]:
			var along := axis*extent.x*float(side)
			_stop(fore+along*0.79,yaw,style,side+3,1.2)
			_stop(center+along+axis*float(side)*0.78,yaw+PI/2,style,side+4,1.2)

# Small gaps left along the actual curb after the street walls have been
# built. Follow the local road tangent, including along the hairpins.
func finish() -> void:
	var style: String = board.tour.get("walk","garden")
	match board.tour.feature:
		"desert","pass","skerries","stacks","safari","cedars","wildbridge","tunnel","spiralrail": style="hike"
		"hotel","lombard","arches","aqueduct","eixample": style="flowers"
		"airport","palm","rio","brt","viaduct","terminals","cable": style="palm"
		"market","railmarket": style="souk"
		"times","shibuya","doubletram","tram","streetcar","railstation","monorail","river","towerbridge","ferry": style="arcade"
		"octagon","arch","bica","obelisk": style="terrace"
		"stadium","oval": style="fans"
		"diamond","runway": style="apron"
	var initial := art.footprints.size()
	for lane in range(board.lane_count()):
		var limits := town._road_limits(lane)
		var p := maxf(-24,limits.x)
		while p<minf(32,limits.y):
			var pos := board.world(lane,p)
			var heading := board.heading_at(lane,p)
			p+=2.6
			if absf(pos.y)>0.09: continue
			for sign_value in [-1,1]:
				var at := pos+heading.cross(Vector3.UP)*float(sign_value)*2.08
				if not town._visible_scenery(at) or not art._land(at,0.27): continue
				if not art._road_clear(at,Vector2(0.42,0.42),0,0.35): continue
				var yaw := atan2(-heading.z,heading.x)
				serial+=1
				var use := style
				if serial%4==1 and style in ["arcade","terrace","souk","fans"]:
					use="garden"
				elif serial%4==2 and style in ["terrace","fans","apron"]:
					use="seat"
				_stop(at,yaw,use,serial,1.2)
				if art.footprints.size()-initial>=18: return

# Extend rail and bus bays out of the station along their actual local
# tracks. End the deck at the last clear parcel before a traffic approach.
func _platform_edges(lot: Dictionary) -> void:
	var scale: float = lot.size.x/6
	var elevated: bool = lot.role in ["ElevatedLoop","GreenRail"]
	var height := (1.71 if elevated else 0.20)*scale
	var yaw: float = lot.yaw
	for side in [-1,1]:
		var direction := Vector3.RIGHT.rotated(Vector3.UP,yaw)*float(side)
		for j in range(9):
			var at: Vector3 = lot.position+direction*(lot.size.x*0.5+0.62+j*1.24)
			var size := Vector2(1.23,1.58*scale)
			if not town._visible_scenery(at) or not _clear(at,size,yaw,height+0.18): break
			var span := art.site("StationApproach",at,size,height+0.18,yaw)
			if not span: break
			town.box(span,Vector3(0,height-0.065*scale,0),Vector3(1.25,0.18*scale,size.y),iron)
			if elevated and j%3==1:
				town.box(span,Vector3(0,height/2,0),Vector3(0.34,height,size.y*0.81),iron)
			for s in [-1,1]:
				town.box(span,Vector3(0,height+0.06,0.51*s*scale),Vector3(1.25,0.115,0.095),Color("#ccd3c8"))
				if not elevated:
					town.box(span,Vector3(0.32*s,height-0.01,0),Vector3(0.15,0.1,size.y*0.85),Color("#7d6150"))
			town._shadow(span,Vector3(0,0.044,0.21),Vector2(1.7,size.y*1.4))
