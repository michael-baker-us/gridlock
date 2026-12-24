extends "res://scripts/streetscapes/tour_monuments.gd"
## Static engineering around an existing link. Only Traffic draws the path
## and only Town paints asphalt, so deck joins never depend on a second spline.
## Entry and exit are junction IDs. Width is measured to the OUTER railing.
const LINKS := {
	"San Francisco": ["GoldenGate", 1, 3, 1.03],
	"Rotterdam": ["Erasmusbrug", 2, 3, 1.04],
	"Mumbai": ["SeaLink", 0, 2, 1.61],
	"Auckland": ["HarbourTruss", 2, 1, 2.37],
	"Sydney": ["HarbourBridge", 0, 1, 1.61],
	"Panama City": ["AmericasSpan", 2, 3, 1.61],
	"Hạ Long": ["BaiChay", 1, 2, 1.61],
	"Budapest": ["ChainBridge", 0, 1, 1.61],
	"Victoria Falls": ["GorgeBridge", 0, 1, 1.03],
}
var style: String
var center: Vector3
var half: float
var edge: float
var east: bool
var channel: Rect2
var banks: Array[Rect2] = []

func _init(owner: Town) -> void:
	town = owner
	var spec: Array = LINKS[town.board.tour.name]
	style = spec[0]
	var a := town.board.centers[spec[1]]
	var b := town.board.centers[spec[2]]
	east = is_equal_approx(a.z,b.z)
	center = (a+b)*0.5
	half = a.distance_to(b)*0.5-1.68
	edge = spec[3]
	# Cut a continuous channel out of both the terrain and sidewalk domains.
	var coast := -52.0 if town.board.tour.water==null or town._has_river() else float(town.board.tour.water)
	var nw := Vector2(-52,coast)
	var se := Vector2(52,52)
	var width := half-0.22
	if east:
		channel = Rect2(center.x-width,coast,2*width,52-coast)
	else:
		channel = Rect2(-52,center.z-width,104,2*width)
	var mask := Vector2(1,0) if east else Vector2(0,1)
	banks.append(Rect2(nw,(channel.position-nw)*mask+(se-nw)*(Vector2.ONE-mask)))
	var start := nw+(channel.end-nw)*mask
	if town._has_river():
		# In Panama the inland lock crossing still opens independently.
		var z := town._river_center()
		banks.append(Rect2(start,Vector2(104,z-town._river_half()-start.y)))
		start.y = z+town._river_half()
	banks.append(Rect2(start,se-start))

func landscape() -> void:
	var depth := 1.82 if style=="GorgeBridge" else 0.48
	town.box(town,Vector3(0,-depth-0.1,0),Vector3(104,0.2,104),Color("#4e9db8") if east else Color("#4795ab")).set_meta("weather_surface",TownConditions.Surface.WATER)
	for bank in banks:
		var p := bank.get_center()
		town._land_rect(Vector3(p.x,0,p.y),bank.size)
		if town.board.tour.water!=null and not town._has_river():
			var lip := Vector3(p.x,-0.08,bank.position.y)
			town.box(town,lip,Vector3(bank.size.x,0.28,0.27),STONE)
			town.box(town,lip+Vector3(0,0.08,0.9),Vector3(bank.size.x,0.046,1.8),town.pavement_color)
	root = Node3D.new()
	town.add_child(root)
	root.position = center
	root.rotation.y = 0.0 if east else PI/2
	for side in [-1,1]:
		var x: float = side*(half-0.19)
		var run := channel.size.y if east else channel.size.x
		var z := channel.get_center().y-center.z if east else 0.0
		_box(x,-depth,z,0.26,depth+0.01,run,Color("#867761") if depth>1 else Color("#9c9e93"))
		if style in ["GoldenGate","GorgeBridge"]:
			for i in range(-14,15):
				if abs(i)<2: continue
				var reach := 0.4+0.38*sin(0.68*i+side)+0.18*cos(i*2.6)
				var h := 0.33+sin(3.74*i)*0.18+reach*0.38
				if reach<0.18: continue
				_oval(x-side*reach*0.52,-depth*0.51,i*1.25,reach*1.62,depth*0.94+h,1.82+h,Color("#a77d58"))
				_oval(x-side*reach*0.34,0.01,i*1.25,reach*1.34,h,1.61+h,Color("#729552"))
	var metal := SILVER if style=="AmericasSpan" else Color("#ec4c27") if style=="GoldenGate" else (Color("#41616d") if style!="ChainBridge" else BRONZE)
	for side in [-1,1]:
		var z: float = side*edge
		_box(0,-0.19,z,2*half,0.29,0.18,metal)
		_box(0,0.21,z,2*half,0.07,0.075,metal)
		for i in range(-7,8):
			_box(i*half/7,0.08,z,0.056,0.16,0.056,metal)
		# Short fixtures follow the actual railing. Their footprints also
		# light the wet deck and water through the shared district texture.
		for j in [-6,-3,0,3,6]:
			_box(j*half/7,0.246,z,0.145,0.085,0.11,IVORY).set_meta("weather_surface",TownConditions.Surface.LAMP)
	_box(0,-0.16,0,2*half,0.18,2*edge,CHARCOAL)
	match style:
		"GoldenGate","ChainBridge": _suspension(metal)
		"Erasmusbrug","SeaLink","BaiChay": _stays()
		_: _arch(metal)
	if style=="Erasmusbrug":
		# The two flanking streets cross the same cut as the Swan.
		for junction in [0,1]:
			var offset := town.board.centers[junction].x
			_box(0,-0.18,offset,2*half,0.22,2.11,CHARCOAL)
			for s in [-1,1]:
				_box(0,0.09,offset+s*0.98,2*half,0.13,0.09,SILVER)

