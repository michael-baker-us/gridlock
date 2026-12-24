extends RefCounted
## Shared local construction primitives and the second World Tour collection.
const IVORY := Color("#fff1cd")
const STONE := Color("#d8c5a5")
const CHARCOAL := Color("#33404c")
const GLASS := Color("#306081")
const COPPER := Color("#398879")
const GOLD := Color("#edab36")
const RED := Color("#c74732")
const BRICK := Color("#aa5642")
const PINE := Color("#376254")
const SEA := Color("#4aa7bf")
const SILVER := Color("#c3d5d8")
const BRONZE := Color("#446561")

var town: Town
var offshore := false
var root: Node3D

# Building courses and columns are measured from their bottom edge.
func _box(x: float, y: float, z: float, w: float, h: float, d: float, tint: Color) -> MeshInstance3D:
	return town.box(root, Vector3(x,y+h/2,z),Vector3(w,h,d),tint)

func _drum(x: float, y: float, z: float, radius: float, h: float, tint: Color, sides: int = 16) -> MeshInstance3D:
	return town._cylinder(root, Vector3(x,y+h/2,z),radius,h,tint,sides)

func _taper(x: float, y: float, z: float, bottom: float, top: float, h: float, tint: Color, sides: int = 10) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.bottom_radius = bottom
	shape.top_radius = top
	shape.height = h
	shape.radial_segments = sides
	shape.rings = 0
	return town._mesh(root,Vector3(x,y+h/2,z),shape,town._material(tint))

func _oval(x: float, y: float, z: float, w: float, h: float, d: float, tint: Color) -> MeshInstance3D:
	return town._ellipsoid(root,Vector3(x,y,z),Vector3(w,h,d),tint)

func _beam(a: Vector3, b: Vector3, width: float, tint: Color) -> MeshInstance3D:
	var part := town.box(root,(a+b)/2,Vector3(width,width,a.distance_to(b)),tint)
	part.look_at(root.to_global(b),Vector3.RIGHT if absf((b-a).normalized().y)>0.99 else Vector3.UP)
	return part

func _terrace(tint: Color = STONE) -> void:
	town.rounded(root,Vector3(0,0.047,0),Vector3(5.94,0.094,3.92),tint,0.08)
	for i in range(3):
		_box(0,0.09+i*0.06,-i*0.13,4.8-i*0.38,0.065,3.3-i*0.42,IVORY.darkened(0.18-i*0.05))

func _windows(x: float,y: float,z: float,w: float,n: int,h: float = 0.36) -> void:
	for i in range(n):
		_box(x+w*((i+0.5)/n-0.5),y,z,w*0.60/n,h,0.045,GLASS).set_meta("weather_surface",TownConditions.Surface.WINDOW)

func _clock(x: float,y: float,z: float,r: float) -> void:
	_drum(x,y-0.04,z,r,0.08,IVORY,20).rotation.x=PI/2
	_box(x,y,z+0.05,0.048,r*0.8,0.03,CHARCOAL)
	_box(x,y-0.02,z+0.05,r*1.25,0.05,0.03,CHARCOAL).rotation.z=-0.55

func _spire(x: float,y: float,z: float, radius: float,h: float,tint: Color) -> void:
	_taper(x,y,z,radius,0.045,h*0.88,tint,8)
	_oval(x,y+h*0.89,z,0.18,h*0.21,0.18,GOLD)


const SAND := Color("#dc9363")
const MOSS := Color("#77944b")
const SNOW := Color("#faf7e9")
const IRIS := Color("#4569a8")

func _water() -> void:
	if offshore: return
	_box(0,0,0,5.96,0.11,3.94,SEA).set_meta("weather_surface",TownConditions.Surface.WATER)
	for i in 5:
		_box(sin(i*3.85)*1.95,0.11,1.66-i*0.76,0.88,0.023,0.066,SILVER)

func _facade(tint: Color, roof: Color, height: float, span := 4.8) -> void:
	_box(0,0.23,0,span,height,2.15,tint)
	for i in 2:
		_windows(0,0.31+height*i*0.48,1.08,span,9,height*0.35)
	_box(0,height+0.23,0,span+0.21,0.15,2.36,roof)
	_box(0,height+0.38,0,span*0.9,0.24,1.68,roof)

func _colonnade(y: float,z: float,span: float,h: float,n: int,tint: Color) -> void:
	for i in n:
		_drum(span*(float(i)/(n-1)-0.5),y,z,0.13,h,tint,8)
	_box(0,y+h,z,span+0.48,0.22,0.49,tint)

func _onion(x: float,y: float,z: float,r: float,tint: Color) -> void:
	_drum(x,y,z,r*0.73,r*0.44,tint)
	_oval(x,y+r*0.94,z,2*r,r*1.6,2*r,tint)
	_taper(x,y+r*1.32,z,r*0.89,0.05,r*0.72,tint)
	_spire(x,y+r*2.01,z,0.09,0.43,GOLD)

func _minarets(h: float,tint: Color,cap: Color) -> void:
	for x in [-2.43,2.43]:
		for z in [-1.36,1.36]:
			_taper(x,0.08,z,0.22,0.13,h-0.67,tint)
			for tier in [0.41,0.69,0.99]:
				_drum(x,(h-0.67)*tier,z,0.24,0.12,tint)
			_spire(x,h-0.56,z,0.21,0.55,cap)

