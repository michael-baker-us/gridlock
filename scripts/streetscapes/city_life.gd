extends MultiMeshInstance3D
## Moving details share a single draw call. Positions come from the same site
## reservations and paved entrances as the baked or procedural buildings.
const District := preload("res://scripts/streetscapes/tour_district.gd")
const Flights := preload("res://scripts/streetscapes/bird_flights.gd")
const Field := preload("res://scripts/streetscapes/field_play.gd")
var flights := Flights.new()
var field: Field
var date_key := -1
var run_seed := -1
var last_weather := -1
var last_light := -1
var last_reduced := false
var landmark := ""
var parcel := Transform3D.IDENTITY
var parcel_scale := 1.0
var parcel_yaw := 0.0
var raining := false
var links := []
var arrivals := {}
var harbor := {}
var platform := {}
var plaza := {}
var crane := {}
var used := 0
var last := -1
var local_hour := -1
var last_hour := -1
var last_theme := -2
var surge_path := -1
var last_surge := -1
var open := false
const IVORY := Color("#fff2da")
const SLATE := Color("#32465a")
const GOLD := Color("#ffb137")

func build(town: Town) -> void:
	name = "StreetLife"
	town.add_child(self)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	multimesh.mesh = cube
	multimesh.instance_count = 288
	multimesh.visible_instance_count = 0
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material_override = material
	if town.board.tour.is_empty():
		field = Field.new()
		field.park(town.landmark_bounds["sports-stadium"])
		return
	var companion: String = District.PLACES.get(town.board.tour.get("name",""),"")
	var lots := {}
	for site in town.scenery_sites:
		lots[site.id] = site
		if site.role.begins_with("Arrival"):
			arrivals[int(site.role.trim_prefix("Arrival"))] = site
		if site.role == companion:
			landmark = companion
			parcel_scale = site.size.x/6.0
			parcel_yaw = site.yaw
			parcel = Transform3D(Basis(Vector3.UP,parcel_yaw).scaled(Vector3.ONE*parcel_scale),site.position)
		match site.role:
			"StadiumConcourse":
				if town.board.tour.feature in ["oval","stadium"]:
					field = Field.new()
					field.stadium(site,town.board.tour.feature=="oval")
			"Quay": harbor = site
			"GreenRail": platform = site
			"SpectatorForecourt": plaza = site
		if crane.is_empty() and town.board.level in [34,35,40,61] and site.role.begins_with("Outer") and site.height>1.8 and site.position.dot(town.camera.global_basis.y)>town.scenery_focus.get_center().y:
			crane = site
	for path in town.scenery_access:
		if not lots.has(path.id) or path.door.distance_to(path.end)<0.08: continue
		var site: Dictionary = lots[path.id]
		links.append({"door":path.door,"end":path.end,"yaw":site.yaw,"span":minf(1.1,site.size.x*0.38)})
		if links.size()==10: break

func set_date(town: Town, now: int, sample: Dictionary) -> void:
	if town.board.tour.is_empty(): return
	var key := Flights.local_date(town.board.tour.name,now,sample)
	if key == date_key and run_seed == town.board.seed_value: return
	date_key = key
	run_seed = town.board.seed_value
	flights.configure(town,key)
	last = -1

func block(at: Vector3, size: Vector3, color: Color, yaw := 0.0, tilt := 0.0) -> void:
	if used >= multimesh.instance_count: return
	var basis := Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,tilt)*Basis.from_scale(size)
	multimesh.set_instance_transform(used,Transform3D(basis,at))
	multimesh.set_instance_color(used,color)
	used += 1

func person(at: Vector3, index: int, seconds: float) -> void:
	var bob := 0.012*sin(index+seconds*9)
	block(at+Vector3.UP*0.10,Vector3(0.13,0.19,0.12),SLATE)
	block(at+Vector3.UP*(0.24+bob),Vector3(0.20,0.20,0.16),Traffic.PALETTE[index%6])
	block(at+Vector3.UP*(0.42+bob),Vector3.ONE*0.16,Color("#ce8762") if index%2 else Color("#f7c48d"))

	if raining and index%3 != 0:
		block(at+Vector3.UP*(0.55+bob),Vector3(0.39,0.06,0.39),GOLD if index%2 else IVORY,0.7)
		block(at+Vector3.UP*(0.61+bob),Vector3(0.28,0.07,0.28),Traffic.PALETTE[index%6],0.7)

