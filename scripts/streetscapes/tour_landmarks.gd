class_name TourLandmarks
extends "res://scripts/streetscapes/tour_monuments.gd"
## Original architectural miniatures. Local +Z is the front of the building.
## Every model occupies a 6 by 4 lot, scaled with its reserved sightline.
# City → model, maximum height in local units.
const MODELS := {
	"Barcelona": ["SagradaFamilia", 7.0],
	"Rio de Janeiro": ["Corcovado", 5.0],
	"Tokyo": ["TokyoTower", 7.0],
	"Cape Town": ["TableMountain", 5.0],
	"Chicago": ["MarinaCity", 7.0],
	"Melbourne": ["FlindersClocks", 5.0],
	"Dunedin": ["StPauls", 5.0],
	"Buenos Aires": ["Obelisco", 7.0],
	"Lisbon": ["BicaFunicular", 3.5],
	"Marrakesh": ["Koutoubia", 7.0],
	"San Francisco": ["CoitTower", 5],
	"Paris": ["EiffelTower", 7.0],
	"Seattle": ["SpaceNeedle", 7.0],
	"Rotterdam": ["Erasmusbrug", 5.0],
	"Dubai": ["AtlantisPalm", 5.0],
	"Mumbai": ["GatewayOfIndia", 5.0],
	"Atlantic Road": ["FishingHuts", 3.5],
	"Auckland": ["SkyTower", 7.0],
	"La Paz": ["Illimani", 5.0],
	"Chongqing": ["LizibaStation", 7.0],
	"Brusio": ["BerninaLoop", 3.5],
	"Sani Pass": ["BasothoVillage", 3.5],
	"Nikkō": ["KegonFalls", 5.0],
	"Monte Carlo": ["CasinoMonteCarlo", 5.0],
	"Toronto": ["CNTower", 7.0],
	"Dakar": ["AfricanRenaissance", 5.0],
	"Bogotá": ["Monserrate", 5.0],
	"Hong Kong": ["BankOfChina", 7.0],
	"Addis Ababa": ["LionOfJudah", 5.0],
	"Mae Klong": ["WatBanLaem", 5.0],
	"Port Campbell": ["LimestoneCoast", 3.5],
	"Nazca": ["Hummingbird", 0.3],
	"Banff": ["Rockies", 5.0],
	"Kruger": ["ElephantHerd", 3.5],
	"Milford Road": ["FiordlandFalls", 5.0],
	"Guanajuato": ["GuanajuatoBasilica", 5.0],
	"New York": ["OneTimesSquare", 7.0],
	"Adelaide": ["OvalScoreboard", 3.5],
	"Cairo": ["CairoTower", 7.0],
	"Lagos": ["DanfoDepot", 3.5],
	"Singapore": ["Jewel", 3.5],
	"São Paulo": ["Copan", 5.0],
	"Harderwijk": ["DeHoop", 5.0],
	"London": ["WhiteTower", 7.0],
	"Gibraltar": ["RockOfGibraltar", 5.0],
	"Springfield": ["Route66", 5.0],
	"Kuala Lumpur": ["Petronas", 7.0],
	"Swindon": ["SwindonWorks", 3.5],
	"Rome": ["Colosseum", 4.8],
	"Agra": ["TajMahal", 4.8],
	"Petra": ["Treasury", 4.8],
	"Chichén Itzá": ["Kukulkan", 4.8],
	"Machu Picchu": ["SunTerraces", 4.8],
	"Beijing": ["GreatWall", 4.8],
	"Sydney": ["OperaHouse", 4.8],
	"Istanbul": ["HagiaSophia", 4.8],
	"Amsterdam": ["CanalRow", 4.8],
	"Venice": ["Rialto", 4.8],
	"Panama City": ["CanalLocks", 4.8],
	"Vancouver": ["ScienceWorld", 4.8],
	"Shanghai": ["PearlTower", 6.4],
	"Seoul": ["PalaceGate", 4.8],
	"Kyoto": ["YasakaPagoda", 6.4],
	"Bangkok": ["WatArun", 6.4],
	"Siem Reap": ["AngkorWat", 4.8],
	"Hạ Long": ["BayKarsts", 4.8],
	"Athens": ["Parthenon", 4.8],
	"Berlin": ["Brandenburg", 4.8],
	"Prague": ["CharlesBridge", 4.8],
	"Vienna": ["ViennaOpera", 4.8],
	"Budapest": ["Parliament", 4.8],
	"Copenhagen": ["Nyhavn", 4.8],
	"Los Angeles": ["Griffith", 4.8],
	"Las Vegas": ["VegasSphere", 4.8],
	"Washington DC": ["Capitol", 4.8],
	"Mexico City": ["Angel", 6.4],
	"Havana": ["Capitolio", 4.8],
	"New Orleans": ["StLouis", 4.8],
	"Nairobi": ["KICC", 6.4],
	"Victoria Falls": ["Falls", 4.8],
	"Zanzibar": ["WonderHouse", 4.8],
	"Tunis": ["BlueVillage", 4.8],
	"Luxor": ["LuxorPylons", 4.8],
	"Accra": ["BlackStar", 4.8],
	"Reykjavík": ["Hallgrim", 6.4],
	"Grand Canyon": ["Canyon", 4.8],
	"Kathmandu": ["Boudha", 4.8],
	"Mount Fuji": ["Fuji", 4.8],
	"Cappadocia": ["Balloons", 4.8],
	"Queenstown": ["Remarkables", 4.8],
	"Santiago": ["Costanera", 6.4],
	"Cartagena": ["ClockGate", 4.8],
	"Iguazú": ["Iguazu", 4.8],
	"Rapa Nui": ["Moai", 4.8],
	"Lima": ["Huaca", 4.8],
	"Tahiti": ["TahitianPeaks", 4.8],
	"Moscow": ["Basil", 4.8],
	"Abu Dhabi": ["GrandMosque", 4.8],
	"Bali": ["SplitGate", 4.8],
	"Niagara Falls": ["Horseshoe", 4.8],
}

var _preview := false

func build(art: Streetscape) -> void:
	town = art.town
	var spec: Array = MODELS[art.board.tour.name]
	var model: String = spec[0]
	var parcel := _reserve(art, model, spec[1])
	if not parcel:
		push_error("No clear view of " + model)
		return
	root = Node3D.new()
	parcel.add_child(root)
	offshore = parcel.position.y < -0.2
	root.scale = Vector3.ONE * (art.footprints.back().size.x / 6.0)
	if not offshore and model != "Hummingbird":
		town._shadow(root, Vector3(0.24, 0.038, 0.22), Vector2(5.9, 3.9))
	assemble(model)

# The tour preview uses the same geometry without reserving a street parcel.
func preview(builder: Town, lot: Node3D, city: String) -> void:
	town = builder
	root = lot
	_preview = true
	assemble(MODELS[city][0])