func _pagoda(stories: int,tint: Color,roof: Color) -> void:
	_terrace()
	for i in stories:
		var w := 3.44-i*0.3
		var y := 0.25+0.89*i
		_box(0,y,0,w*0.61,0.58,w*0.59,tint)
		_windows(0,y+0.13,w*0.297,w*0.58,4,0.29)
		_box(0,y+0.54,0,w,0.12,w,roof)
		_box(0,y+0.66,0,w*0.8,0.23,w*0.8,roof)
		for side in [-1,1]:
			_box(side*w*0.45,y+0.6,0,0.36,0.12,w,roof).rotation.z=side*0.32
	_spire(0,0.25+stories*0.89,0,0.23,0.98,GOLD)

func _terraced_ruin(model: String) -> void:
	var maya := model=="Kukulkan"
	var inca := model=="SunTerraces"
	if inca:
		_taper(-1.22,0,-0.52,1.84,0.28,4.23,PINE,7).scale.z=0.7
		_taper(1.33,0,-0.64,1.45,0.31,2.85,MOSS,6).scale.z=0.82
	for i in 8:
		var y := 0.32*i
		var w := 5.79-i*(0.53 if maya else 0.32)
		var x := 0.1*i if inca else 0.0
		_box(x,y,0.46 if inca else 0,w,0.32,(2.91 if inca else 3.86)-0.29*i,STONE.darkened(0.28) if inca else (STONE if maya else SAND))
		_box(x,y+0.23,0.46 if inca else 0,w+0.04,0.09,(2.95 if inca else 3.9)-0.29*i,MOSS if inca else STONE.darkened(0.16))
	if maya:
		_box(0,2.56,0,1.75,0.86,1.25,STONE)
		_box(0,3.4,0,1.94,0.16,1.5,IVORY)
		_box(0,2.56,0.64,0.54,0.61,0.05,CHARCOAL)
		for side in [-1,1]:
			_beam(Vector3(side*0.5,0.2,1.89),Vector3(side*0.5,2.61,0.77),0.18,IVORY)
	elif inca:
		for i in 3:
			_box(i*0.95-0.23,2.56,0.42,0.82,0.64,0.75,STONE)
			_box(i*0.95-0.23,2.56,0.814,0.23,0.42,0.05,CHARCOAL)
	else:
		for i in 6:
			_box(i*0.49-1.2,2.56,0,0.28,0.46,1.69,BRICK)

func _ancient(model: String) -> void:
	_terrace()
	match model:
		"Colosseum","Odeon":
			_drum(0,0.26,0,1.25,0.22,SAND).scale.x=1.56
			for i in 24:
				var angle := i*TAU/24
				var rows := 3 if i>6 and i<21 else 2
				if model=="Odeon" and (i<7 or i>17): continue
				var yaw := atan2(sin(angle)*1.59,cos(angle)*2.47)
				for j in rows:
					var y := j*0.92+0.19
					var x := sin(angle)*2.47
					var z := cos(angle)*1.59
					_box(x,y,z,0.53+0.22*absf(cos(angle)),0.94,0.43,STONE).rotation.y=yaw
					_box(x+sin(yaw)*0.22,y+0.12,z+cos(yaw)*0.22,0.28+0.08*absf(cos(angle)),0.61,0.05,BRONZE).rotation.y=yaw
					_box(x,y+0.83,z,0.76,0.11,0.54,IVORY).rotation.y=yaw
		"Forum","Parthenon","Carthage":
			for z in [-1.2,1.2]:
				_colonnade(0.26,z,4.36,1.94,8,IVORY)
			if model=="Parthenon":
				_box(0,0.27,0,3.69,2.14,1.69,STONE)
				for i in 5:
					_box(0,2.4+i*0.15,0,5.14-i,0.16,3.1,IVORY if i==0 else SAND)
			else:
				for i in 5:
					_drum(i-2,0.24,0,0.31,0.5+(i%3)*0.41,STONE,7)
				if model=="Forum":
					_box(-1.56,0.22,0,1.52,2.85,1.38,BRICK)
					_box(-1.56,3.07,0,1.71,0.28,1.51,STONE)
		"Treasury","Siq":
			for i in 9:
				var x := (i-4)*0.59
				var z := -1.17+absf(x)*0.36
				if model=="Siq" and absf(x)<0.68: continue
				_drum(x,0,z,0.56,(3.3 if model=="Siq" else 3.93)+sin(i*4)*0.77,SAND.darkened(0.05*(i%4)),6)
			if model=="Siq": return
			_box(0,0.26,0.37,3.69,3.02,0.92,BRICK)
			for i in 2:
				_colonnade(0.26+i*1.57,1.16,3.57,1.34,6,SAND.lightened(0.25))
			_box(0,0.26,0.86,0.54,1.12,0.07,CHARCOAL)
			_drum(0,1.84,1.21,0.51,1.46,SAND)
			_spire(0,3.33,1.21,0.61,0.71,SAND)
		"LuxorPylons":
			for side in [-1,1]:
				for i in 4:
					_box(side*1.49,0.2+i*0.75,0,2.32-i*0.15,0.76,1.56-i*0.13,SAND)
				_taper(side*0.83,0.23,1.35,0.26,0.09,3.96,STONE,4)
			_box(0,1.85,0,1.14,0.38,1.28,STONE)
		"GreatWall":
			for i in 11:
				var x := (i-5)*0.45
				var z := sin(x*1.46)
				var h := 1.44+0.72*cos(x*1.73)
				_drum(x,0,z,0.69,h,MOSS,7)
				_box(x,h-0.12,z,0.69,0.9,0.93,STONE)
				for s in [-1,1]:
					_box(x,h+0.71,z+s*0.41,0.26,0.29,0.18,STONE)
				if i in [1,5,9]:
					_box(x,h+0.72,z,0.98,0.94,1.13,STONE)
					_box(x,h+0.84,z+0.57,0.33,0.52,0.06,CHARCOAL)
					_box(x,h+1.66,z,1.16,0.19,1.3,CHARCOAL)

