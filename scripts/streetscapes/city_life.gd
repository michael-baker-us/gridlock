extends MultiMeshInstance3D
## Moving details share a single draw call. Positions come from the same site
## reservations and paved entrances as the baked or procedural buildings.
var links := []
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
	multimesh.instance_count = 224
	multimesh.visible_instance_count = 0
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material_override = material
	var lots := {}
	for site in town.scenery_sites:
		lots[site.id] = site
		match site.role:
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

func sync(town: Town, m: Traffic, reduced: bool) -> void:
	var stamp := 0 if reduced else m.tick/3
	var hour: int = local_hour if local_hour>=0 else [12,8,13,19,23][town.time_of_day]
	var theme := m.city.seasonal_color
	if last == stamp and last_hour == hour and last_theme == theme: return
	last_theme = theme
	last = stamp
	last_hour = hour
	open = hour>=8 and hour<22
	used = 0
	var t := stamp*0.05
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
	if m.city.surge_left > 0 and not links.is_empty():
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
	var flight := fposmod(t+float(m.level%4),16)
	if flight<5.5 and not reduced:
		for i in 3:
			var p := m.centers[0]+Vector3(flight*4.8-14-i*0.65,1.4+flight*1.1,-5+i*0.68)
			for side in [-1,1]:
				block(p+Vector3.RIGHT*(0.13*side),Vector3(0.29,0.05,0.11),IVORY,0,side*sin(t*11+i)*0.62)
	multimesh.visible_instance_count = used