func assemble(model: String) -> void:
	match model:
		"SagradaFamilia": _sagrada_familia()
		"Corcovado": _corcovado()
		"TokyoTower": _tokyo_tower()
		"TableMountain": _table_mountain()
		"MarinaCity": _marina_city()
		"FlindersClocks": _flinders_clocks()
		"StPauls": _st_pauls()
		"Obelisco": _obelisco()
		"BicaFunicular": _bica_funicular()
		"Koutoubia": _koutoubia()
		"CoitTower": _coit_tower()
		"EiffelTower": _eiffel_tower()
		"SpaceNeedle": _space_needle()
		"Erasmusbrug": _erasmusbrug()
		"AtlantisPalm": _atlantis_palm()
		"GatewayOfIndia": _gateway_of_india()
		"FishingHuts": _fishing_huts()
		"SkyTower": _sky_tower()
		"Illimani": _illimani()
		"LizibaStation": _liziba_station()
		"BerninaLoop": _bernina_loop()
		"BasothoVillage": _basotho_village()
		"KegonFalls": _kegon_falls()
		"CasinoMonteCarlo": _casino_monte_carlo()
		"CNTower": _cntower()
		"AfricanRenaissance": _african_renaissance()
		"Monserrate": _monserrate()
		"BankOfChina": _bank_of_china()
		"LionOfJudah": _lion_of_judah()
		"WatBanLaem": _wat_ban_laem()
		"LimestoneCoast": _limestone_coast()
		"Hummingbird": _hummingbird()
		"Rockies": _rockies()
		"ElephantHerd": _elephant_herd()
		"FiordlandFalls": _fiordland_falls()
		"GuanajuatoBasilica": _guanajuato_basilica()
		"OneTimesSquare": _one_times_square()
		"OvalScoreboard": _oval_scoreboard()
		"CairoTower": _cairo_tower()
		"DanfoDepot": _danfo_depot()
		"Jewel": _jewel()
		"Copan": _copan()
		"DeHoop": _de_hoop()
		"WhiteTower": _white_tower()
		"RockOfGibraltar": _rock_of_gibraltar()
		"Route66": _route66()
		"Petronas": _petronas()
		"SwindonWorks": _swindon_works()
		_: _monument(model)

## Use the fixed bake camera. Favor a large silhouette in the upper third,
## with an inland foreground option on coastlines. Exact street and queue
## tests run in score order, before ordinary buildings occupy any sites.
# Place the seaward models in the continuous water of their own board.
# Local +Z faces the quay. The second silhouette sits across the inlet.
func _water_site(art: Streetscape, model: String, height: float) -> Node3D:
	var frame := town.scenery_focus
	var basis := town.camera.global_basis
	var coast := float(art.board.tour.water)
	var distant := model in ["HarbourBridge","TahitianPeaks","BayKarsts","Morro"]
	var near_side := model in ["OperaHouse","Junks","Lagoon"]
	var u := -0.237 if distant else (0.212 if near_side else -0.04)
	var scale := frame.size.x * (0.055 if model in ["Junks","Lagoon","Dhows","Morro"] else 0.066)
	var yaw := -PI/2 if model=="Rialto" else 0.0
	var size := Vector2(6,4)*scale
	var depth := 3.0 if model=="Rialto" else 2.0
	var z := coast-depth*scale-0.05
	if distant:
		z -= scale*2.35 if model=="HarbourBridge" else scale*3.4
	elif model in ["Junks","Dhows"]:
		z -= 1.4
	var x := (frame.get_center().x+u*frame.size.x-z*basis.x.z)/basis.x.x
	var at := Vector3(x,-0.235,z)
	if art._hides_approach(at,size,yaw,height*scale): return null
	return art.site(model,at,size,height*scale,yaw,true)

func _reserve(art: Streetscape, model: String, height: float, secondary := false) -> Node3D:
	if art.board.tour.get("plan","")=="quay" and model in ["OperaHouse","HarbourBridge","Rialto","TahitianPeaks","BayKarsts","Morro","Junks","Lagoon","Dhows"]:
		var berth := _water_site(art,model,height)
		if berth: return berth
	if model == "BurjAlArab":
		var marina := Town.PALM_MARINA.get_center()
		var at := art.point(marina.x,marina.y)
		var lot := Vector2(6.9,4.6)
		if art.conflicts(at,lot,0,height*1.15).is_empty() and not art._hides_approach(at,lot,0,height*1.15):
			return art.site(model,at,lot,height*1.15)
	if model == "AtlantisPalm":
		# Extend the crescent into the water behind the outermost frond.
		var island := Town.PALM_BREAKWATER.get_center()
		var at := art.point(island.x,island.y)
		var lot := Vector2(8.4,5.6)
		if art.conflicts(at,lot,0.0,height*1.4).is_empty() and not art._hides_approach(at,lot,0.0,height*1.4):
			return art.site(model,at,lot,height*1.4)
	var frame := town.scenery_focus
	var basis := town.camera.global_basis
	var right := basis.x
	var up := Vector3(basis.y.x, 0, basis.y.z)
	up /= up.length_squared()
	var facing := atan2(basis.z.x, basis.z.z)
	var target := clampf(frame.size.x * 0.079, 0.86, 1.55)
	var partner := 0.0
	if secondary:
		target *= 1.05 if model=="GoldenGate" else 0.76
		partner = (art.footprints.front().position.dot(basis.y) - frame.get_center().y) / frame.size.y
	var candidates: Array[Dictionary] = []
	for scale_factor: float in [1.0, 0.84, 0.70, 0.55, 0.42, 0.32]:
		var scale := target * scale_factor
		if not secondary and art.board.tour.has("walk"):
			scale = maxf(scale, frame.size.x*0.051)
		var rise := height * scale * basis.y.y / frame.size.y
		for row in range(-14, 15):
			var v := row * 0.025
			if v + rise > 0.395: continue
			for col in range(-6, 7):
				var u := col * 0.05
				if absf(u) + 3.61 * scale / frame.size.x > 0.49: continue
				var p := frame.get_center() + Vector2(u, v) * frame.size
				var ground := right * p.x + up * p.y
				var at := art.point(ground.x, ground.z)
				if not art._land(at): continue
				var center := v + rise * 0.5
				var cost := absf(center - 0.235) if center > 0 else absf(center + 0.235) + 0.18
				if secondary:
					cost = absf(center + signf(partner)*0.265)
				cost += absf(u)*0.55 + (1.0-scale_factor)*0.85
				candidates.append({"at":at, "cost":cost, "scale":scale})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.cost < b.cost)
	for candidate in candidates:
		var size: Vector2 = Vector2(6,4) * candidate.scale
		var h: float = height * candidate.scale
		var at: Vector3 = candidate.at
		for yaw: float in [facing if model in ["Corcovado","Hummingbird","HillSign"] else facing + 0.34, facing - 0.34, 0.0, -PI/2]:
			if not art.conflicts(at,size,yaw,h).is_empty() or art._hides_approach(at,size,yaw,h): continue
			return art.site(model,at,size,h,yaw)
	return null

