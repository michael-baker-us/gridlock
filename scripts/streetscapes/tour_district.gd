extends TourLandmarks
## Smaller destination scenes use the same six-by-four local coordinates
## and road visibility constraints as their partner landmark.
const PLACES := {
	"Barcelona":"ArcDeTriomf", "Rio de Janeiro":"Sugarloaf", "Tokyo":"ShibuyaCylinder",
	"Cape Town":"BoKaap", "Chicago":"ElevatedLoop", "Melbourne":"HeritageTram",
	"Dunedin":"RailwayStation", "Buenos Aires":"CasaRosada", "Lisbon":"Belem",
	"Marrakesh":"MedinaGate", "San Francisco":"PaintedLadies", "Paris":"Louvre",
	"Seattle":"GreatWheel", "Rotterdam":"CubeHouses", "Dubai":"BurjAlArab",
	"Mumbai":"SuburbanRail", "Atlantic Road":"CoastLight", "Auckland":"Waitemata",
	"La Paz":"CableStation", "Chongqing":"RafflesCity", "Brusio":"AlpineChurch",
	"Sani Pass":"MountainLodge", "Nikkō":"LakeTorii", "Monte Carlo":"PortHercule",
	"Toronto":"QueenStreetcar", "Dakar":"CarRapide", "Bogotá":"TransMilenio",
	"Hong Kong":"StarFerry", "Addis Ababa":"GreenRail", "Mae Klong":"MarketTrain",
	"Port Campbell":"LondonArch", "Nazca":"PampaSpiral", "Banff":"BanffSprings",
	"Kruger":"GiraffeFamily", "Milford Road":"ValleySwingBridge", "Guanajuato":"PaintedSteps",
	"New York":"RedSteps", "Adelaide":"OvalPavilion", "Cairo":"Giza",
	"Lagos":"OshodiTerminal", "Singapore":"ControlTower", "São Paulo":"MASP",
	"Harderwijk":"CanalGables", "London":"ElizabethTower", "Gibraltar":"Airfield",
	"Springfield":"ServiceStation", "Kuala Lumpur":"MenaraKL", "Swindon":"CanalLock",
	"Rome": "Forum",
	"Agra": "AgraFort",
	"Petra": "Siq",
	"Chichén Itzá": "Cenote",
	"Machu Picchu": "Urubamba",
	"Beijing": "ImperialGate",
	"Sydney": "FerryWharves",
	"Istanbul": "Galata",
	"Amsterdam": "Mill",
	"Venice": "Campanile",
	"Panama City": "CanalControl",
	"Vancouver": "CanadaPlace",
	"Shanghai": "ShanghaiTower",
	"Seoul": "Namsan",
	"Kyoto": "ToriiPath",
	"Bangkok": "Longtails",
	"Siem Reap": "Bayon",
	"Hạ Long": "Junks",
	"Athens": "Odeon",
	"Berlin": "Fernsehturm",
	"Prague": "TynChurch",
	"Vienna": "PraterWheel",
	"Budapest": "FishermansBastion",
	"Copenhagen": "RoundTower",
	"Los Angeles": "HillSign",
	"Las Vegas": "NeonStrip",
	"Washington DC": "ObeliskPool",
	"Mexico City": "BellasArtes",
	"Havana": "Morro",
	"New Orleans": "Riverboat",
	"Nairobi": "Acacias",
	"Victoria Falls": "LookoutCafe",
	"Zanzibar": "Dhows",
	"Tunis": "Carthage",
	"Luxor": "Feluccas",
	"Accra": "Jamestown",
	"Reykjavík": "Harpa",
	"Grand Canyon": "Watchtower",
	"Kathmandu": "Durbar",
	"Mount Fuji": "Chureito",
	"Cappadocia": "Chimneys",
	"Queenstown": "Earnslaw",
	"Santiago": "Andes",
	"Cartagena": "SanFelipe",
	"Iguazú": "ForestTrain",
	"Rapa Nui": "RanoKau",
	"Lima": "CliffPark",
	"Tahiti": "Lagoon",
	"Moscow": "Spasskaya",
	"Abu Dhabi": "Etihad",
	"Bali": "RiceFields",
	"Niagara Falls": "Skylon",
}
const SKY := Color("#77cae2")
const LEAF := Color("#6e9f55")
const OCHRE := Color("#df9355")