func _suspension(metal: Color) -> void:
	var sf := style=="GoldenGate"
	var rise := 3.76 if sf else 2.66
	var tower := half*0.68
	for s in [-1,1]:
		var x: float = s*tower
		_box(x,-0.5,0,0.76,0.42,2*edge+0.84,STONE)
		var tint := metal if sf else STONE
		for side in [-1,1]:
			var z: float = side*edge
			_box(x,0,z,0.34,rise,0.33,tint).set_meta("weather_surface",TownConditions.Surface.UPLIT)
			_box(x,0,z+side*0.17,0.16,rise+0.1,0.08,tint.darkened(0.16))
			_box(x,rise,z,0.28,0.12,0.29,tint)
			_box(x,rise+0.12,z,0.17,0.11,0.17,GOLD).set_meta("weather_surface",TownConditions.Surface.BEACON)
			if not sf:
				_box(x,0.05,z,0.63,0.63,0.55,tint)
				_box(x,1.68,z,0.61,0.21,0.66,IVORY)
		if sf:
			for j in 4:
				_box(x,1.55+0.66*j,0,0.26,0.15,edge*2,metal).set_meta("weather_surface",TownConditions.Surface.UPLIT)
		else:
			_box(x,1.85,0,0.52,0.72,edge*2+0.39,STONE)
			_box(x,2.53,0,0.65,0.18,edge*2+0.61,IVORY)
			_box(x,2.11,0,0.54,0.22,edge*1.7,BRONZE)
		var last := Vector3.ZERO
		for j in range(-10,11):
			var u := j/10.0
			var pt := Vector3(tower*u,0.51+(rise-0.51)*u*u,s*edge)
			if j>-10: _beam(last,pt,0.094,metal)
			if abs(j)<10: _box(pt.x,0.22,pt.z,0.034,pt.y-0.2,0.034,metal)
			last = pt
		for end in [-1,1]:
			_beam(Vector3(end*tower,rise,s*edge),Vector3(end*half,0.24,s*edge),0.095,metal)

func _stays() -> void:
	var swan := style=="Erasmusbrug"
	for s in [-1,1]:
		var z: float = s*edge
		var base := Vector3(-half*0.46 if swan else 0.0,0.08,z)
		var tip := Vector3(-0.74 if swan else 0.0,4.23,0 if swan else z*0.61)
		var elbow := Vector3(-half*0.63,2.09,z*0.48) if swan else base.lerp(tip,0.56)
		_beam(base,elbow,0.28,IVORY).set_meta("weather_surface",TownConditions.Surface.UPLIT)
		_beam(elbow,tip,0.21,IVORY).set_meta("weather_surface",TownConditions.Surface.UPLIT)
		for j in range(-7,8):
			var foot := Vector3(j*half/7,0.19,z)
			if absf(foot.x-base.x)<0.35: continue
			var height := 1.0-absf(foot.x-base.x)/(half+absf(base.x))
			_beam(tip.lerp(elbow,height),foot,0.037,SILVER if s==1 else IVORY)
	if not swan:
		_box(0,3.88,0,0.26,0.26,edge*1.34,IVORY)
		_box(0,2.26,0,0.24,0.22,edge*1.62,IVORY)

func _arch(metal: Color) -> void:
	var gorge := style=="GorgeBridge"
	var sydney := style=="HarbourBridge"
	for s in [-1,1]:
		var top := Vector3.ZERO
		var bottom := Vector3.ZERO
		for i in range(-7,8):
			var t := i/7.0
			var h := -0.28-1.52*t*t if gorge else 0.16+(2.4 if sydney else 1.42)*(1.0-t*t)
			var a := Vector3(t*half,h,s*edge)
			var b := a+Vector3.UP*(0.47 if sydney else 0.29)
			if i>-7:
				_beam(top,b,0.14,metal).set_meta("weather_surface",TownConditions.Surface.UPLIT)
				_beam(bottom,a,0.098,metal)
				_beam(bottom,b,0.078,metal)
			if abs(h)>0.21: _beam(Vector3(a.x,0.05,a.z),a,0.065,metal)
			top=b
			bottom=a
		if sydney:
			for end in [-1,1]:
				_box(end*half,-0.37,s*edge,0.66,2.21,0.53,STONE)
				_box(end*half,1.84,s*edge,0.7,0.16,0.62,IVORY)