func _sagrada_familia() -> void:
	_terrace(Color("#8fa678"))
	_box(0,0.25,-0.2,4.1,1.34,1.94,STONE)
	for i in range(-3,4):
		_spire(i*0.55,1.58,-0.05,0.38,1.18,BRICK)
		_oval(i*0.55,0.85,0.78,0.36,1.02,0.15,CHARCOAL)
	for row in [-1,1]:
		for i in [-2,-1,1,2]:
			var x: float = i*0.97
			var z: float = row*0.94
			var h := 4.55-absf(x)*0.56
			_taper(x,0.25,z,0.44,0.18,h,Color("#be8e5d"))
			# Tall slotted belfries with contrasting stone ribs and mosaic crowns.
			for k in 3:
				var radius := 0.44-(0.92+k*0.79)*0.26/h
				_drum(x,1.18+k*0.79,z,radius,0.09,Color("#e5ba7d"),10)
				for side in [-1,1]:
					var slit := _box(x+side*0.10,1.30+k*0.79,z+row*(radius-0.045),0.105,0.50,0.09,Color("#563b39"))
					slit.rotation.x = -row*0.07
			_drum(x,h+0.17,z,0.245,0.14,IVORY,10)
			_spire(x,h+0.24,z,0.22,0.64,COPPER)
			_drum(x,h+0.58,z,0.18,0.13,GOLD)
			_oval(x,h+0.88,z,0.23,0.26,0.23,RED if absf(x)>1 else GOLD)
			for side in [-1,1]:
				_beam(Vector3(x+side*0.36,0.28,z+row*0.19),Vector3(x+side*0.13,h+0.13,z+row*0.13),0.082,STONE)
	# Six central towers. Leave sky between the main cross and the rear star.
	for x in [-0.63,0.63]:
		for z in [-0.45,0.45]:
			_taper(x,1.58,z,0.46,0.15,3.29,STONE)
			_oval(x,4.93,z,0.31,0.35,0.31,GOLD)
	_taper(0,1.58,-1.25,0.49,0.075,3.78,Color("#9db2bd"))
	for angle in [0.0,PI/3,-PI/3]:
		_box(0,5.56,-1.25,0.12,0.59,0.12,IVORY).rotation.z=angle
	_taper(0,1.6,0,0.78,0.13,4.42,Color("#edca98"),12)
	for j in 6:
		var a := j*TAU/6.0
		_beam(Vector3(0.60*cos(a),3.0,0.60*sin(a)),Vector3(0.14*cos(a),5.98,0.14*sin(a)),0.078,IVORY)
	_drum(0,5.96,0,0.24,0.13,GOLD)
	for vertical in [true,false]:
		_box(0,6.03 if vertical else 6.48,0,0.18 if vertical else 0.86,0.91 if vertical else 0.18,0.18,IVORY).set_meta("weather_surface",TownConditions.Surface.LAMP)
	# Three pointed entrance arches and glazed rose window.
	for i in [-1,0,1]:
		_oval(i*0.39,0.87,0.91,0.34,1.21 if i==0 else 0.94,0.27,Color("#453333"))
	_drum(0,1.65,0.93,0.30,0.12,BRICK,12).rotation.x=PI/2
	_drum(0,1.66,1.02,0.20,0.10,COPPER,8).rotation.x=PI/2
	for side in [-1,1]:
		for j in 3:
			_oval(side*2.62,0.39,(j-1)*1.25,0.46,0.69,0.54,PINE.lightened(j*0.08))

func _corcovado() -> void:
	_taper(0,0,0,1.94,0.74,1.82,PINE,9).scale.x=1.47
	_drum(0,1.80,0,0.79,0.18,STONE)
	for i in range(7):
		var a := i*TAU/7
		_oval(1.71*cos(a),0.47,1.13*sin(a),1.32,0.95,1.3,PINE.lightened(0.04*(i%4)))
	var figure := Node3D.new()
	root.add_child(figure)
	figure.rotation.y = 0.0 if _preview else atan2(town.camera.global_basis.z.x,town.camera.global_basis.z.z)-root.global_rotation.y
	root = figure
	_box(0,1.95,0,1.02,0.45,0.88,CHARCOAL)
	_taper(0,2.39,0,0.55,0.34,1.70,IVORY,8)
	_box(0,3.88,0,4.0,0.38,0.49,IVORY)
	for side in [-1,1]:
		_beam(Vector3(side*0.26,3.53,0),Vector3(side*1.84,4.01,0),0.24,IVORY)
		_box(side*2.12,4.00,0,0.33,0.14,0.22,IVORY)
	_oval(0,4.49,0,0.58,0.76,0.62,IVORY)

func _lattice(japan: bool) -> void:
	_terrace(Color("#89a873"))
	var levels := [0.27,1.85,3.06,4.88,5.66]
	var widths := [1.68,0.91,0.55,0.21,0.15]
	var metal := Color("#ea4d1a") if japan else Color("#835236")
	for x in [-1,1]:
		for z in [-1,1]:
			_box(x*1.6,0.10,z*1.60,0.56,0.37,0.56,STONE)
			_box(x*1.6,0.44,z*1.60,0.49,0.09,0.49,CHARCOAL)
		for j in 4:
			_box(x*2.47,0.14,(j-1.5)*0.83,0.46,0.16,0.63,PINE)
			_oval(x*2.47,0.40,(j-1.5)*0.83,0.40,0.44,0.48,Color("#679649"))
	for k in range(4):
		var a: float = widths[k]
		var b: float = widths[k+1]
		var y: float = levels[k]
		var top: float = levels[k+1]
		var tint := IVORY if japan and k%2==1 else metal
		for x in [-1,1]:
			for z in [-1,1]:
				var foot := Vector3(x*a,y,z*a)
				var end := Vector3(x*b,top,z*b)
				_beam(foot,end,0.17-k*0.024,tint).set_meta("weather_surface",TownConditions.Surface.BEACON)
				if k>0 or japan:
					_beam(foot,Vector3(-end.x,top,end.z),0.045,tint).set_meta("weather_surface",TownConditions.Surface.BEACON)
					_beam(foot,Vector3(end.x,top,-end.z),0.045,tint).set_meta("weather_surface",TownConditions.Surface.BEACON)
		if k != 2:
			var deck := b*2.48
			_box(0,top-0.13,0,deck,0.15,deck,metal).set_meta("weather_surface",TownConditions.Surface.BEACON)
			if k<2:
				_box(0,top,0,deck*0.96,0.16,deck*0.96,GLASS).set_meta("weather_surface",TownConditions.Surface.WINDOW)
				_box(0,top+0.16,0,deck,0.05,deck,IVORY if japan else metal)
				for side in [-1,1]:
					_box(0,top+0.14,side*deck*0.49,deck,0.043,0.07,GOLD).set_meta("weather_surface",TownConditions.Surface.LAMP)
		if k<3:
			var mid := (a+b)*0.5
			for side in [-1,1]:
				_box(0,(y+top)/2,mid*side,mid*2,0.066,0.066,tint)
				_box(mid*side,(y+top)/2,0,0.066,0.066,mid*2,tint)
	if not japan:
		for side in [-1,1]:
			for i in range(10):
				var a := i*PI/10
				var start := Vector3(cos(a)*1.28,0.86+sin(a)*0.92,side*1.18)
				var finish := Vector3(cos(a+PI/10)*1.28,0.86+sin(a+PI/10)*0.92,side*1.18)
				_beam(start,finish,0.14,metal)
				_beam(Vector3(start.z,start.y,start.x),Vector3(finish.z,finish.y,finish.x),0.14,metal)
	for i in range(6):
		_drum(0,5.68+i*0.21,0,0.104-i*0.011,0.22,IVORY if japan and i%2==0 else metal).set_meta("weather_surface",TownConditions.Surface.BEACON)

func _tokyo_tower() -> void:
	_lattice(true)

func _eiffel_tower() -> void:
	_lattice(false)

func _table_mountain() -> void:
	for i in range(7):
		var x := (i-3)*0.73
		var h := 3.34+0.11*sin(i*3.7) if i in [1,2,3,4,5] else 1.73
		_taper(x,0,-0.33,0.97,0.58,h,Color("#817d74").lightened(0.05*(i%3)),7).scale.x=0.81
		_drum(x,h,-0.33,0.61,0.14,Color("#929661"),7)
		_taper(x,0,0.61,0.88,0.17,h*0.72,PINE.lightened(i*0.034),7).scale.x=0.88
	_box(1.39,3.54,-0.35,0.51,0.4,0.55,IVORY)
	_beam(Vector3(1.39,3.86,-0.05),Vector3(-1.75,0.67,1.84),0.048,CHARCOAL)
	_drum(-0.17,1.79,0.94,0.25,0.42,RED)
	_drum(-0.17,1.94,0.94,0.26,0.19,GLASS)