func build(art: Streetscape) -> void:
	town = art.town
	var model: String = PLACES[art.board.tour.name]
	var high := model in ["MenaraKL","ElizabethTower","RafflesCity","BurjAlArab","ControlTower","GreatWheel","ShibuyaCylinder"]
	var parcel := _reserve(art,model,5.4 if high else 4.1,true)
	if not parcel:
		push_error("Missing street scene " + model)
		return
	root = Node3D.new()
	parcel.add_child(root)
	offshore = parcel.position.y < -0.2
	root.scale = Vector3.ONE * (art.footprints.back().size.x/6.0)
	if not offshore: town._shadow(root,Vector3(0.11,0.038,0.16),Vector2(5.7,3.8))
	match model:
		"ArcDeTriomf","MedinaGate","Belem": _gate(model)
		"Sugarloaf","CableStation": _cable(model=="Sugarloaf")
		"BoKaap","PaintedSteps","CanalGables","CubeHouses": _houses(model)
		"CasaRosada","RailwayStation","AlpineChurch","BanffSprings","MountainLodge","OvalPavilion": _hall(model)
		"ValleySwingBridge": _span()
		"PaintedLadies": _houses(model)
		"CanalControl":
			_terrace()
			_box(0,0.16,0,5.29,1.31,1.82,IVORY)
			_windows(0,0.63,0.93,5.04,9,0.52)
			for side in [-1,1]:
				_box(0,1.57,side*0.53,5.58,0.15,1.19,BRICK).rotation.x=side*0.33
			_box(0,1.5,0,1.89,1.54,1.59,IVORY)
			_box(0,2.36,0,1.94,0.48,1.65,GLASS)
			_taper(0,2.97,0,1.42,0.49,0.62,BRICK,4)
			_clock(0,1.98,0.85,0.28)
		"FerryWharves":
			_dock()
			for i in range(-1,2):
				var x := i*1.86
				_box(x,0.14,0,1.28,0.16,3.51,STONE)
				for side in [-1,1]:
					for j in range(4):
						_box(x+side*0.5,0.3,j*0.75-1.0,0.11,0.74,0.11,PINE)
					_box(x+side*0.32,1.04,0,0.72,0.13,2.83,COPPER).rotation.z=-side*0.43
				_box(x,0.44,-1.42,1.36,0.28,0.16,GOLD)
		"FishermansBastion":
			_terrace()
			for i in range(-5,6):
				_box(i*0.49,0.16,0,0.18,1.37,0.66,IVORY)
			_box(0,1.49,0,5.31,0.29,0.78,STONE)
			for i in range(-2,3):
				var h := 1.8 if abs(i)==1 else 2.41
				_drum(i*1.16,0.15,0.43,0.55,h,IVORY)
				_taper(i*1.16,h+0.15,0.43,0.67,0.066,1.14,STONE)
		"LookoutCafe":
			_terrace(PINE)
			_box(0,0.26,0,5.25,0.19,3.14,BRICK)
			for x in range(-2,3):
				for z in [-1,1]:
					_box(x,0.42,z,0.13,1.41,0.13,CHARCOAL)
					_box(x,1.91,z*0.71,1.02,0.16,1.68,STONE).rotation.x=z*0.43
				_drum(x,0.42,0.73,0.34,0.45,BRICK)
		"Waitemata","PortHercule","StarFerry","CanalLock","CoastLight","LondonArch","LakeTorii": _waterfront(model)
		"ElevatedLoop","HeritageTram","SuburbanRail","QueenStreetcar","GreenRail","MarketTrain","CarRapide","TransMilenio": _transit(model)
		"MenaraKL","ElizabethTower","ShibuyaCylinder","ControlTower": _tower(model)
		"ServiceStation","OshodiTerminal","Airfield": _terminal(model)
		"GreatWheel":
			_dock()
			for s in [-1,1]:
				_beam(Vector3(s*1.25,0.24,0),Vector3(0,2.76,0),0.19,IVORY)
			for i in range(18):
				var a := i*TAU/18
				var b := (i+1)*TAU/18
				var pt := Vector3(2.16*cos(a),2.76+2.16*sin(a),0.17)
				_beam(pt,Vector3(2.16*cos(b),2.76+2.16*sin(b),0.17),0.14,IVORY)
		"Louvre","Giza":
			var glass := model=="Louvre"
			_box(0,0,0,5.97,0.12,3.91,STONE if glass else Color("#e1af6a"))
			for i in range(3):
				var x := (i-1)*1.94
				var r := 1.89 if i==1 else 1.04
				var z := -0.06 if i==1 else (0.72 if glass or i==0 else -0.61)
				var mesh := SurfaceTool.new()
				mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
				for face in range(4):
					var a := PI/4 + face*PI/2
					var b := a+PI/2
					town._triangle(mesh,Vector3(r*cos(a),0,r*sin(a)),Vector3(r*cos(b),0,r*sin(b)),Vector3(0,r*1.37,0))
				town._mesh(root,Vector3(x,0.12,z),mesh.commit(),town._material(SKY if glass else Color("#c67832")))
				if glass:
					for j in range(1,6):
						var f := j/6.0
						var a := r*0.72*f
						for side in [-1,1]:
							_box(x,0.12+(1.0-f)*r*1.37,z+side*a,2*a,0.044,0.054,IVORY)
							_box(x+side*a,0.12+(1.0-f)*r*1.37,z,0.054,0.044,2*a,IVORY)
		"BurjAlArab":
			_dock()
			for i in range(16):
				var t := i/16.0
				var w := (1-t)*2.18+sin(t*PI)*1.25
				_box(-1.14+w/2,0.24+i*0.27,0,w,0.28,1.28,IVORY if i%2==0 else SKY)
			_box(-1.14,0.2,0,0.19,4.99,0.25,IVORY)
			_drum(-1.56,3.65,0,0.83,0.2,COPPER)
			_box(0.14,3.37,0,2.7,0.27,1.53,GLASS)
		"RafflesCity":
			_terrace()
			for i in range(6):
				var x := (i-2.5)*0.88
				var h := 4.95 if i in [0,5] else 3.57
				_box(x,0.23,0,0.70,h,1.1,GLASS)
				for s in [-1,1]: _box(x+s*0.32,0.23,0.55,0.1,h,0.1,SILVER)
			town.rounded(root,Vector3(0,3.92,0),Vector3(3.71,0.64,1.56),SKY,0.21)
		"PampaSpiral":
			_box(0,0,0,5.95,0.08,3.96,Color("#bd7140"))
			var p := Vector3.ZERO
			for i in range(60):
				var q := Vector3(-0.53+0.028*i*cos(i*0.38),0.12,0.028*i*sin(i*0.38))
				if i>0: _beam(p,q,0.105,IVORY)
				p=q
			for side in [-1,1]: _box(2.11+side*0.33,0.1,0,0.099,1.92,0.14,CHARCOAL)
			for i in range(9): _box(2.11,0.13+i*0.19,0,0.65,0.055,0.06,CHARCOAL)
			_box(2.11,1.88,0,1.14,0.22,1.04,RED)
		"GiraffeFamily":
			for i in range(3):
				var pair := Node3D.new()
				root.add_child(pair)
				pair.position = Vector3((i-1)*1.74,0,0.6 if i==1 else -0.28)
				pair.scale = Vector3.ONE*(0.62 if i==1 else 1.0)
				var scene := root
				root = pair
				for x in [-0.22,0.22]:
					for z in [-0.4,0.4]: _box(x,0,z,0.13,1.45,0.13,OCHRE)
				_box(0,1.28,0,0.69,0.74,1.37,GOLD)
				_box(0,1.79,0.59,0.37,1.67,0.4,GOLD).rotation.x=0.14
				_box(0,3.29,0.94,0.49,0.39,0.86,GOLD)
				for side in [-1,1]:
					_box(side*0.14,3.66,0.71,0.085,0.25,0.1,BRICK)
					for j in range(4):
						_box(side*0.183,1.94+j*0.34,0.49+j*0.05,0.042,0.18,0.19,BRICK)
						_box(side*0.344,1.38+(j%2)*0.28,-0.48+j*0.31,0.035,0.22,0.26,BRICK)
				root=scene
		"RedSteps":
			_terrace()
			for i in range(10):
				_box(0,0.26,1.35-i*0.29,3.67,0.14+i*0.14,0.32,Color("#e72d40"))
				if i%2==0: Streetscape.person(town,root,Vector3(sin(i)*1.36,0.4+i*0.14,1.35-i*0.29),IVORY,true)
			for side in [-1,1]:
				_box(side*2.31,0.12,-1.19,1.08,3.64,0.73,CHARCOAL)
				for j in range(3): _box(side*2.31,0.34+j*1.12,-0.79,1.0,1.0,0.1,[RED,SKY,GOLD][j]).set_meta("weather_surface",TownConditions.Surface.DISPLAY)
		"MASP":
			_terrace()
			_box(0,1.58,0,4.57,1.47,2.42,GLASS)
			for s in [-1,1]:
				_box(0,3.01,s*1.19,5.47,0.27,0.27,RED)
				_box(0,1.55,s*1.19,4.6,0.18,0.13,SILVER)
				for t in [-1,1]: _box(t*2.58,0.16,s*1.19,0.34,3.04,0.35,RED)
				for i in range(8): _box((i-3.5)*0.56,1.75,s*1.21,0.06,1.28,0.06,SILVER)
		_: _monument(model)