func _sanctuary(model: String) -> void:
	_terrace()
	match model:
		"TajMahal","GrandMosque","HagiaSophia":
			var taj := model=="TajMahal"
			var byzantine := model=="HagiaSophia"
			var tint := SAND if byzantine else SNOW
			var dome := BRONZE if byzantine else IVORY
			_minarets(3.65 if taj else 4.5,tint,dome)
			_box(0,0.24,0,3.86,1.66,2.12,tint)
			_windows(0,0.54,1.09,3.91,8,0.75)
			_box(0,0.24,1.17,1.38,2.01,0.41,tint)
			_box(0,0.25,1.39,0.8,1.06,0.06,BRONZE)
			_oval(0,1.29,1.39,0.8,0.93,0.08,BRONZE)
			if taj: _onion(0,1.9,0,1.08,SNOW)
			else:
				_drum(0,1.89,0,1.07,0.7,tint)
				_oval(0,2.58,0,2.47,1.83,2.47,dome)
				_spire(0,3.41,0,0.14,0.55,GOLD)
			for side in [-1,1]:
				for z in [-0.7,0.7]:
					_drum(side*1.44,1.88,z,0.38,0.56,tint)
					_oval(side*1.44,2.42,z,0.99,0.92,0.99,dome)
					if taj: _spire(side*1.44,2.76,z,0.12,0.34,GOLD)
				if model=="GrandMosque":
					for i in 4: _oval(side*(0.89+i*0.37),1.9,1.28,0.48,0.51,0.48,IVORY)
		"Basil":
			_facade(BRICK,PINE,1.03)
			for i in 7:
				var x := (i-3)*0.76
				var h := 3.12-absf(x)*0.66
				var z := 0.76 if i%2==0 else -0.65
				_drum(x,1.29,z,0.46,h-1.25,RED,8)
				_drum(x,h-0.25,z,0.5,0.22,IVORY)
				_onion(x,h,z,0.58,[PINE,GOLD,IRIS,RED][i%4])
				_drum(x,h+0.54,z,0.59,0.12,IVORY)
		"Boudha":
			for i in 4: _box(0,0.2+i*0.19,0,4.45-i*0.41,0.2,3.65-i*0.26,SNOW)
			_oval(0,1.23,0,3.01,2.4,3.01,SNOW)
			_box(0,2.27,0,0.97,0.67,0.97,GOLD)
			for side in [-1,1]:
				_box(side*0.23,2.54,0.5,0.27,0.13,0.05,IRIS)
				_box(1.26*side,0.14,0,0.06,4.04,0.06,RED).rotation.z=side*0.62
				for i in 7: _box(0.36*i*side,3.5-i*0.49,0.09*i,0.24,0.33,0.09,[IRIS,RED,IVORY,MOSS,GOLD][i%5])
			_spire(0,2.91,0,0.62,1.71,GOLD)
		"WatArun","AngkorWat","Bayon":
			var wat := model=="WatArun"
			var stone := IVORY if wat else Color("#978366")
			_facade(stone,stone.darkened(0.2),0.78)
			for i in 5:
				var h: float = (4.46 if wat else (2.74 if model=="Bayon" else 3.18)) * [0.44,0.65,1.0,0.65,0.44][i]
				var x := (i-2)*1.06
				var z := 0.57 if i%2==0 else -0.55
				for j in 7:
					var radius := (0.82 if i==2 else 0.53)*(1.0-j*0.115)
					_taper(x,1.29+j*h/7,z,radius,radius*0.72,h/7,stone if j%2==0 else stone.darkened(0.17),8)
				if model=="Bayon":
					_oval(x,1.29+h*0.42,z+0.37,0.81,h*0.61,0.47,STONE)
					_box(x,1.29+h*0.45,z+0.6,0.55,0.08,0.07,CHARCOAL)
				elif wat: _spire(x,1.26+h,z,0.13,0.51,GOLD)
		"SplitGate":
			for side in [-1,1]:
				for i in 8:
					var w := 1.87-0.19*i
					_box((0.57+w*0.5)*side,0.24+0.49*i,0,w,0.5,1.76-0.13*i,BRONZE)
					_box((0.57+w*0.5)*side,0.59+0.49*i,0,w+0.24,0.17,1.98-0.13*i,CHARCOAL)
				_drum(1.56*side,0.27,1.42,0.21,1.64,STONE)
				_taper(1.56*side,1.8,1.42,0.48,0.1,0.32,GOLD)
		"ToriiPath":
			for i in range(-2,3):
				for side in [-1,1]: _drum(side*1.44,0.25,i*0.78,0.12,2.7,RED)
				_box(0,2.33,i*0.78,3.8,0.16,0.22,RED)
				_box(0,2.86,i*0.78,4.7,0.27,0.28,CHARCOAL)
		"PalaceGate","ImperialGate":
			var tint := RED if model=="ImperialGate" else COPPER
			_box(0,0.19,0,5.58,1.21,2,STONE)
			for i in [-1,0,1]:
				_box(1.56*i,0.2,1.02,0.88,0.77,0.06,CHARCOAL)
			for j in 2:
				var y := 1.4+j*1.03
				_box(0,y,0,4.26-j*0.92,0.71,1.66,tint)
				_windows(0,y+0.12,0.85,4-j*0.91,7)
				_box(0,y+0.68,0,5.1-j*0.93,0.28,2.29,CHARCOAL if tint==COPPER else GOLD)
				_box(0,y+0.96,0,4.23-j,0.24,1.5,CHARCOAL if tint==COPPER else GOLD)