func _marina_city() -> void:
	_terrace()
	for x in [-1.32,1.32]:
		_drum(x,0.24,0,0.83,5.80,CHARCOAL)
		for i in range(12):
			var y := 0.44+i*0.46
			_drum(x,y,0,1.09,0.13,STONE)
			if i>=4:
				for j in range(10):
					var a := j*TAU/10
					_drum(x+cos(a)*0.94,y,sin(a)*0.94,0.32,0.18,IVORY,7)
		_drum(x,6,0,1.15,0.17,STONE)
		_drum(x,6.17,0,0.52,0.30,SILVER)

func _flinders_clocks() -> void:
	_terrace()
	var ochre := Color("#d79739")
	_box(0,0.27,-0.24,5.71,1.85,2.06,ochre)
	_box(0,2.09,-0.24,5.79,0.24,2.13,COPPER)
	_windows(0,0.34,0.8,5.61,11,0.91)
	_windows(0,1.56,0.8,5.61,11)
	_box(0,0.28,0.41,2.21,2.32,1.53,ochre)
	_oval(0,1.07,1.17,1.66,1.89,0.12,CHARCOAL)
	_box(0,0.25,1.24,1.5,0.97,0.1,CHARCOAL)
	_box(0,1.34,1.31,2.18,0.33,0.18,BRICK)
	for i in range(7): _drum((i-3)*0.28,1.47,1.42,0.109,0.055,IVORY).rotation.x=PI/2
	_clock(0,2.21,1.22,0.32)
	_drum(0,2.58,0.38,1.12,0.26,COPPER)
	_oval(0,2.85,0.38,2.02,2.12,2.02,COPPER)
	_spire(0,3.8,0.38,0.22,0.89,COPPER)
	_box(-2.39,2.2,0,0.72,1.2,0.76,ochre)
	_clock(-2.39,2.98,0.4,0.29)
	_spire(-2.39,3.4,0,0.61,1.06,COPPER)

func _st_pauls() -> void:
	_terrace()
	_box(0,0.26,-0.38,3.68,2.37,2.68,IVORY)
	for s in [-1,1]:
		_box(s*0.66,3.14,-0.41,1.97,0.21,2.91,CHARCOAL).rotation.z=-s*0.76
		_box(s*1.42,0.25,0.68,1.08,3.67,1.16,STONE)
		_windows(s*1.42,2.67,1.28,0.9,2,0.95)
		for dx in [-0.43,0.43]:
			for dz in [-0.46,0.46]:
				_spire(s*1.42+dx,3.92,0.68+dz,0.18,0.83,IVORY)
	for i in range(-2,3):
		_oval(i*0.31,2.42,0.99,0.26,1.28-absf(i)*0.22,0.13,GLASS)
	_oval(0,0.96,1.00,1.02,1.45,0.19,CHARCOAL)

func _obelisco() -> void:
	_terrace(Color("#89b171"))
	_taper(0,0.28,0,0.84,0.40,5.9,IVORY,4).rotation.y=PI/4
	_taper(0,6.18,0,0.40,0.0,0.69,STONE,4).rotation.y=PI/4
	for side in [-1,1]:
		_box(0,5.62,side*0.32,0.21,0.35,0.05,CHARCOAL)
		_box(side*0.32,5.62,0,0.05,0.35,0.21,CHARCOAL)
		for i in range(4): _box(side*2,0.22,(i-1.5)*0.72,0.64,0.45,0.64,PINE)

func _bica_funicular() -> void:
	for i in range(10):
		var z := i*0.38-1.71
		var h := 1.53-i*0.15
		_box(0,0,z,5.7,h,0.39,STONE)
		for s in [-1,1]: _box(s*0.39,h,z,0.09,0.05,0.40,CHARCOAL)
	for s in [-1,1]:
		for i in range(3):
			var h := 3.14-i*0.47
			_box(2*s,0,(i-1)*1.27,1.49,h,1.24,[IVORY,Color("#5f9ab4"),Color("#efae84")][i])
			_box(2*s,h,(i-1)*1.27,1.56,0.16,1.27,BRICK)
			_windows(2*s,h-0.63,(i-1)*1.27+0.63,1.4,2)
	_box(0,0.72,0,1.83,1.24,2.36,GOLD)
	_box(0,1.87,0,1.88,0.93,2.38,IVORY)
	_windows(0,1.98,1.2,1.86,3,0.67)
	_box(0,2.78,0,2.06,0.18,2.55,CHARCOAL)
	_drum(0,1.48,1.22,0.17,0.06,IVORY).rotation.x=PI/2

func _koutoubia() -> void:
	_terrace()
	var clay := Color("#ca8b57")
	for i in range(5):
		_box((i-2)*1.01,0.25,-0.73,0.98,1.12,1.97,clay)
		_taper((i-2)*1.01,1.37,-0.73,0.70,0.05,0.62,COPPER,4).scale.z=1.63
	_box(0,0.27,0.42,1.95,4.36,1.95,clay)
	for y in [1.2,2.47,3.55]:
		_windows(0,y,1.41,1.57,3,0.69)
		for i in [-1,0,1]: _oval(i*0.52,y+0.6,1.41,0.32,0.5,0.065,GLASS)
	_box(0,4.44,0.42,1.99,0.17,1.99,COPPER)
	_box(0,4.61,0.42,2.09,0.21,2.09,IVORY)
	_box(0,4.82,0.42,0.96,0.93,0.96,clay)
	_oval(0,5.73,0.42,0.98,0.74,0.98,GOLD)
	for i in range(3): _drum(0,6.04+0.24*i,0.42,0.18-i*0.04,0.22,GOLD)

func _coit_tower() -> void:
	_taper(0,0,0,1.98,1.08,1.04,PINE,9).scale.x=1.42
	_drum(0,0.95,0,1.26,0.41,STONE)
	_taper(0,1.35,0,0.72,0.54,2.51,IVORY,12)
	_drum(0,3.82,0,0.63,0.78,GLASS)
	for i in range(10):
		var a := i*TAU/10
		_drum(cos(a)*0.63,3.85,sin(a)*0.63,0.09,0.82,IVORY,6)
	_drum(0,4.58,0,0.8,0.22,IVORY)

func _needle(kind: String) -> void:
	_terrace()
	var seattle := kind=="Seattle"
	var pod := 1.56 if seattle else (1.04 if kind=="Toronto" else 0.81)
	if seattle:
		for i in range(3):
			var axis := Vector3(cos(i*TAU/3),0,sin(i*TAU/3))
			_beam(axis*1.22+Vector3.UP*0.24,axis*0.19+Vector3.UP*2.6,0.19,IVORY)
			_beam(axis*0.19+Vector3.UP*2.6,axis*0.95+Vector3.UP*4.38,0.19,IVORY)
		_drum(0,0.27,0,0.17,4.23,RED)
	else:
		_taper(0,0.27,0,0.62,0.23,4.17,SILVER,8)
		_drum(0,3.48,0,pod*0.76,0.19,GLASS)
	_taper(0,4.04,0,0.42,pod,0.47,IVORY)
	_drum(0,4.51,0,pod*0.9,0.34,GLASS)
	_taper(0,4.85,0,pod*1.06,0.47,0.31,Color("#ef793a") if seattle else SILVER)
	_taper(0,5.16,0,0.24,0.11,0.82,IVORY)
	if kind=="Auckland": _drum(0,5.52,0,0.48,0.21,GLASS)
	for i in range(5): _drum(0,5.96+i*0.2,0,0.086,0.21,RED if kind=="Toronto" and i%2==0 else IVORY)

func _space_needle() -> void:
	_needle("Seattle")

func _sky_tower() -> void:
	_needle("Auckland")

func _cntower() -> void:
	_needle("Toronto")