func _gate(kind: String) -> void:
	_terrace()
	var wall := IVORY if kind=="Belem" else (BRICK if kind=="ArcDeTriomf" else OCHRE)
	for s in [-1,1]:
		var x: float = s*1.82
		_box(x,0.24,0,1.58,2.56,1.63,wall)
		_drum(x,2.72,0,0.69,0.31,STONE,8)
		_taper(x,3,0,0.62,0.04,0.69,COPPER if kind!="MedinaGate" else OCHRE,8)
		_windows(x,1.65,0.83,1.41,3,0.69)
		_beam(Vector3(s*1.11,1.59,0),Vector3(0,2.43,0),0.38,wall)
	_box(0,2.31,0,4.18,0.87,1.47,wall)
	_box(0,2.57,0.75,2.88,0.3,0.09,IVORY if kind!="Belem" else COPPER)
	for i in range(8): _box((i-3.5)*0.45,3.16,0,0.22,0.26,1.21,wall)
	if kind=="Belem":
		_box(-0.69,0.26,-0.36,2.43,3.43,2.11,STONE)
		for j in range(3): _windows(-0.69,0.66+j*1.08,0.72,1.88,3,0.54)

func _cable(sugar: bool) -> void:
	if sugar:
		_box(0,0,0,5.88,0.09,3.89,LEAF)
		_taper(-1.1,0.1,0,1.76,0.52,3.36,Color("#728778"),9)
		_taper(1.58,0.1,0,1.27,0.5,1.04,PINE,8)
	else:
		_terrace()
		_box(-1.67,0.19,0,1.63,2.72,1.8,BRICK)
		_box(-1.67,2.9,0,2.31,0.45,2.24,COPPER)
		_box(2.28,0.19,0,0.23,2.74,0.24,CHARCOAL)
	for s in [-1,1]:
		_beam(Vector3(-1.28,3.51,0.64*s),Vector3(2.38,2.69,0.64*s),0.056,CHARCOAL)