func _span_scene(model: String) -> void:
	_water()
	var stone := model in ["Rialto","CharlesBridge"]
	var tint := IVORY if model=="Rialto" else (STONE if stone else CHARCOAL)
	var rise := 0.76 if stone else 1.28
	for i in range(-5,6):
		var x := 0.51*i
		var y := rise*(1.0-pow(x/2.95,2))
		_box(x,y+0.58 if stone else 0.83,0,0.55,0.24,1.4,tint)
		for side in [-1,1]:
			var z: float = side*0.61
			if stone:
				_box(x,y+0.79,z,0.19,0.74,0.2,tint)
				if model=="Rialto": _box(x,y+1.54,z,0.56,0.16,0.38,BRICK)
			else:
				var arch := model=="HarbourBridge"
				var top := 1.08+y if arch else (0.18+y*0.5 if model=="GorgeBridge" else 1.23+absf(x)*0.54)
				_beam(Vector3(x,0.96,z),Vector3(x,top,z),0.073,tint)
				_box(x,top,z,0.78,0.18,0.22,tint).rotation.z=atan(-2*rise*x/8.7) if arch else (signf(x)*0.49 if model!="GorgeBridge" else -0.2*x)
	if model=="GorgeBridge": return
	for s in [-1,1]:
		if model=="Rialto":
			_box(s*2.49,0.1,0,0.74,0.74,1.86,IVORY)
		elif model=="CharlesBridge":
			_box(s*2.23,0.11,0,1.28,2.63,1.64,STONE)
			_spire(s*2.23,2.74,0,0.75,1.06,CHARCOAL)
		else:
			for z in [-0.71,0.71]:
				_box(s*2.25,0.12,z,0.54,2.54,0.48,STONE if model!="AmericasSpan" else SILVER)
			_box(s*2.25,2.5,0,0.67,0.23,1.96,STONE)

# The concert halls share a podium. Each roof fans out from a high prow
# into a curved ribbed shell with glazing below the arch.
func _shell(x: float,z: float,h: float) -> void:
	var skin := SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prow := Vector3(x+0.88,0.55+h,z)
	var foot := Vector3(x-0.94,0.54,z)
	var previous := Vector3.ZERO
	for j in 11:
		var a := PI*j/10
		var point := Vector3(x+0.66+0.22*sin(a),0.54+h*sin(a),z+0.68*cos(a))
		if j>0:
			town._triangle(skin,foot,point,previous)
			town._triangle(skin,foot,previous,point)
			_beam(previous,point,0.055,SNOW)
		if j%2==0: _beam(foot,point,0.035,SILVER)
		previous=point
	town._mesh(root,Vector3.ZERO,skin.commit(),town._material(SNOW))
	for j in range(-3,4):
		var rise := h*sqrt(1.0-pow(j/4.0,2))
		_box(x+0.61,0.54,z+j*0.16,0.1,rise*0.96,0.15,GLASS)
	_beam(foot,prow,0.06,SNOW)

func _harbor(model: String) -> void:
	_water()
	match model:
		"OperaHouse":
			_box(0,0.05,0,5.82,0.48,3.49,SAND)
			for row in 2:
				for i in 3:
					_shell((i-1)*1.86,0.79 if row==1 else -0.79,[1.86,3.31,2.58][i]-row*0.62)
		"CanadaPlace":
			_box(0,0.1,0,5.23,0.94,2.13,GLASS)
			for i in 5:
				_taper(i-2,1,0,0.81,0.02,1.94,SNOW,4).scale=Vector3(0.69,1,1.52)
		"CanalLocks":
			for i in range(-1,2):
				_box(0,0.1,i*1.54,5.92,0.66,0.35,STONE)
				_box(i*1.72,0.76,i*1.54,0.59,0.91,0.45,IVORY)
			for side in [-1,1]:
				_box(0,0.11,side*0.77,0.17,0.89,1.31,CHARCOAL)
				_box(1.55*side,0.13,side*0.77,2.18,0.54,0.95,BRONZE)
				for i in 3: _box(1.55*side+(i-1)*0.6,0.67,side*0.77,0.56,0.48,0.87,[RED,IRIS,GOLD][i])
		"Earnslaw","Riverboat":
			_box(0,0.12,0,4.94,0.63,1.54,CHARCOAL)
			_facade(IVORY,RED,1.36,3.91)
			for s in [-1,1]:
				_drum(0.36*s,2.17,0,0.23,1.11,RED if model=="Earnslaw" else CHARCOAL)
				if model=="Riverboat": _drum(-1.59,0.64,1.19*s,0.71,0.24,RED).rotation.x=PI/2
		"Longtails","Dhows","Junks","Feluccas":
			for i in 3:
				var x := (i-1)*1.23
				var z := (i-1)*1.18
				_oval(x,0.27,z,3.42,0.5,0.81,BRICK)
				if model=="Longtails":
					_box(x,0.74,z,2.14,0.19,0.79,[RED,IRIS,GOLD][i])
					_box(x,0.46,z,0.11,0.32,0.1,STONE)
				else:
					_drum(x,0.31,z,0.05,2.77,CHARCOAL)
					for j in 6:
						var w := (1.33-j*0.19) if model!="Junks" else 1.41-j*0.06
						_box(x+w*0.5-0.14,0.67+j*0.37,z,w,0.34,0.07,RED if model=="Junks" else (SAND if model=="Dhows" else SNOW))
		"Lagoon":
			for i in 3:
				var x := i*1.82-1.82
				_box(x,0.1,0,0.79,0.51,0.72,BRICK)
				_box(x,0.61,0,1.35,0.82,1.42,SAND)
				_taper(x,1.43,0,1.05,0.15,0.92,STONE,5)
				_box(x,0.44,1.17,0.49,0.11,1.27,BRICK)
			_box(0,0.44,1.6,5.71,0.09,0.41,BRICK)