func _erasmusbrug() -> void:
	_box(0,0,0,5.98,0.10,3.93,SEA)
	_box(0,0.6,0,5.98,0.21,1.31,CHARCOAL)
	for side in [-1,1]:
		_box(-1,0.1,side*0.52,0.76,0.54,0.45,STONE)
		var bend := Vector3(-1.48,2.56,side*0.15)
		var tip := Vector3(-0.64,4.81,0)
		_beam(Vector3(-1,0.72,side*0.62),bend,0.25,IVORY)
		_beam(bend,tip,0.24,IVORY)
		_beam(tip,Vector3(-2.87,0.81,side*0.59),0.065,SILVER)
		for i in range(8):
			_beam(tip.lerp(bend,i*0.10),Vector3(2.87-i*0.41,0.81,side*0.59),0.046,IVORY)

func _atlantis_palm() -> void:
	_terrace()
	var pink := Color("#eb957c")
	for s in [-1,1]:
		for i in range(3):
			var x: float = s*(1.12+i*0.67)
			var h := 3.49-i*0.52
			_box(x,0.25,0,0.79,h,1.66,pink)
			for j in range(4): _windows(x,0.47+j*h/5,0.84,0.70,2,0.27)
			_spire(x,h+0.22,0,0.52,0.92,COPPER)
		_beam(Vector3(s*0.82,1.64,0),Vector3(0,2.72,0),0.44,pink)
	_box(0,2.63,0,1.65,0.73,1.44,pink)
	_windows(0,2.84,0.73,1.59,5)
	_box(0,0.28,1.11,2.68,0.02,0.48,SEA)

func _gateway_of_india() -> void:
	_terrace()
	var ochre := Color("#be8b50")
	for s in [-1,1]:
		_box(s*1.70,0.27,0,1.68,2.55,1.98,ochre)
		for x in [1.03,2.41]:
			for z in [-0.92,0.92]:
				_drum(s*x,0.27,z,0.24,3.39,STONE,8)
				_oval(s*x,3.7,z,0.64,0.66,0.64,ochre)
		_oval(s*1.72,1.11,1.02,0.74,1.39,0.1,CHARCOAL)
		_beam(Vector3(s*0.99,1.79,0),Vector3(0,2.89,0),0.38,ochre)
	_box(0,2.76,0,5.31,0.26,2.16,STONE)
	_box(0,3,0,2.33,0.61,1.91,ochre)
	_windows(0,3.06,0.96,2.24,7,0.41)
	_oval(0,3.55,0,1.85,1.55,1.85,STONE)
	_spire(0,4.26,0,0.12,0.49,GOLD)

func _fishing_huts() -> void:
	_box(0,0,0,5.92,0.08,3.88,SEA)
	for i in range(3):
		var x := (i-1)*1.82
		var z := 0.38 if i==1 else -0.47
		for side in [-1,1]:
			_box(x+0.54*side,0.04,z+0.51,0.14,0.79,0.15,CHARCOAL)
			_box(x+0.38*side,1.89,z,1.12,0.21,1.96,CHARCOAL).rotation.z=-side*0.66
		_box(x,0.76,z,1.53,1.22,1.65,RED if i!=1 else GOLD)
		_windows(x,1.29,z+0.84,1.47,3)
		_box(x,0.71,z+1.02,1.77,0.14,0.46,STONE)


func _peak(x: float,z: float,w: float,h: float,tint: Color,snow: float) -> void:
	_taper(x,0,z,w,w*snow,h*(1.0-snow),tint,7).scale.z=0.74
	_taper(x,h*(1.0-snow),z,w*snow,0.04,h*snow,Color("#e4f4f3"),7).scale.z=0.74

func _illimani() -> void:
	for i in range(3):
		_peak((i-1)*1.57,-0.55,1.43,[3.85,4.9,4.21][i],Color("#68788c"),0.46)
	for i in range(7):
		var x := (i-3)*0.78
		var h := 0.72+0.37*(i%3)
		_box(x,0,0.97,0.74,h,1.12,BRICK.lightened(0.09*(i%4)))
		_windows(x,h-0.45,1.54,0.73,2,0.24)

func _liziba_station() -> void:
	_box(0,0,-0.57,3.36,6.34,1.84,STONE)
	_box(0,0,0.42,3.36,1.83,1.34,SILVER)
	_box(0,3.04,0.42,3.36,3.31,1.34,IVORY)
	for i in range(5):
		_windows(0,3.23+i*0.61,1.11,3.22,6)
		_box(0,3.1+i*0.61,1.15,3.49,0.09,0.25,SILVER)
	_box(0,1.89,0.95,5.94,0.18,0.64,CHARCOAL)
	for i in range(4):
		var x := (i-1.5)*1.41
		_box(x,2.09,0.97,1.37,0.75,0.77,IVORY)
		_box(x,2.17,1.37,1.34,0.13,0.05,COPPER)
		_windows(x,2.36,1.37,1.34,3,0.3)
	for x in [-2.52,2.52]: _box(x,0,0.95,0.25,1.94,0.37,STONE)

func _bernina_loop() -> void:
	_drum(0,0,0,1.91,0.09,Color("#719b60"),24).scale.x=1.51
	# A rising elliptical track on nine masonry arches.
	for i in range(36):
		var a := (i-6)*TAU/36
		var x := cos(a)*2.38
		var z := sin(a)*1.42
		var h := 0.26+i*0.066
		var yaw := atan2(-2.38*sin(a),1.42*cos(a))
		if i%4==0: _box(x,0,z,0.42,h,0.41,STONE)
		_box(x,h-0.16,z,0.57,0.26,0.55,STONE).rotation.y=yaw
		_box(x,h+0.10,z,0.4,0.06,0.54,CHARCOAL).rotation.y=yaw
		if i%4==1 or i%4==3:
			_box(x,h-0.29,z,0.52,0.16,0.42,STONE).rotation.y=yaw
		if i>=22 and i<=31:
			_box(x,h+0.16,z,0.49,0.46,0.44,RED).rotation.y=yaw
			_box(x,h+0.32,z,0.51,0.18,0.37,GLASS).rotation.y=yaw
			_box(x,h+0.61,z,0.48,0.07,0.44,SILVER).rotation.y=yaw

func _basotho_village() -> void:
	for i in range(3):
		var x := (i-1)*1.91
		var z := 0.83 if i==1 else -0.69
		_drum(x,0,z,0.79,1.06,Color("#9b7352"),10)
		_taper(x,1.04,z,1.01,0.09,1.19,Color("#d0a55f"))
		_box(x,0,z+0.79,0.37,0.81,0.08,CHARCOAL)
		_drum(x,2.18,z,0.11,0.17,CHARCOAL)
	for side in [-1,1]:
		for i in range(6): _box(side*(1.14+i*0.29),0,1.17,0.29,0.41,0.38,STONE)

func _falls(autumn: bool) -> void:
	var cliff := Color("#726451") if autumn else Color("#495d60")
	for i in range(9):
		var x := (i-4)*0.64
		var h := 3.45 if absf(x)<1.0 else 3.32+0.85*sin(i*1.81)
		var z := -0.92+absf(x)*0.25
		_taper(x,0,z,0.74,0.51,h,cliff.lightened(0.047*(i%4)),7).scale.x=0.58
		if absf(x)>0.8:
			_oval(x,h,z,0.91,0.85,0.99,[RED,GOLD,BRICK][i%3] if autumn else PINE)
	_oval(0,0.12,0.73,4.74,0.28,2.48,SEA)
	for j in range(5):
		var x := (j-2)*0.20
		_beam(Vector3(x,3.48,-0.39),Vector3(x*1.18,0.24,0.54),0.23,IVORY if j%2==0 else Color("#c2edef"))
		_oval(x*1.69,0.31,0.62,0.68,0.34,0.64,Color("#c5eef2"))
	if autumn:
		for x in [-2.21,2.21]: _box(x,0,1.43,0.21,0.86,0.25,RED)
		for i in range(9): _box((i-4)*0.58,0.71+0.39*cos(i*0.39-1.56),1.45,0.63,0.2,0.71,RED)