func _houses(kind: String) -> void:
	_terrace()
	if kind=="CubeHouses":
		for i in range(3):
			var x := (i-1)*1.86
			_drum(x,0.22,0,0.49,1.47,BRICK,6)
			var cube := _box(x,1.39,0,1.45,1.45,1.45,GOLD)
			cube.rotation.z=PI/4
			for n in [-1,0,1]:
				town.box(cube,Vector3(n*0.37,0,0.74),Vector3(0.23,1.07,0.06),GLASS)
			town.box(cube,Vector3(0,0.71,0),Vector3(1.45,0.08,1.48),SILVER)
		return
	for i in range(5):
		var x := (i-2)*1.1
		var canal := kind=="CanalGables"
		var tint: Color = [BRICK,CHARCOAL,RED,STONE,BRICK][i] if canal else [Color("#ed6082"),GOLD,SKY,LEAF,Color("#f77839")][i]
		var h := (2.56 if canal else 1.72)+0.34*(i%3)
		var y := (i*0.31 if kind=="PaintedSteps" else 0.0)
		_box(x,0.23,0,1.06,h+y,2.14,tint)
		for f in range(2 if not canal else 3): _windows(x,y+0.54+f*0.69,1.09,0.95,2,0.43)
		_box(x,y+h+0.2,0,1.08,0.11,2.16,IVORY)
		if kind=="PaintedLadies":
			_box(x,0.27,1.25,0.76,h-0.11,0.36,tint)
			for j in 2: _windows(x,0.54+j*0.69,1.46,0.79,2,0.43)
			for side in [-1,1]:
				_box(x+side*0.26,h+0.44,0.21,0.69,0.14,2.48,CHARCOAL).rotation.z=-side*0.61
		elif canal:
			for j in range(3): _box(x,h+0.29+j*0.14,1,0.83-j*0.22,0.15,0.24,tint)
		else:
			_box(x,0.24,1.36,1.08,0.12+y,0.55,STONE)
			_box(x,y+0.36,1.1,0.36,0.69,0.12,CHARCOAL)