func _monument(model: String) -> void:
	match model:
		"Colosseum","Forum","Treasury","Siq","GreatWall","Parthenon","Odeon","Carthage","LuxorPylons": _ancient(model)
		"Kukulkan","SunTerraces","Huaca": _terraced_ruin(model)
		"TajMahal","GrandMosque","HagiaSophia","Basil","Boudha","WatArun","AngkorWat","Bayon","SplitGate","ToriiPath","PalaceGate","ImperialGate": _sanctuary(model)
		"YasakaPagoda": _pagoda(5,BRICK,CHARCOAL)
		"Chureito": _pagoda(3,RED,BRONZE)
		"Durbar": _pagoda(3,BRICK,GOLD)
		"HarbourBridge","Rialto","ChainBridge","GorgeBridge","CharlesBridge","AmericasSpan": _span_scene(model)
		"OperaHouse","CanadaPlace","CanalLocks","Earnslaw","Riverboat","Longtails","Dhows","Junks","Feluccas","Lagoon": _harbor(model)
		"Falls","Iguazu","Horseshoe": _wilderness(model)
		"Fuji": _wilderness(model)
		"Remarkables","Andes","TahitianPeaks","Urubamba","BayKarsts": _wilderness(model)
		"Moai": _wilderness(model)
		"Canyon","Chimneys","Balloons": _wilderness(model)
		"RanoKau","Cenote": _wilderness(model)
		"CliffPark","RiceFields": _wilderness(model)
		"Acacias","HillSign": _wilderness(model)
		"PearlTower","Fernsehturm","Namsan","KICC","Skylon": _highrise(model)
		"ShanghaiTower","Costanera","Etihad","Harpa","NeonStrip": _highrise(model)
		"ScienceWorld","VegasSphere": _highrise(model)
		"PraterWheel","Mill": _highrise(model)
		_: _old_city(model)