# Match the local six-by-four frame used by the district mesh, including
# its rotation and scale. Animated pieces stay attached on baked boards.
func prop(at: Vector3, size: Vector3, tint: Color, tilt := 0.0) -> void:
	block(parcel*at,size*parcel_scale,tint,parcel_yaw,tilt)

func landmark_life(t: float) -> void:
	match landmark:
		"Sugarloaf","CableStation":
			for side in [-1,1]:
				var x: float = 0.59+side*1.04*sin(t*0.46+0.7)
				var hook := Vector3(x,3.51-(x+1.28)*0.82/3.66,0.64*side)
				prop(hook-Vector3.UP*0.13,Vector3(0.07,0.29,0.07),SLATE)
				prop(hook-Vector3.UP*0.63,Vector3(0.86,0.77,0.73),GOLD if landmark=="Sugarloaf" else Color("#ea5540"))
				prop(hook-Vector3.UP*0.52,Vector3(0.88,0.34,0.76),SLATE)
				prop(hook-Vector3.UP*0.25,Vector3(0.94,0.09,0.82),IVORY)
		"GreatWheel":
			var hub := Vector3(0,2.76,0.17)
			for i in 18:
				var a := i*TAU/18+t*0.22
				var radial := Vector3(cos(a),sin(a),0)*2.16
				prop(hub+radial*0.5,Vector3(2.16,0.05,0.05),IVORY,a)
				var cabin := hub+radial+Vector3(0,-0.16,0.11)
				prop(cabin,Vector3(0.35,0.32,0.47),Color("#297598"))
				prop(cabin+Vector3.UP*0.14,Vector3(0.39,0.07,0.50),GOLD if i%3==0 else IVORY)
		"Riverboat","Earnslaw":
			for i in 5:
				prop(Vector3(2.34*sin(t*0.7+i*0.37),0.15,1.62),Vector3(0.32,0.04,0.08),IVORY)
		"RedSteps":
			for i in 3:
				var step := pingpong(t*1.24+i*4.8,9)
				person(parcel*Vector3(0.48+i*0.48,0.4+roundf(step)*0.14,1.35-step*0.29),i+1,t)
		"Junks","Dhows","Longtails","Feluccas","Lagoon","ObeliskPool","LakeTorii","Waitemata","StarFerry","PortHercule","LondonArch","CoastLight","CanalLock":
			for i in (0 if landmark in ["Junks","Dhows","Longtails","Feluccas"] else 4):
				person(parcel*Vector3(2.54*sin(t*0.23+i*0.66),0.23,1.74),i,t)
			for i in 6:
				prop(Vector3(2.41*sin(t*0.45+2.4*i),0.11,1.16-i*0.41),Vector3(0.42,0.02,0.07),IVORY)
		"Mill":
			# The hub is baked into the brick tower. Each sail turns with its spar.
			var hub := Vector3(0,2.12,1.08)
			for i in 4:
				var a := i*PI/2+0.41+t*0.31
				var radial := Vector3(sin(a),cos(a),0)
				prop(hub+radial*0.89,Vector3(0.10,1.78,0.12),SLATE,-a)
				prop(hub+radial*1.18+Vector3(cos(a),-sin(a),0)*0.16,Vector3(0.30,1.13,0.075),IVORY,-a)
			prop(hub+Vector3.BACK*0.09,Vector3.ONE*0.32,Color("#bc4938"))
		"PraterWheel":
			var hub := Vector3(0,2.12,0.94)
			for i in 12:
				var a := i*TAU/12+0.41+t*0.105
				var radial := Vector3(cos(a),sin(a),0)
				var rim := hub+radial*1.64
				prop(hub+radial*0.82,Vector3(1.64,0.074,0.07),IVORY,a)
				var mid := a+PI/12
				prop(hub+Vector3(cos(mid),sin(mid),0)*1.584,Vector3(0.092,0.858,0.1),SLATE,mid)
				prop(rim-Vector3.UP*0.19,Vector3(0.48,0.43,0.54),Color("#c64735"))
				prop(rim-Vector3.UP*0.11,Vector3(0.50,0.16,0.56),Color("#ffdbc2"))
		"Chimneys","Andes","RanoKau","RiceFields","CliffPark","Acacias","HillSign","Urubamba","Siq","Cenote","LookoutCafe","GiraffeFamily","MountainLodge","Giza","PampaSpiral","AlpineChurch","BanffSprings","ValleySwingBridge":
			# Open countryside has no commuter loop.
			pass
		_:
			var commuters := landmark in ["MarketTrain","ElevatedLoop","SuburbanRail","TransMilenio","QueenStreetcar","CarRapide","HeritageTram","OshodiTerminal"]
			for i in 6:
				var walk := t*(0.39 if commuters else 0.24)+i*0.47
				var x := (-1 if i%2 else 1)*2.54*sin(walk)
				person(parcel*Vector3(x,0.16,1.48+0.33*(i%2)),i,t)