func _hall(kind: String) -> void:
	_terrace(LEAF)
	var facade: Color = {"CasaRosada":Color("#ed9989"),"RailwayStation":CHARCOAL,"BanffSprings":Color("#986e5c"),"MountainLodge":STONE,"AlpineChurch":IVORY,"OvalPavilion":BRICK}[kind]
	var roof := COPPER if kind in ["BanffSprings","OvalPavilion"] else (CHARCOAL if kind=="MountainLodge" else RED)
	var tall := kind in ["RailwayStation","BanffSprings","AlpineChurch"]
	var h := 1.85 if tall else 1.13
	_box(0,0.2,0,4.9,h,2,facade)
	for side in [-1,1]:
		_box(0,h+0.53,side*0.58,5.07,0.14,1.28,roof).rotation.x=side*0.45
		for floor in range(2 if tall else 1):
			_windows(0,0.49+floor*0.77,side*1.01,4.74,9,0.46)
			_box(0,1.02+floor*0.77,side*1.04,5,0.09,0.09,IVORY)
	if kind=="MountainLodge":
		for i in range(3): _box((i-1)*1.8,1.62,-0.31,0.28,0.95,0.37,BRICK)
	elif kind=="OvalPavilion":
		for i in range(8):
			_box((i-3.5)*0.6,0.22,1.56,0.09,1.1,0.09,IVORY)
			_box((i-3.5)*0.6,1.31,1.30,0.6,0.1,0.73,IVORY)
	else:
		for x in ([-1.74,1.74] if kind in ["BanffSprings","CasaRosada"] else [0.0]):
			_box(x,0.22,0.41,1.23,2.52,1.67,facade)
			_box(x,2.62,0.41,1.34,0.18,1.77,IVORY)
			_clock(x,2.12,1.28,0.33)
			_spire(x,2.78,0.41,0.76,1.19 if tall else 0.6,roof)

func _span() -> void:
	_box(0,0,0,5.98,0.08,3.95,SEA).set_meta("weather_surface",TownConditions.Surface.WATER)
	var metal := CHARCOAL
	for side in [-1,1]:
		_taper(side*2.04,0,0,0.92,0.65,0.99,PINE,7)
		for z in [-0.57,0.57]:
			_box(side*1.79,0.05,z,0.23,2.18,0.21,metal)
		for i in range(3):
			_box(side*1.79,1.53+i*(0.29),0,0.23,0.18,1.21,metal)
	_box(0,1.02,0,5.99,0.19,1.14,metal)
	for z in [-0.57,0.57]:
		var previous := Vector3.ZERO
		for i in range(17):
			var x := (i-8)*0.35
			var h: float = (1.3+absf(x)*0.32)
			var pt := Vector3(x,h,z)
			if i>0: _beam(previous,pt,0.07,metal)
			_box(x,1.17,z,0.05,h-1.15,0.05,metal)
			previous=pt

func _dock() -> void:
	_box(0,0,0,5.92,0.09,3.94,SEA).set_meta("weather_surface",TownConditions.Surface.WATER)
	_box(0,0.06,1.73,5.92,0.17,0.47,STONE)
	for j in range(9):
		_box(sin(j*2.13)*2.44,0.09,cos(j*4.4)*1.39,0.43,0.015,0.056,SKY)