func _kegon_falls() -> void:
	_falls(true)

func _fiordland_falls() -> void:
	_falls(false)

func _casino_monte_carlo() -> void:
	_terrace()
	_box(0,0.28,-0.27,5.53,2.06,2.26,IVORY)
	_oval(0,2.36,-0.33,4.81,1.89,2.36,COPPER)
	_windows(0,0.44,0.87,5.2,10,1.48)
	for s in [-1,1]:
		var x: float = s*1.78
		_box(x,0.26,0.62,1.21,2.85,1.26,STONE)
		_windows(x,1.85,1.26,1.0,2,0.93)
		_oval(x,3.17,0.62,1.37,1.41,1.37,COPPER)
		_spire(x,3.76,0.62,0.2,0.83,GOLD)
	_box(0,2.18,1.03,2.38,0.53,0.74,STONE)
	_clock(0,2.7,1.39,0.39)
	for i in range(4): _drum((i-1.5)*0.64,0.2,1.25,0.11,1.99,IVORY)

func _african_renaissance() -> void:
	_taper(0,0,0,1.91,1.04,1.32,Color("#946451")).scale.x=1.52
	_box(0,1.26,0,2.53,0.29,1.92,STONE)
	for i in range(3):
		var x: float = [-0.83,0.12,1.04][i]
		var y := 1.52 if i<2 else 3.42
		var h: float = [1.98,2.65,1.08][i]
		_oval(x,y+h*0.9,0,h*0.24,h*0.26,h*0.24,BRONZE)
		_beam(Vector3(x-0.14,y+0.34*h,0),Vector3(x+0.08,y+0.72*h,0),h*0.28,BRONZE)
		for side in [-1,1]:
			_beam(Vector3(x+side*h*0.19,y,0),Vector3(x-0.1,y+h*0.41,0),h*0.15,BRONZE)
	_beam(Vector3(-1.12,2.75,0),Vector3(-2.25,2.19,0),0.24,BRONZE)
	_beam(Vector3(-0.93,2.73,0),Vector3(0.18,3.43,0),0.31,BRONZE)
	_beam(Vector3(0.15,3.39,0),Vector3(1.29,3.53,0),0.39,BRONZE)
	_beam(Vector3(1.09,4.14,0),Vector3(2.24,4.74,0),0.16,BRONZE)

func _monserrate() -> void:
	_taper(0,0,0,1.95,0.92,2.41,PINE,9).scale.x=1.52
	_box(0,2.35,-0.28,1.84,1.14,1.67,IVORY)
	_box(0,3.48,-0.28,1.95,0.19,1.76,BRICK)
	_box(0,2.29,0.45,0.75,1.86,0.65,IVORY)
	_spire(0,4.15,0.45,0.49,0.81,CHARCOAL)
	_oval(0,2.79,0.79,0.42,0.84,0.05,CHARCOAL)
	for i in range(11): _box(0,0.19*i,1.88-0.1*i,0.74,0.23,0.18,STONE)

func _bank_of_china() -> void:
	_terrace()
	for i in range(4):
		var x := (i%2-0.5)*1.51
		var z := (floori(i/2.0)-0.5)*1.51
		var h := 5.84-i*0.94
		_box(x,0.24,z,1.5,h,1.50,GLASS.lightened(i*0.06))
		for k in range(3):
			var a := Vector3(x-0.73,0.28+k*h/3,z+0.76)
			_beam(a,a+Vector3(1.46,h/3,0),0.088,SILVER)
			_beam(a+Vector3(1.46,0,0),a+Vector3(0,h/3,0),0.088,SILVER)
		for s in [-1,1]:
			_box(x+0.74*s,0.24,z+0.76,0.081,h,0.081,IVORY)
			_beam(Vector3(x+0.76*s,0.3,z-0.73),Vector3(x+0.76*s,h+0.24,z+0.73),0.11,SILVER)
	for x in [-1.34,-0.19]: _box(x,6,-0.7,0.08,0.94,0.08,SILVER)

func _lion_of_judah() -> void:
	_terrace()
	for i in range(3):
		_box(0,0.25+i*0.6,0,3.04-0.38*i,0.61,1.95-0.26*i,CHARCOAL)
	_box(0,2.05,0,2.64,0.16,1.64,GOLD)
	_oval(0,3.07,0,2.33,0.99,0.87,BRONZE)
	for x in [-0.77,0.74]:
		for z in [-0.27,0.27]: _box(x,2.21,z,0.27,0.79,0.26,BRONZE)
	_oval(0.97,3.52,0,1.13,1.55,1.22,BRONZE)
	_box(1.44,3.33,0.14,0.67,0.51,0.65,BRONZE)
	_taper(1.09,4.13,0,0.31,0.46,0.39,GOLD)
	_beam(Vector3(-0.95,3.14,0),Vector3(-1.79,2.44,0),0.16,BRONZE)
	_beam(Vector3(1.25,2.39,0.61),Vector3(2.15,4.82,0.61),0.074,GOLD)
	_box(2.34,3.84,0.61,0.97,0.69,0.1,BRONZE)

func _wat_ban_laem() -> void:
	_terrace()
	_box(0,0.26,0,3.51,1.43,2.63,IVORY)
	_windows(0,0.34,1.33,3.46,5,1.08)
	for k in range(3):
		var y := 1.57+k*0.63
		var w := 2.06-k*0.37
		var d := 3.52-k*0.39
		for side in [-1,1]:
			var x: float = side*w*0.44
			_box(x,y+0.39,0,w,0.19,d,RED).rotation.z=-side*0.53
			_box(x,y+0.49,d/2,w,0.095,0.1,GOLD).rotation.z=-side*0.53
			_spire(x*2,y,0.48*d,0.12,0.72,GOLD)
	_spire(0,3.57,0,0.46,1.39,GOLD)


func _limestone_coast() -> void:
	for i in range(5):
		var x := (i-2)*1.09
		var h := 1.79+0.47*(i%3)
		var z := -0.7+0.39*sin(i*1.64)
		_taper(x,0,z,0.86,0.66,h,Color("#c38450"),7).scale.z=1.21
		_drum(x,h,z,0.69,0.18,Color("#888e55"),7)
		for j in range(3): _drum(x,0.4+j*0.44,z,0.83-j*0.045,0.07,STONE,7).scale.z=1.23
		_box(x,0.31,1.24,1.15,0.13,0.77,Color("#a97449"))
		_box(x,0.0,1.24,0.13,0.81,0.12,CHARCOAL)
	_box(0,0.77,1.24,5.58,0.064,0.08,CHARCOAL)