func _wilderness(model: String) -> void:
	var wet := model in ["BayKarsts","Urubamba","Cenote","Falls","Horseshoe","Iguazu","CliffPark","TahitianPeaks","RanoKau"]
	if wet: _water()
	else: _box(0,0,0,5.95,0.15,3.94,SAND if model in ["Chimneys","Balloons","Canyon","Watchtower"] else MOSS)
	match model:
		"Falls","Iguazu","Horseshoe":
			for i in range(-6,7):
				var x := i*0.42
				var z := pow(i/6.0,2)*1.89-1.26 if model=="Horseshoe" else -0.55+sin(i)*0.31
				var h := 2.6 if model=="Horseshoe" else (2.13+cos(i)*0.46 if model=="Iguazu" else 3.14)
				_box(x,0.1,z,0.61,h,1.17,BRONZE)
				if model!="Iguazu" or i%3!=0:
					_box(x,h,z,0.49,0.16,1.28,COPPER)
					_box(x,0.12,z+0.69,0.49,h,0.23,SEA.lightened(0.2+0.15*sin(i)))
					_box(x+0.05,0.13,z+0.81,0.12,h*(0.72+sin(i)*0.23),0.08,SNOW)
					_oval(x,0.36,z+0.84,0.84,0.49+0.25*cos(i*3),0.71,SNOW)
				else: _oval(x,h,z,0.87,0.81,1.05,MOSS)
		"Fuji":
			_taper(0,0.1,0,2.91,0.72,3.01,IRIS,12).scale.z=0.66
			_taper(0,2.16,0,1.54,0.62,1.18,SNOW,12).scale.z=0.7
			_drum(0,3.34,0,0.44,0.04,GLASS).scale.z=0.68
			for i in 6: _oval(i-2.51,0.52,1.31,0.95,0.86,1.04,Color("#f5adb4"))
		"Remarkables","Andes","TahitianPeaks","Urubamba","BayKarsts":
			for i in 5:
				var sea_stack := model=="BayKarsts"
				var x := i-2.0
				var z := 0.66 if i%2==1 else -0.72
				var h := 2.91+0.89*cos(i*2.83+model.length())
				if model=="Andes": h*=0.91
				var stone := PINE if model in ["Urubamba","TahitianPeaks","BayKarsts"] else BRONZE
				_taper(x,0.11,z,0.94,0.56 if sea_stack else 0.11,h,stone.lightened(i*0.035),7)
				if sea_stack: _oval(x,h,z,1.14,0.72,1.12,MOSS)
				elif stone==BRONZE: _taper(x,h*0.68,z,0.46,0.06,h*0.38,SNOW,7)
				elif model=="Urubamba": _box(x,0.13,1.46,1.1,0.09,0.41,SEA)
		"Moai":
			for i in 4:
				var x := (i-1.5)*1.41
				var h := 2.82+0.47*sin(i*2)
				_taper(x,0.13,0,0.75,0.46,1.26,BRONZE,7)
				_box(x,1.21,0,0.92,h-1.1,1.09,BRONZE)
				_box(x,h-0.71,0.59,1.01,0.22,0.28,BRONZE)
				_box(x,h-1.12,0.67,0.29,0.61,0.37,BRONZE)
				_box(x,h-1.31,0.58,0.53,0.07,0.11,CHARCOAL)
				if i==2: _drum(x,h+0.08,0,0.59,0.48,BRICK,8)
		"Canyon","Chimneys","Balloons":
			for i in 7:
				var x := (i-3)*0.73
				var z := -0.91 if i%2 else 0.94
				var h := 1.94+0.89*sin(i*1.72)
				if model=="Canyon":
					for j in 5:
						_drum(x,h*j/5,z,0.81-0.067*j,h/5,[BRICK,SAND,BRICK,SAND,STONE][j],7)
				else:
					if model=="Balloons": h*=0.4
					_taper(x,0.11,z,0.69,0.19,h,STONE,7)
					_taper(x,h,z,0.41,0,0.47,BRICK,7)
			if model=="Balloons":
				for i in 3:
					var x := (i-1)*1.82
					var y := 2.68+0.87*sin(i*1.7)
					_box(x,y-1.39,0,0.39,0.42,0.39,BRICK)
					_taper(x,y-1,0,0.26,0.79,0.79,GOLD)
					_oval(x,y,0,1.69,1.85,1.69,[RED,IRIS,SEA][i])
					_drum(x,y,0,0.85,0.22,IVORY)
		"RanoKau","Cenote":
			for i in 16:
				var a := TAU*i/16
				var h := (1.33 if model=="Cenote" else 1.65)-cos(a)*0.81
				_drum(2.29*sin(a),0.09,1.36*cos(a),0.59,h,BRONZE,7)
				_drum(2.29*sin(a),h,1.36*cos(a),0.61,0.24,MOSS,7)
		"CliffPark","RiceFields":
			for i in 6:
				var z := -1.41+i*0.54
				var h := 2.35-i*0.36
				_box(0,0,z,5.62,h,0.56,STONE if model=="CliffPark" else COPPER)
				_box(0,h,z,5.65,0.13,0.55,MOSS.lightened(0.055*i))
			if model=="CliffPark": _box(0,2.46,-1.41,5.72,0.07,0.34,IVORY)
		"Acacias","HillSign":
			for i in 3:
				var x := (i-1)*1.57
				if model=="Acacias":
					_drum(x,0.13,0,0.15,1.82+i*0.46,BRICK,7)
					_oval(x,1.91+i*0.46,0,2.74,0.88,2.31,PINE)
				else: _oval(x,1.09,0,2.75,2.13+sin(i)*0.18,3.4,MOSS)
			if model=="HillSign":
				# The hillside letters are part of the scenery mesh.
				var letters := {"H":[5,5,7,5,5],"O":[7,5,5,5,7],"L":[4,4,4,4,7],"Y":[5,5,2,2,2],"W":[5,5,5,7,5],"D":[6,5,5,5,6]}
				for i in 9:
					var x := (i-4)*0.61
					var y := 1.32+sin(i)*0.09
					_box(x,0.83,1.48,0.08,0.74,0.09,BRONZE)
					var rows: Array = letters["HOLLYWOOD"[i]]
					for j in 5:
						for k in 3:
							if rows[j] & (4 >> k):
								_box(x+(k-1)*0.15,y+0.175*(4-j),1.59,0.154,0.18,0.07,SNOW)