func _waterfront(kind: String) -> void:
	_dock()
	match kind:
		"LakeTorii":
			for s in [-1,1]:
				_box(s*1.31,0.1,0,0.34,3.04,0.39,RED)
				_box(s*1.31,0.1,0,0.48,0.64,0.47,CHARCOAL)
				_box(s*2.21,3.39,0,0.82,0.19,0.64,CHARCOAL).rotation.z=s*0.24
			_box(0,2.25,0,4.49,0.22,0.35,RED)
			_box(0,3.04,0,5.01,0.25,0.56,RED)
			_box(0,3.28,0,4,0.23,0.65,CHARCOAL)
			_box(0,2.45,0,0.49,0.71,0.41,GOLD)
		"LondonArch":
			for i in [-1,1]:
				_taper(i*1.69,0.1,0,1.14,0.83,1.94,OCHRE,7)
				_beam(Vector3(i*1.63,1.58,0),Vector3(0,2.21,0),0.87,STONE)
			_box(0,2.02,0,4.88,0.56,1.54,OCHRE)
			_box(0.28,2.58,0,4.23,0.13,1.46,LEAF)
		"CoastLight":
			_taper(-0.16,0.07,0,1.44,1,0.68,CHARCOAL,7)
			_taper(-0.16,0.71,0,0.8,0.49,2.13,IVORY)
			_drum(-0.16,1.55,0,0.72,0.44,RED)
			_drum(-0.16,2.81,0,0.76,0.2,RED)
			_drum(-0.16,3,0,0.41,0.49,GOLD)
			_taper(-0.16,3.47,0,0.67,0.13,0.48,RED)
		"StarFerry","CanalLock":
			var ferry := kind=="StarFerry"
			_box(0,0.11,0,4.87,0.47,1.31,COPPER)
			for i in range(2 if ferry else 1):
				_box(0,0.56+i*0.6,0,4.14,0.64,1.21,IVORY if ferry else BRICK)
				_windows(0,0.72+i*0.6,0.62,4,8,0.31)
			_box(0,1.78 if ferry else 1.19,0,4.48,0.13,1.34,COPPER if ferry else CHARCOAL)
			if ferry: _drum(0,1.89,0,0.31,0.56,CHARCOAL)
			else:
				for z in [-1.42,1.42]:
					_box(0,0.07,z,5.88,0.53,0.81,BRICK)
					for x in [-2.49,2.49]: _box(x,0.57,z,0.14,0.52,0.14,CHARCOAL)
		_:
			for i in range(3):
				var x := (i-1)*1.83
				var z := 0.32 if i==1 else -0.62
				_box(x,0.1,z,1.66,0.34,0.74,IVORY)
				if kind=="Waitemata":
					_box(x-0.43,0.4,z,0.07,2.7,0.08,CHARCOAL)
					for j in range(9):
						var w := 1.12-j*0.12
						_box(x-0.39+w/2,0.57+j*0.26,z,w,0.27,0.08,GOLD if i==1 else IVORY)
				else:
					_box(x,0.42,z,1.21,0.37,0.61,GLASS)
					_box(x,0.8,z,1.37,0.16,0.76,IVORY)
					_box(x,0.96,z,0.47,0.23,0.44,SILVER)

func _transit(kind: String) -> void:
	var paint: Color = {"ElevatedLoop":SILVER,"HeritageTram":PINE,"SuburbanRail":Color("#9f518c"),"QueenStreetcar":RED,"GreenRail":LEAF,"MarketTrain":OCHRE,"CarRapide":SKY,"TransMilenio":RED}[kind]
	var deck := 1.71 if kind in ["ElevatedLoop","GreenRail"] else 0.2
	_box(0,0,0,5.96,0.11,3.97,STONE)
	if deck>1:
		for side in [-1,1]:
			_box(side*2,0.11,0,0.41,deck-0.11,1.39,CHARCOAL)
			_beam(Vector3(side*2,0.41,0.61),Vector3(0,deck,0.61),0.16,CHARCOAL)
	_box(0,deck-0.15,0,5.95,0.18,1.54,CHARCOAL)
	for s in [-1,1]: _box(0,deck,s*0.51,5.95,0.12,0.1,SILVER)
	var parts := 0 if kind=="GreenRail" else (1 if kind in ["HeritageTram","CarRapide"] else 2)
	for i in range(parts):
		var x := 0.0 if parts==1 else (i-0.5)*2.74
		var w := 3.48 if parts==1 else 2.58
		for side in [-1,1]:
			_drum(x+side*w*0.29,deck-0.42,0,0.26,1.19,CHARCOAL,10).rotation.x=PI/2
		_box(x,deck+0.23,0,w,1.32,1.14,paint)
		_box(x,deck+0.73,0,w+0.03,0.71,1.16,GOLD if parts==1 else IVORY)
		_windows(x,deck+0.86,0.59,w,5,0.46)
		_box(x,deck+1.53,0,w+0.04,0.17,1.25,IVORY)
		for side in [-1,1]: _box(x+side*w/2,deck+0.87,0,0.09,0.44,0.97,GLASS)
	if kind in ["HeritageTram","QueenStreetcar"]:
		_beam(Vector3(-1,deck+1.69,0),Vector3(0,deck+2.31,0),0.08,CHARCOAL)
		_beam(Vector3(0,deck+2.31,0),Vector3(1,deck+1.69,0),0.08,CHARCOAL)
	if kind in ["MarketTrain","CarRapide"]:
		for j in range(7): _box((j-3)*0.71,1.46,-1.36,0.73,0.12,1.02,RED if j%2 else GOLD)
	for i in range(6): Streetscape.person(town,root,Vector3(i*0.86-2.2,0.11,1.3),[RED,GLASS,COPPER,GOLD][i%4])