func _hummingbird() -> void:
	# Long bill, fanned primaries and tail traced into the pampa.
	_box(0,0,0,5.98,0.055,3.96,Color("#b87948") if _preview else town.ground_color)
	var outline := PackedVector2Array([
		Vector2(2.9,0.24),Vector2(0.91,0.13),Vector2(0.69,-0.13),Vector2(0.32,-0.08),
		Vector2(-0.25,-1.76),Vector2(-0.46,-1.76),Vector2(-0.22,-0.55),
		Vector2(-0.81,-1.80),Vector2(-0.99,-1.70),Vector2(-0.59,-0.52),
		Vector2(-1.31,-1.64),Vector2(-1.53,-1.55),Vector2(-0.83,-0.38),
		Vector2(-1.79,-1.28),Vector2(-1.98,-1.11),Vector2(-1.12,-0.09),
		Vector2(-2.82,-0.36),Vector2(-2.82,-0.14),Vector2(-1.48,0.12),
		Vector2(-2.84,0.34),Vector2(-2.8,0.57),Vector2(-1.21,0.38),
		Vector2(-2.04,1.25),Vector2(-1.85,1.48),Vector2(-0.81,0.43),
		Vector2(-1.44,1.64),Vector2(-1.23,1.75),Vector2(-0.52,0.55),
		Vector2(-0.83,1.79),Vector2(-0.61,1.81),Vector2(-0.14,0.61),
		Vector2(0.51,0.44),Vector2(0.85,0.31),Vector2(2.9,0.24)])
	for i in range(outline.size()-1):
		var a := outline[i]
		var b := outline[i+1]
		# Preserve a narrow edge of exposed earth along the engraving.
		# Like painted road markings, the two strokes retain their colors.
		var edge := _beam(Vector3(a.x,0.051,a.y),Vector3(b.x,0.051,b.y),0.144,Color("#985837"))
		var line := _beam(Vector3(a.x,0.094,a.y),Vector3(b.x,0.094,b.y),0.086,IVORY)
		edge.set_meta("weather_surface",TownConditions.Surface.MARKING)
		line.set_meta("weather_surface",TownConditions.Surface.MARKING)

func _rockies() -> void:
	_peak(0,-0.46,1.92,4.95,Color("#586f7b"),0.38)
	for side in [-1,1]:
		_peak(side*1.77,0.03,1.21,3.12+side*0.41,Color("#77909b"),0.26)
	_oval(0,0.09,1.13,5.42,0.21,1.63,Color("#37bfc0"))
	for i in range(6): _taper((i-2.5)*0.92,0,1.61,0.32,0,0.92+0.31*(i%3),PINE,6)

func _elephant_herd() -> void:
	# Thorn tree, adult and calf beside a pan.
	_box(-1.45,0,-0.86,0.26,2.52,0.24,Color("#735243"))
	for s in [-1,1]:
		_beam(Vector3(-1.45,1.39,-0.86),Vector3(-1.45+s,2.71,-0.86),0.14,CHARCOAL)
		_oval(-1.45+s*0.52,2.68,-0.86,2.06,0.7,2.17,Color("#708742"))
	for i in range(2):
		var k := 1.0 if i==0 else 0.59
		var x := 0.76 if i==0 else -1.34
		var z := -0.11 if i==0 else 1.13
		var hide := Color("#767983")
		_oval(x,1.13*k,z,2.5*k,1.77*k,1.33*k,hide)
		for side in [-1,1]:
			for leg in [-1,1]:
				_box(x+side*0.70*k,0,z+leg*0.39*k,0.39*k,0.76*k,0.4*k,hide)
			_oval(x+0.86*k,1.46*k,z+side*0.55*k,1.03*k,1.34*k,0.48*k,hide.darkened(0.16))
			_beam(Vector3(x+1.39*k,1.19*k,z+side*0.31*k),Vector3(x+2.09*k,0.86*k,z+side*0.43*k),0.106*k,IVORY)
		_oval(x+1.21*k,1.39*k,z,1.16*k,1.23*k,1.08*k,hide)
		_beam(Vector3(x+1.62*k,1.46*k,z),Vector3(x+1.92*k,0.19*k,z),0.29*k,hide)

func _guanajuato_basilica() -> void:
	_terrace()
	_box(0,0.29,-0.21,3.75,1.95,2.25,GOLD)
	_drum(0,2.21,-0.49,1.17,0.49,STONE)
	_oval(0,2.66,-0.49,2.19,2.21,2.19,RED)
	_spire(0,3.65,-0.49,0.18,0.73,IVORY)
	for side in [-1,1]:
		var x: float = side*1.42
		_box(x,0.28,0.94,1.01,2.1,1.0,GOLD)
		for i in range(2):
			_box(x,2.35+i*0.74,0.94,1.12,0.14,1.12,BRICK)
			_box(x,2.49+i*0.74,0.94,0.89,0.63,0.89,IVORY)
			_windows(x,2.56+i*0.74,1.40,0.88,2,0.46)
		_spire(x,3.81,0.94,0.61,1.08,RED)
	_oval(0,1.11,0.93,1.12,1.83,0.18,CHARCOAL)

func _one_times_square() -> void:
	_box(0,0,-0.31,2.41,5.58,2.47,CHARCOAL)
	for i in range(5):
		var y := 0.19+i*1.06
		var tint: Color = [Color("#ef4564"),Color("#4983bf"),GOLD,COPPER,RED][i]
		_box(0,y,0.98,2.29,0.93,0.12,tint).set_meta("weather_surface",TownConditions.Surface.BEACON)
		for s in [-1,1]:
			_box(s*1.23,y,-0.3,0.13,0.91,2.28,tint.darkened(0.15)).set_meta("weather_surface",TownConditions.Surface.BEACON)
			_box(s*0.39,y+0.39,1.08,0.83,0.15,0.05,IVORY).rotation.z=s*0.54*(-1 if i%2 else 1)
	_box(0,5.57,-0.11,0.1,1.37,0.1,SILVER)
	_oval(0,6.36,-0.11,0.99,0.99,0.99,Color("#60d6e0")).set_meta("weather_surface",TownConditions.Surface.BEACON)
	# Wrap the ticker around the base and leave the red stairs in Duffy Square.
	for side in [-1,1]:
		_box(side*1.82,0,-0.46,1.07,3.37,2.23,CHARCOAL)
		for j in 3:
			_box(side*1.82,0.24+j*1.02,0.69,0.98,0.92,0.09,[IRIS,GOLD,COPPER][(j+side+1)%3]).set_meta("weather_surface",TownConditions.Surface.DISPLAY)
	_box(0,0.41,1.24,4.52,0.37,0.29,CHARCOAL)
	for i in 13:
		_box((i-6)*0.33,0.55,1.4,0.23,0.11,0.03,IVORY if i%4 else GOLD).set_meta("weather_surface",TownConditions.Surface.DISPLAY)

func _oval_scoreboard() -> void:
	_box(0,0,-0.34,4.31,2.27,1.32,Color("#4b6043"))
	_box(0,2.27,-0.34,4.66,0.18,1.67,IVORY)
	for i in range(4):
		_box(0,i*0.49+0.14,0.34,4.22,0.061,0.08,IVORY)
		_windows(0,i*0.49+0.24,0.36,4.07,8,0.32)
		for j in range(8): _box((j-3.5)*0.51,i*0.49+0.29,0.4,0.11,0.18,0.07,IVORY)
	_clock(0,2.68,0.38,0.53)
	for x in [-2.64,2.64]:
		_box(x,0,-0.29,0.08,3.34,0.08,IVORY)
		_box(x-0.14,2.94,-0.29,0.46,0.36,0.063,RED)
	for i in range(3): _box(0,0,0.79+i*0.41,5.19,0.42-i*0.11,0.38,STONE)

func _cairo_tower() -> void:
	_terrace()
	_drum(0,0.24,0,1.42,0.46,BRICK)
	_taper(0,0.67,0,0.78,0.42,3.05,CHARCOAL)
	_taper(0,3.72,0,0.42,0.91,1.36,CHARCOAL)
	for i in range(10):
		for j in range(5):
			var a := i*TAU/10
			var r: float = [0.88,0.76,0.65,0.56,0.68,1.03][j]
			var t: float = [0.76,0.65,0.56,0.68,1.03][j]
			for side in [-1,1]:
				var b: float = a+side*PI/5
				_beam(Vector3(cos(a)*r,0.68+j*0.87,sin(a)*r),Vector3(cos(b)*t,1.55+j*0.87,sin(b)*t),0.085,STONE)
	_drum(0,5,0,1.08,0.21,IVORY)
	_drum(0,5.21,0,0.89,0.47,GLASS)
	_drum(0,5.68,0,0.95,0.18,STONE)
	_spire(0,5.86,0,0.15,1.04,RED)