func _highrise(model: String) -> void:
	_terrace()
	match model:
		"PearlTower","Fernsehturm","Namsan","KICC","Skylon":
			var pearl := model=="PearlTower"
			var h := 4.67 if pearl or model=="KICC" else (2.94 if model=="Fernsehturm" else 2.83)
			_taper(0,0.21,0,0.66,0.24,h,SILVER)
			_taper(0,h,0,0.13,0.03,1.11,RED)
			if pearl:
				for side in [-1,1]: _beam(Vector3(side*1.61,0.26,0),Vector3(0,2.16,0),0.27,SILVER)
				_oval(0,1.86,0,2.14,1.92,2.14,Color("#c0436d"))
				_oval(0,h,0,1.57,1.42,1.57,Color("#c0436d"))
				_drum(0,h-0.16,0,0.79,0.27,GLASS)
				_oval(0,5.86,0,0.51,0.51,0.51,RED)
			elif model=="Fernsehturm":
				_oval(0,h,0,1.59,1.59,1.59,SILVER)
				_drum(0,h-0.03,0,0.8,0.22,GLASS)
			else:
				if model=="KICC":
					_drum(0,0.23,0,0.88,4.27,BRICK)
					for i in 10: _drum(0,0.41+0.41*i,0,0.91,0.12,CHARCOAL)
					_taper(-1.55,0.22,0.54,1.36,0.4,1.64,BRICK,11)
				_drum(0,h-0.31,0,1.09,0.48,GLASS)
				_drum(0,h+0.17,0,1.18,0.19,IVORY)
		"ShanghaiTower","Costanera","Etihad","Harpa","NeonStrip":
			var count := 3 if model in ["Etihad","NeonStrip"] else 1
			for i in count:
				var x := (i-(count-1)*0.5)*1.72
				var w := 1.31 if count==3 else (3.51 if model=="Harpa" else 2.17)
				var h := 5.41 if model=="Costanera" else 2.94+sin(i*1.71)*0.68
				for j in 9:
					var y := 0.24+j*h/9
					var width := w*(1-j*0.042) if model!="Harpa" else w
					var yaw := j*0.093 if model=="ShanghaiTower" else 0.0
					var tint := GLASS.lerp(SEA,(j%4)*0.16)
					if model=="NeonStrip": tint=[IRIS,RED,GOLD][(i+j/3)%3]
					_box(x,y,0,width,h/9,1.87,tint).rotation.y=yaw
					_box(x,y,0,width+0.09,0.08,1.96,SILVER).rotation.y=yaw
				if model=="Costanera": _taper(x,h+0.22,0,1.12,0.61,0.62,GLASS,4)
				if model=="Harpa":
					for k in 8: _box((k-3.5)*0.43,0.26,0.96,0.07,h,0.09,COPPER).rotation.z=0.16
		"ScienceWorld","VegasSphere":
			var vegas := model=="VegasSphere"
			_drum(0,0.22,0,1.71,0.6,BRONZE)
			_oval(0,2.09,0,3.82,3.82,3.82,GOLD if vegas else SILVER)
			for i in range(-3,4):
				for j in 14:
					var a := (j+0.5*(i%2))*TAU/14
					var radius := sqrt(3.43-0.19*i*i)
					if vegas and (i==0 or (i>0 and j%2==0)): continue
					var dot := _box(radius*sin(a),2+i*0.43,radius*cos(a),0.42,0.23,0.1,RED if vegas else GLASS)
					dot.rotation.y=a
					if vegas: dot.set_meta("weather_surface",TownConditions.Surface.DISPLAY)
		"PraterWheel","Mill":
			var wheel := model=="PraterWheel"
			if wheel:
				for s in [-1,1]: _beam(Vector3(s*1.1,0.26,0),Vector3(0,2.1,0),0.18,BRONZE)
			else:
				_taper(0,0.22,0,1.03,0.62,2.52,BRICK,8)
				_spire(0,2.74,0,0.87,1.06,CHARCOAL)
			for i in (12 if wheel else 4):
				var a := TAU*i/(12 if wheel else 4)+0.41
				var end := Vector3(sin(a)*1.64,2.12+cos(a)*1.64,0.94)
				_beam(Vector3(0,2.12,0.94),end,0.09 if wheel else 0.24,IVORY)
				if wheel:
					_box(end.x,end.y-0.21,end.z,0.51,0.44,0.57,RED)
					_beam(end,Vector3(sin(a+PI/6)*1.64,2.12+cos(a+PI/6)*1.64,0.94),0.1,RED)
				else: _box(end.x*0.68,2+(end.y-2.12)*0.68,0.94,0.41,0.98,0.09,STONE).rotation.z=-a