func _tower(kind: String) -> void:
	_terrace()
	match kind:
		"ElizabethTower":
			_box(0,0.2,0,1.51,3.37,1.51,STONE)
			for x in [-0.68,-0.32,0.32,0.68]: _box(x,0.23,0.76,0.11,2.21,0.16,GOLD)
			_box(0,2.48,0,1.68,0.99,1.68,BRICK)
			_clock(0,2.95,0.88,0.46)
			_taper(0,3.47,0,1.24,0.56,0.99,CHARCOAL,4).rotation.y=PI/4
			_spire(0,4.42,0,0.38,0.91,GOLD)
			for s in [-1,1]:
				_box(s*1.78,0.2,0,1.94,1.26,1.21,STONE)
				_windows(s*1.78,0.59,0.62,1.79,5,0.74)
		"ShibuyaCylinder":
			_box(-0.69,0.2,-0.48,3.66,3.33,1.87,GLASS)
			_drum(0.76,0.24,0.26,1.46,4.08,SILVER,24)
			for i in range(6): _drum(0.76,0.63+i*0.59,0.26,1.48,0.16,SKY,24).set_meta("weather_surface",TownConditions.Surface.DISPLAY)
			_drum(0.76,4.12,0.26,1.51,0.82,Color("#ed3672"),24).set_meta("weather_surface",TownConditions.Surface.DISPLAY)
			for i in range(3): _box(-1.63,0.46+i*0.98,0.47,1.57,0.82,0.09,[GOLD,RED,COPPER][i]).set_meta("weather_surface",TownConditions.Surface.DISPLAY)
		_:
			var airport := kind=="ControlTower"
			_taper(0,0.26,0,0.56,0.31,3.64,IVORY)
			_taper(0,3.06,0,0.51,1.17,0.58,STONE)
			_drum(0,3.64,0,1.18,0.48,GLASS,12)
			_drum(0,4.09,0,1.26,0.19,IVORY,12)
			if airport: _oval(0,4.66,0,0.87,0.87,0.87,GOLD)
			else: _spire(0,4.19,0,0.24,1.19,RED)

func _terminal(kind: String) -> void:
	_box(0,0,0,5.97,0.11,3.91,STONE)
	if kind=="Airfield":
		_box(0,0.13,0,5.95,0.07,1.36,CHARCOAL)
		_box(0,0.49,0,4.81,0.61,0.68,IVORY)
		_box(0,0.66,0,1.11,0.17,3.88,IVORY)
		_box(-1.97,0.93,0,0.71,0.82,0.23,RED)
		_windows(0,0.79,0.35,3.83,8,0.16)
		for side in [-1,1]: _box(0.34,0.39,side*1.12,0.96,0.45,0.41,RED)
		return
	var depot := kind=="OshodiTerminal"
	for side in [-1,1]:
		_box(side*2.3,0.1,-0.24,0.27,2.07,0.27,CHARCOAL)
		_box(side*1.21,0.15,0,1.06,1.02,0.62,SKY if depot else RED)
		_box(side*1.21,0.65,0,0.93,0.34,0.68,CHARCOAL)
	if depot:
		_box(0,1.3,0,5.46,0.97,1.72,GLASS)
		_windows(0,1.5,0.88,5.23,9,0.5)
		for x in range(7): _box((x-3)*0.8,2.49,0,1.16,0.15,2.25,IVORY).rotation.z=0.45
	else:
		_box(0,2.08,0,5.73,0.37,2.61,RED)
		_box(0,2.44,0,5.73,0.14,2.61,IVORY)
		_drum(0,2.35,1.2,0.64,0.24,GOLD).rotation.x=PI/2