func _danfo_depot() -> void:
	_box(0,0,0,5.91,0.12,3.87,Color("#797f73"))
	for i in range(4):
		var x := (i-1.5)*1.41
		var z := 0.47 if i%2==0 else 0.04
		_box(x,0.19,z,1.12,1.02,2.29,GOLD)
		_box(x,0.71,z,1.13,0.41,2.31,CHARCOAL)
		_box(x,0.39,z,1.15,0.085,2.34,CHARCOAL)
		_box(x,0.55,z,1.15,0.074,2.34,CHARCOAL)
		for side in [-1,1]:
			_box(x+side*0.36,0.3,z+1.18,0.21,0.15,0.08,IVORY)
			_box(x+side*0.49,0.1,z+0.68,0.24,0.29,0.36,CHARCOAL)
			_box(x+side*0.59,0,-1.51,0.12,1.98,0.14,IVORY)
		_box(x,1.97,-1.12,1.4,0.17,1.69,SEA if i%2 else GLASS)

func _jewel() -> void:
	_drum(0,0,0,1.87,0.34,PINE,32).scale.x=1.47
	_drum(0,0.34,0,0.91,0.12,SEA)
	_taper(0,0.45,0,0.27,0.58,2.17,Color("#8cdfe6"),18)
	for i in range(24):
		var a := i*TAU/24
		var b := (i+1)*TAU/24
		var prev := Vector3.ZERO
		for j in range(6):
			var r: float = [1.84,1.78,1.54,1.06,0.74,0.54][j]
			var y: float = [0.35,1.49,2.22,2.88,2.98,2.61][j]
			var p := Vector3(1.46*r*cos(a),y,r*sin(a))
			var q := Vector3(1.46*r*cos(b),y,r*sin(b))
			_beam(p,q,0.091,SILVER)
			if j>0:
				_beam(p,prev,0.068,IVORY)
				if sin(a)<0.35 or j>=4: _beam(q,prev,0.17,SEA)
			prev=p
		if i%2==0: _oval(cos(a)*1.73,0.65,sin(a)*1.23,0.74,0.72,0.65,COPPER)

func _copan() -> void:
	for i in range(11):
		var x := (i-5)*0.425
		var z := sin(x*1.37)*0.72
		var yaw := -atan(cos(x*1.37)*0.98)
		_box(x,0,z,0.72,4.16,1.24,GLASS).rotation.y=yaw
		for j in range(12): _box(x,0.36+j*0.34,z,0.78,0.13,1.55,IVORY).rotation.y=yaw
	_box(0,0,1.61,4.84,0.35,0.55,STONE)

func _de_hoop() -> void:
	_taper(0,0,0,1.36,0.78,1.59,BRICK,8)
	_drum(0,1.55,0,1.54,0.17,IVORY)
	_taper(0,1.71,0,0.95,0.57,2.03,CHARCOAL,8)
	_oval(0,3.74,0,1.49,1.04,1.42,COPPER)
	for i in range(4):
		var a := 0.58+i*PI/2
		var axis := Vector3(cos(a),sin(a),0)
		var hub := Vector3(0,2.98,1.37)
		_beam(hub,hub+axis*2.25,0.12,CHARCOAL)
		var p := hub+axis*1.44
		_box(p.x,p.y-0.19,p.z,1.41,0.38,0.084,IVORY).rotation.z=a
	_drum(0,2.87,1.41,0.25,0.22,RED).rotation.x=PI/2

func _white_tower() -> void:
	_terrace(Color("#81a167"))
	_box(0,0.26,0,4.02,3.28,2.74,STONE)
	_box(0,3.51,0,4.13,0.2,2.89,IVORY)
	_box(0,3.71,0,3.54,0.38,2.36,CHARCOAL)
	for i in range(3): _windows(0,0.81+i*0.89,1.39,3.61,6,0.54)
	for x in [-1.94,1.94]:
		for z in [-1.32,1.32]:
			_drum(x,0.27,z,0.56,4.14,IVORY,8)
			_oval(x,4.52,z,1.18,1.35,1.18,CHARCOAL)
			_spire(x,4.97,z,0.28,0.94,CHARCOAL)

func _rock_of_gibraltar() -> void:
	for i in range(6):
		var h := 4.86-i*0.78
		var x := (i-2.5)*0.91
		_taper(x,0,0,0.68,0.54,h,Color("#99998d").lightened(0.03*i),7).scale.z=2.47
		_drum(x,h,0,0.53,0.11,PINE,7).scale.z=2.53
		if i%2==0: _box(x,0,1.51,0.95,0.38,0.54,IVORY)

func _route66() -> void:
	_box(0,0,-0.28,5.73,1.29,1.87,Color("#7cbec1"))
	_box(0,1.28,-0.28,5.92,0.27,2.31,RED)
	_windows(0,0.38,0.67,5.63,8,0.72)
	_box(0,0,1.1,0.23,3.91,0.21,CHARCOAL)
	_box(0,2.03,1.1,3.16,2.11,0.24,RED)
	_box(0,2.17,1.23,2.87,1.84,0.13,GLASS)
	for s in [-1,1]:
		var x: float=s*0.63
		for y in [2.38,2.98,3.61]: _box(x,y,1.33,0.86,0.17,0.06,IVORY)
		_box(x-0.37,2.39,1.33,0.17,1.35,0.06,IVORY)
		_box(x+0.37,2.39,1.33,0.17,0.69,0.06,IVORY)
	for j in range(9): _oval((j-4)*0.37,4.18,1.15,0.15,0.18,0.17,GOLD)

func _petronas() -> void:
	_terrace()
	for x in [-1.29,1.29]:
		for i in range(15):
			var r := 0.94-0.15*maxi(0,floori(i/3.0)-1)
			_drum(x,0.26+i*0.37,0,r,0.36,GLASS,12)
			_drum(x,0.53+i*0.37,0,r+0.09,0.12,SILVER,12)
		_spire(x,5.80,0,0.46,1.18,IVORY)
		_beam(Vector3(x,1.86,0),Vector3(0,3.13,0),0.16,SILVER)
	_box(0,3.1,0,1.72,0.42,0.55,SILVER)
	_box(0,3.22,0.29,1.64,0.18,0.07,GLASS)

func _swindon_works() -> void:
	_box(0,0,-0.97,5.83,1.94,1.57,BRICK)
	for i in range(3):
		var x := (i-1)*1.92
		_windows(x,0.44,-0.17,1.77,3,1.19)
		for side in [-1,1]: _box(x+0.44*side,2.11,-0.97,1.17,0.17,1.91,CHARCOAL).rotation.z=-side*0.48
	_box(0,0.39,0.96,4.94,0.36,1.06,RED)
	_box(-1.72,0.72,0.96,1.33,1.46,1.19,PINE)
	_box(-1.72,2.12,0.96,1.48,0.19,1.37,CHARCOAL)
	_windows(-1.72,1.42,1.56,1.26,2,0.52)
	_drum(0.56,-0.39,0.96,0.53,3.25,PINE).rotation.z=PI/2
	_drum(1.76,1.56,0.96,0.24,0.77,CHARCOAL)
	_drum(1.76,2.29,0.96,0.32,0.15,GOLD)
	for j in range(5): _drum((j-2)*0.88,0.37,1.57,0.43,0.16,CHARCOAL).rotation.x=PI/2
	_box(0,0.43,1.69,3.73,0.12,0.08,SILVER)