func sync(town: Town, m: Traffic, reduced: bool) -> void:
	var stamp := 0 if reduced else m.tick/3
	var hour: int = local_hour if local_hour>=0 else [12,8,13,19,23][town.time_of_day]
	var theme := m.city.seasonal_color
	if last == stamp and last_hour == hour and last_theme == theme and last_weather == town.weather and last_light == town.time_of_day and last_reduced == reduced: return
	last_weather = town.weather
	last_light = town.time_of_day
	last_reduced = reduced
	last_theme = theme
	last = stamp
	last_hour = hour
	open = hour>=8 and hour<22
	used = 0
	var t := stamp*0.05
	raining = town.weather == TownConditions.Weather.RAIN
	if field != null and open and town.time_of_day != TownConditions.TimeOfDay.NIGHT and town.weather in [TownConditions.Weather.CLEAR,TownConditions.Weather.OVERCAST]:
		var play_time := t+float(m.seed_value%97)*0.1
		if field.cricket: field.delivery(self,play_time)
		else: field.football(self,play_time)
	if m.tour.is_empty():
		multimesh.visible_instance_count = used
		return
	landmark_life(t)
	if town.span_bridge and town.span_bridge.style!="GorgeBridge":
		# Low launches fit under the deck. The water and the travel axis
		# both come from the span, including when the scene was baked.
		var span := town.span_bridge
		var heading := Vector3.BACK if span.east else Vector3.RIGHT
		var across := Vector3.RIGHT if span.east else Vector3.BACK
		var yaw := PI/2 if span.east else 0.0
		for side in [-1,1]:
			var u: float = side*(fposmod(t*1.46+27+side*9,54)-27)
			var keel: Vector3 = span.center+across*side*1.24+heading*u-Vector3.UP*0.44
			if span.east and m.tour.water!=null and keel.z<float(m.tour.water)+1.3: continue
			block(keel,Vector3(1.16,0.12,0.41),IVORY,yaw)
			block(keel+Vector3.UP*0.12,Vector3(0.68,0.14,0.35),GOLD if side==1 else SLATE,yaw)
			for j in [-1,1]:
				block(keel-heading*side*0.84+across*j*0.24,Vector3(0.64,0.022,0.06),IVORY,yaw+j*side*0.27)
	if landmark == "Sugarloaf":
		# Cross the full shoreline, inside the two rows of sailing boats.
		for i in 2:
			var at := Vector3(fposmod(1.8*t+33+i*7,64)-32,-0.16,float(m.tour.water)-4.6-1.2*i+0.36*sin(t+i))
			block(at,Vector3(1.16,0.09,0.34),GOLD if i else IVORY)
			person(at+Vector3.UP*0.04,i*3,t)
			for side in [-1,1]:
				block(at+Vector3(-0.74,0,side*0.20),Vector3(0.72,0.04,0.053),IVORY,side*0.25)
	for i in links.size():
		var path: Dictionary = links[i]
		var door: Vector3 = path.door
		var edge: Vector3 = path.end
		var right := Vector3.RIGHT.rotated(Vector3.UP,path.yaw)
		if theme >= 0:
			var color: Color = DriveRecords.Passport.COLORS[theme]
			var pole: Vector3 = edge + right*path.span + Vector3.UP*0.08
			block(pole+Vector3.UP*0.52,Vector3(0.035,1.05,0.035),SLATE)
			var flutter: float = path.yaw+0.15*sin(3*t+i)
			block(pole+Vector3.UP*0.96-right*0.18,Vector3(0.39,0.24,0.05),color,flutter)
			block(pole+Vector3.UP*0.89-right*0.18,Vector3(0.40,0.05,0.06),IVORY,flutter)
		if i%4==0 and town.board.tour.kind=="city":
			var out := Vector3.BACK.rotated(Vector3.UP,path.yaw)
			if not open:
				block(door+out*0.045+Vector3.UP*0.36,Vector3(0.54,0.65,0.06),SLATE,path.yaw)
				continue
			for j in 5:
				block(door+out*0.20+right*(j-2)*0.18+Vector3.UP*0.76,Vector3(0.18,0.12,0.48),IVORY if j%2 else (DriveRecords.Passport.COLORS[theme] if theme >= 0 else Color("#e44c39")),path.yaw)
			block(door+right*0.37+out*0.1+Vector3.UP*0.52,Vector3(0.22,0.15,0.12),GOLD,path.yaw)
		var walk := fposmod(t*0.16+i*0.37,1.0)
		if walk<0.80:
			var at := edge+right*lerpf(-path.span,0,walk/0.52) if walk<0.52 else edge.lerp(door,(walk-0.52)/0.28)
			person(at+Vector3.UP*0.07,i,t)
	var wave: float = 0 if reduced else clampf((m.tick-m.city.surge_start)/300.0,0,1) if m.city.surge_start>=0 else 0.0
	if not plaza.is_empty():
		for i in 9:
			var z := 1.32-2.55*clampf(t*0.48-i*0.06,0,1)+2.5*clampf(wave*1.6-i*0.07,0,1)
			person(plaza.position+Vector3((i%3-1)*0.38,0.08,z*0.72+(i/3-1)*0.25).rotated(Vector3.UP,plaza.yaw),i,t)
	if not platform.is_empty():
		var scale_value: float = platform.size.x/6.0
		var timer: float = (m.tick-m.city.surge_start)/60.0 if m.city.surge_start>=0 else (m.tick-m.city.surge_due)/60.0
		if timer>5.5: timer = (m.tick-m.city.surge_due)/60.0
		var direction := 1.0 if (m.city.surge_count+int(timer<0))%2==1 else -1.0
		var x := 0.0 if reduced else direction*(-1.6+1.6*smoothstep(-3,0,timer)+1.6*smoothstep(2.5,5.5,timer))
		for i in 2:
			var p: Vector3 = platform.position+Vector3(x-0.68+i*1.36,2.14,0).rotated(Vector3.UP,platform.yaw)*scale_value
			block(p,Vector3(1.31,0.78,0.96)*scale_value,Color("#419064"),platform.yaw)
			block(p+Vector3.UP*0.44*scale_value,Vector3(1.32,0.12,1.0)*scale_value,IVORY,platform.yaw)
			for j in 4:
				block(p+Vector3(j*0.3-0.45,0.12,0).rotated(Vector3.UP,platform.yaw)*scale_value,Vector3(0.24,0.28,0.98)*scale_value,SLATE,platform.yaw)
	if not harbor.is_empty():
		var yaw: float = harbor.yaw
		var x: float = (harbor.size.x*0.5-1.0)*sin(t*0.25)
		var p: Vector3 = harbor.position+Vector3(x,0.14,0).rotated(Vector3.UP,yaw)
		block(p,Vector3(1.45,0.19,0.54),Color("#256a8b"),yaw)
		block(p+Vector3.UP*0.19,Vector3(0.94,0.24,0.45),IVORY,yaw)
		block(p+Vector3.UP*0.36,Vector3(0.50,0.13,0.34),GOLD,yaw)
	if not crane.is_empty():
		var p: Vector3 = crane.position+Vector3.UP*(crane.height+1.6)
		var yaw: float = crane.yaw+0.6*sin(t*0.35)
		block(p-Vector3.UP*0.78,Vector3(0.18,1.94,0.18),GOLD)
		block(p+Vector3.RIGHT.rotated(Vector3.UP,yaw)*0.58,Vector3(2.6,0.16,0.16),GOLD,yaw)
		var h := 0.58+sin(t*0.95)*0.28
		var hook := p+Vector3.RIGHT.rotated(Vector3.UP,yaw)*1.62
		block(hook-Vector3.UP*h*0.5,Vector3(0.028,h,0.028),SLATE)
		block(hook-Vector3.UP*h,Vector3(0.36,0.19,0.3),Color("#cd5b3b"),yaw)
	if not plaza.is_empty() and town.time_of_day in [TownConditions.TimeOfDay.SUNSET,TownConditions.TimeOfDay.NIGHT]:
		for edge in [-1,1]:
			var at: Vector3 = plaza.position + Vector3(edge*plaza.size.x*0.41,0,0).rotated(Vector3.UP,plaza.yaw)
			block(at+Vector3.UP*0.95,Vector3(0.075,1.9,0.075),SLATE)
			for light in 3:
				block(at+Vector3((light-1)*0.20,1.93,0).rotated(Vector3.UP,plaza.yaw),Vector3(0.17,0.22,0.2),Color(1,0.93,0.65),plaza.yaw)
	if m.level == 61 and not reduced:
		# Final approach behind the terminal, well above the car lanes.
		var seconds := fposmod(t+3.0,24.0)
		if seconds < 9:
			var at := Vector3(18-4*seconds,7.6-0.52*seconds,-6.0)
			block(at,Vector3(2.75,0.39,0.40),IVORY)
			block(at,Vector3(0.48,0.12,3.1),IVORY)
			block(at+Vector3(1.12,0.27,0),Vector3(0.52,0.56,0.12),Color("#ea5950"))
			block(at+Vector3(1.02,0.06,0),Vector3(0.30,0.11,1.25),IVORY)
			for side in [-1,1]:
				block(at+Vector3(-0.15,-0.12,side*0.78),Vector3(0.44,0.18,0.20),SLATE)
				block(at+Vector3(0,0,side*1.52),Vector3(0.36,0.14,0.14),GOLD)
	var boarding := _passengers(m,t,reduced)
	if not boarding and m.city.surge_left>0 and arrivals.has(m.city.surge_lane):
		var curb: Dictionary = arrivals[m.city.surge_lane]
		for i in 3:
			var progress := smoothstep(0.0,1.8,(m.tick-m.city.surge_start)*Traffic.DT-i*0.25) if not reduced else 0.75
			var at := Vector3(-0.91+i*0.52+progress*0.34,0.096,0.31)
			person(curb.position+at.rotated(Vector3.UP,curb.yaw),i+1,t)
	elif not boarding and m.city.surge_left > 0 and not links.is_empty():
		# Choose the paved doorway nearest the actual inbound queue.
		if last_surge != m.city.surge_start or surge_path < 0:
			last_surge = m.city.surge_start
			var origin := m.world(m.city.surge_lane,m.entrance_boundary(m.city.surge_lane))
			surge_path = 0
			for index in links.size():
				if origin.distance_squared_to(links[index].end) < origin.distance_squared_to(links[surge_path].end):
					surge_path = index
		var path: Dictionary = links[surge_path]
		var along := Vector3.RIGHT.rotated(Vector3.UP,path.yaw)
		for i in 4:
			var step := smoothstep(0,3.5, (m.tick-m.city.surge_start)*Traffic.DT-i*0.25) if not reduced else 0.75
			var end: Vector3 = path.end+along*(i-1.5)*path.span*0.48
			person(path.door.lerp(end,step)+Vector3.UP*0.07, i+1,t)
	if not reduced:
		flights.draw(self,t,town.time_of_day,town.weather)
	multimesh.visible_instance_count = used


# Let waiting people follow the actual service car through congestion.
# Disappear individually at its door. Never walk into a live lane.
func _passengers(m: Traffic,t: float,reduced: bool) -> bool:
	var lane := m.city.boarding_lane
	if not arrivals.has(lane): return false
	var curb: Dictionary = arrivals[lane]
	for car: Traffic.Vehicle in m.lanes[lane]:
		if car.role!="pickup" or car.segment>0 or (car.hold_until>0 and m.tick>=car.hold_until): continue
		var elapsed := 0.0 if car.hold_until==0 else 1.0-float(car.hold_until-m.tick)/m.city.boarding_ticks
		var door := m.world(lane,m.stop_for(lane)-0.51)
		var side := Vector3.BACK.rotated(Vector3.UP,curb.yaw)
		for i in 3:
			var u := clampf(elapsed*3.0-i,0,1) if not reduced else 0.0
			if u>=1: continue
			var from: Vector3 = curb.position+Vector3(-0.80+i*0.51,0.10,0.31).rotated(Vector3.UP,curb.yaw)
			person(from.lerp(door-side*0.65+Vector3.UP*0.09,u),i+1,t)
		return true
	return false