func _old_city(model: String) -> void:
	_terrace()
	match model:
		"CanalRow","Nyhavn","BlueVillage":
			_box(0,0.23,1.49,5.62,0.06,0.8,SEA)
			for i in 5:
				var x := (i-2)*1.12
				var h := 2.43+sin(i*4.71)*0.51
				var tint: Color = [SAND,RED,GOLD,COPPER,IRIS][i]
				var roof := BRICK
				if model=="CanalRow":
					tint=[BRICK,BRONZE,STONE,BRICK,CHARCOAL][i]
					roof=tint
				if model=="BlueVillage":
					roof=IRIS
					tint=SNOW
					h-=0.61
				_box(x,0.23,0,1.07,h,1.92,tint)
				for j in 3:
					_windows(x,0.33+j*h/3,0.97,0.92,2,h*0.22)
				for j in 3: _box(x,h+0.23+j*0.19,0,1.08-j*0.29,0.21,1.92,roof)
				if model=="BlueVillage": _oval(x,h+0.61,0,1.03,1.22,1.18,IRIS)
		"Campanile","Galata","Spasskaya","Jamestown","RoundTower","Watchtower","Morro":
			var tower := model in ["Galata","RoundTower","Watchtower","Jamestown","Morro"]
			var tint := STONE if tower else BRICK
			if tower:
				_drum(0,0.23,0,1.03,2.41,tint)
				_drum(0,2.61,0,1.25,0.24,IVORY)
				_drum(0,2.85,0,0.95,0.37,BRONZE)
				if model=="Galata": _spire(0,3.21,0,1.01,0.83,CHARCOAL)
				if model in ["Jamestown","Morro"]:
					for i in 2: _drum(0,0.52+i*1.07,0,1.06,0.48,RED)
					_drum(0,3.2,0,0.67,0.44,GOLD)
				if model in ["Watchtower","Morro"]: _box(-1.13,0.22,0.4,2.91,1.18,1.85,SAND)
				if model=="RoundTower": _facade(SAND,BRICK,1.52)
			else:
				_box(0,0.23,0,1.38,2.18,1.33,BRICK)
				_box(0,2.41,0,1.59,0.64,1.48,IVORY)
				_windows(0,2.48,0.76,1.38,4,0.41)
				_spire(0,3.05,0,0.95,1,COPPER)
				if model=="Spasskaya":
					_clock(0,1.87,0.71,0.51)
					_box(0,0.23,0,5.5,0.92,0.71,BRICK)
		"AgraFort","SanFelipe","ClockGate":
			var stone := BRICK if model=="AgraFort" else SAND
			_box(0,0.22,0,5.46,1.47,1.91,stone)
			for i in range(-6,7): _box(i*0.42,1.69,0.84,0.3,0.26,0.26,stone)
			for s in [-1,1]:
				_drum(s*2.16,0.21,0,0.81,1.84,stone,8)
				_drum(s*2.16,2.05,0,0.83,0.24,STONE,8)
				if model=="AgraFort": _onion(s*2.16,2.26,0,0.56,BRICK)
			_box(0,0.24,0.56,1.69,2.46,1.11,stone)
			_box(0,0.26,1.13,0.93,1.22,0.08,CHARCOAL)
			if model=="ClockGate":
				_box(0,1.95,0.42,1.43,1.52,1.62,GOLD)
				_clock(0,2.83,1.26,0.43)
				_spire(0,3.47,0.42,0.83,1.18,BRONZE)
		"Brandenburg","BlackStar":
			_colonnade(0.23,-0.62,4.57,2.12,6,STONE)
			_colonnade(0.23,0.62,4.57,2.12,6,IVORY)
			_box(0,2.57,0,5.31,0.36,1.94,STONE)
			if model=="Brandenburg":
				for i in 4:
					var x := (i-1.5)*0.47
					_box(x,2.93,0,0.35,0.54,1.12,COPPER)
					_box(x,3.28,0.51,0.28,0.57,0.32,BRONZE)
			else:
				for i in 5:
					var a := TAU*i/5
					_box(sin(a)*0.39,3.29+cos(a)*0.39,0,0.31,0.86,0.32,CHARCOAL).rotation.z=-a
				for i in 3: _box(0,2.59+i*0.11,0.98,5.22,0.11,0.06,[MOSS,GOLD,RED][i])
		"Angel","ObeliskPool":
			var angel := model=="Angel"
			if not angel: _box(0,0.28,1.05,4.21,0.06,1.01,SEA)
			_box(0,0.25,-0.44,1.91,0.76,1.79,STONE)
			_taper(0,1,-0.44,0.52,0.34,3.43 if angel else 2.51,IVORY,12 if angel else 4)
			if angel:
				_drum(0,4.43,-0.44,0.63,0.22,GOLD)
				_taper(0,4.65,-0.44,0.39,0.18,0.97,GOLD)
				_oval(0,5.78,-0.44,0.43,0.46,0.43,GOLD)
				for side in [-1,1]: _oval(side*0.55,5.56,-0.54,0.41,1.62,0.32,GOLD).rotation.z=-side*0.82
			else: _taper(0,3.51,-0.44,0.34,0,0.42,IVORY,4)
		"Hallgrim":
			for i in range(-6,7):
				var h := 1.09+3.87*pow(1-absf(i)/6,2)
				_box(i*0.42,0.23,0,0.38,h,2.25-absf(i)*0.18,SILVER)
			_box(0,0.26,0,1.06,4.66,2.34,IVORY)
			_clock(0,4.27,1.21,0.38)
			_spire(0,4.92,0,0.73,1.36,BRONZE)
		"ForestTrain":
			for j in [-1,1]: _box(0,0.29,j*0.51,5.74,0.09,0.09,CHARCOAL)
			for i in 3:
				var x := (i-1)*1.84
				_box(x,0.44,0,1.75,1.17,1.22,RED if i==0 else MOSS)
				_windows(x,0.91,0.63,1.55,3)
				_box(x,1.61,0,1.8,0.18,1.38,IVORY)
				for s in [-1,1]: _drum(x+s*0.49,0.48,0.66,0.24,0.12,CHARCOAL).rotation.x=PI/2
		"Capitol","Capitolio","BellasArtes","Griffith","ViennaOpera","WonderHouse","TynChurch","StLouis","Parliament":
			_facade(IVORY,BRICK if model=="Parliament" else BRONZE,1.54,5.35)
			_colonnade(0.29,1.43,2.08,1.47,6,IVORY)
			match model:
				"TynChurch","StLouis","Parliament":
					for i in [-1,0,1]:
						var x: float = i*1.82
						var h := 2.48 if i!=0 else 2.02
						_box(x,1.5,0.16,0.94,h-1.49,1.22,IVORY)
						_spire(x,h,0.16,0.76,1.43,RED if model=="Parliament" else CHARCOAL)
					if model=="Parliament": _onion(0,2.12,0.16,0.93,BRICK)
				"WonderHouse","ViennaOpera":
					for i in 3: _box(0,0.32+i*0.86,1.29,5.55,0.12,0.79,IVORY)
					_box(0,2.1,0,2.84,0.79,1.94,STONE)
					_box(0,2.89,0,3.16,0.22,2.12,COPPER)
					if model=="WonderHouse":
						_box(0,2.1,0.61,0.93,1.91,1.03,IVORY)
						_clock(0,3.54,1.18,0.35)
				_:
					var roof := SNOW if model=="Capitol" else (GOLD if model=="BellasArtes" else COPPER)
					_drum(0,2,0,0.97,0.81,IVORY)
					_oval(0,2.83,0,2.21,1.92,2.21,roof)
					if model=="Griffith":
						for s in [-1,1]: _oval(s*1.98,2.06,0,1.56,1.26,1.56,COPPER)
					elif model!="BellasArtes": _spire(0,3.74,0,0.22,0.83,GOLD)
		_: push_error("Missing Tour model "+model)
