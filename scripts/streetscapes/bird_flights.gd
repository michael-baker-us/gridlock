extends RefCounted
## Seasonal passage, not a sightings feed. Bearings use the traffic board's
## north (-Z) and east (+X). All motion is a function of the presentation tick.
enum Kind { NONE, GOOSE, CRANE, GODWIT, HAWK, GULL, PELICAN, EAGLE }

# Standard time offline. A fresh city weather sample supplies the actual offset.
const ZONES := {"Vancouver":-8,"Chicago":-6,"Auckland":12,"Panama City":-5,"Gibraltar":1}
const LOCAL := {
	"San Francisco":Kind.PELICAN, "Los Angeles":Kind.PELICAN,
	"Atlantic Road":Kind.GULL, "Dunedin":Kind.GULL, "Port Campbell":Kind.GULL,
	"Sydney":Kind.GULL, "Niagara Falls":Kind.GULL, "Reykjavík":Kind.GULL,
	"Banff":Kind.EAGLE, "Grand Canyon":Kind.EAGLE, "Sani Pass":Kind.EAGLE,
	"Kruger":Kind.EAGLE, "Milford Road":Kind.EAGLE,
}
const LIGHT := Color("#fff8e9")
const DARK := Color("#323b4e")
const WARM := Color("#bb7540")
const GRAY := Color("#aab4c0")

var kind := Kind.NONE
var bearing := Vector3.ZERO
var first := 0.0
var interval := 0.0
var count := 0
var origin := Vector3.ZERO
var scale := 1.0
var half_path := 0.0
var duration := 0.0
var variant := 0

static func local_date(city: String, now: int, sample: Dictionary) -> int:
	var offset: int = sample.get("offset",int(ZONES.get(city,0))*3600)
	var date := Time.get_date_dict_from_unix_time(now+offset)
	return date.month*100+date.day

func configure(town: Town, month_day: int) -> void:
	var city: String = town.board.tour.name
	var seed_value := town.board.seed_value
	var key := hash(Vector2i(seed_value,town.board.level))
	kind = LOCAL.get(city,Kind.NONE)
	# Month/day ranges are deliberately narrow. Off-season sky stays empty.
	var east := 0.0
	var south := 0.0
	match city:
		"Vancouver":
			kind = Kind.GOOSE
			if month_day >= 315 and month_day <= 415: south = -1
			elif month_day >= 1015 and month_day <= 1215: south = 1
			east = south*0.22
		"Chicago":
			kind = Kind.CRANE
			if month_day >= 301 and month_day <= 331: south = -1
			elif month_day >= 1015 and month_day <= 1215: south = 1
			east = south*0.48
		"Auckland":
			kind = Kind.GODWIT
			if month_day >= 301 and month_day <= 331:
				south = -1
				east = -0.52 # Out toward the Yellow Sea.
			elif month_day >= 920 and month_day <= 1031:
				south = 1
				east = -0.16 # Arriving from the Pacific.
		"Panama City":
			kind = Kind.HAWK
			if month_day >= 1001 and month_day <= 1118:
				east = 1
				south = 0.48
		"Gibraltar":
			kind = Kind.HAWK
			if month_day >= 301 and month_day <= 430: south = -1
			elif month_day >= 901 and month_day <= 1031: south = 1
			east = south*-0.26
		_:
			if kind != Kind.NONE:
				east = 1 if key%2 else -1
				south = 0 if kind == Kind.PELICAN else -0.54
	if south == 0 and east == 0: kind = Kind.NONE
	bearing = Vector3(east,0,south).normalized() if kind != Kind.NONE else Vector3.ZERO
	if kind == Kind.NONE:
		count = 0
		return
	variant = key%13
	first = 3.5+float(key%83)*0.1
	interval = 34.0+float((key/83)%16)
	count = [0,5,3,5,2,2,3,1][kind]
	duration = [0,8,9,7,11,9,9,12][kind]
	_route(town)

func _route(town: Town) -> void:
	# Choose a chord of the visible district away from the junctions. Extend
	# it beyond the widest supported portrait before adding formation offsets.
	var camera := town.camera
	var frame := town.scenery_focus
	var right := camera.global_basis.x
	var up := camera.global_basis.y
	var projected := Vector2(bearing.dot(right),bearing.dot(up))
	var normal := projected.normalized().orthogonal()
	var vertical := absf(projected.x)<0.38*absf(projected.y)
	# Projected world Y points up, unlike pixel Y.
	var offset := Vector2(frame.size.x,0) if vertical else Vector2(0,frame.size.y)
	var best := -1.0
	var midpoint := frame.get_center()
	for edge: float in [0.24,-0.24,0.30,-0.30]:
		var center := frame.get_center()+offset*edge
		var distance := INF
		for junction: Vector3 in town.board.centers:
			var at := Vector2(junction.dot(right),junction.dot(up))
			distance = minf(distance,absf((at-center).dot(normal)))
		if distance > best:
			best = distance
			midpoint = center
	# The wide channel here follows X and has a clear line over the bridge.
	if town.board.tour.name == "San Francisco":
		midpoint = frame.get_center()+Vector2(0,frame.size.y*0.18)
	origin = right*midpoint.x + up*midpoint.y
	origin += camera.global_basis.z*((10.0-origin.y)/camera.global_basis.z.y)
	scale = frame.size.y/42.0
	var extent := town.scenery_bounds
	var limits := (extent.size*0.5+(midpoint-extent.get_center()).abs())/projected.abs().max(Vector2.ONE*0.001)
	half_path = minf(limits.x,limits.y)+5.0*scale

func draw(life: MultiMeshInstance3D, t: float, light: int, weather: int) -> void:
	if kind == Kind.NONE or t < first or light == TownConditions.TimeOfDay.NIGHT: return
	if weather not in [TownConditions.Weather.CLEAR,TownConditions.Weather.OVERCAST]: return
	if kind in [Kind.EAGLE,Kind.HAWK] and light != TownConditions.TimeOfDay.DAY: return
	var elapsed := fposmod(t-first,interval)
	if elapsed >= duration: return
	var cycle := floori((t-first)/interval)
	var heading := bearing
	if kind in [Kind.GULL,Kind.EAGLE] and cycle%2: heading = -heading
	var across := heading.cross(Vector3.UP)
	var u := elapsed/duration
	# Slow over the updraft so a raptor can complete a banking turn before
	# peeling off on its original heading. The derivative steers its beak.
	var thermal := kind in [Kind.HAWK,Kind.EAGLE]
	var progress := u+sin(TAU*u)/TAU if thermal else u
	var center := origin+heading*half_path*(2*progress-1)
	for i in count:
		var lag := (i+1)/2
		var side := 1 if i%2 else -1
		var p := Vector2(side*lag*1.30,-lag*1.04)
		var turn := 0.0
		var phase := elapsed+variant+cycle+i*0.64
		var lift := 0.09*sin(phase*2.1)
		match kind:
			Kind.CRANE:
				p = Vector2((i-1)*1.34,-i*0.91)
			Kind.GODWIT:
				p = Vector2((i-2)*0.91+0.19*sin(phase*2),-1.06*(i%3))
			Kind.PELICAN:
				p = Vector2(0.33*sin(phase),-i*1.37)
			Kind.GULL:
				p = Vector2(1.24*sin(phase*1.25)+i*1.16,-i*1.66)
				turn = 0.36*cos(phase*1.25)
				lift = 0.45*cos(phase*1.6)
			Kind.EAGLE,Kind.HAWK:
				var angle := u*TAU*1.6+i*1.95+cycle
				p = Vector2(2.35*sin(angle),2.35*cos(angle))
				var drift := 2*half_path*(1+cos(TAU*u))/(scale*TAU*1.6)
				turn = atan2(2.35*cos(angle),drift-2.35*sin(angle))
				lift = 1.2*sin(PI*u)
		var at := center+scale*(across*p.x+heading*p.y+Vector3.UP*lift)
		_bird(life,at,atan2(-heading.x,-heading.z)-turn,phase,turn)

func _bird(life: MultiMeshInstance3D, at: Vector3, yaw: float, phase: float, turn: float) -> void:
	var soaring := kind in [Kind.EAGLE,Kind.HAWK]
	var span := 0.74 if soaring or kind == Kind.PELICAN else (0.44 if kind == Kind.GODWIT else 0.58)
	var tone := DARK if soaring else (GRAY if kind in [Kind.CRANE,Kind.PELICAN] else LIGHT)
	var forward := Vector3.FORWARD.rotated(Vector3.UP,yaw)
	var right := forward.cross(Vector3.UP)
	var stroke := sin(phase*(17.0 if kind==Kind.GODWIT else 10.0))*0.64
	if soaring: stroke = 0.08
	elif kind in [Kind.PELICAN,Kind.GULL]:
		stroke *= smoothstep(0.1,0.55,sin(phase*1.8))
	var bank := 0.34*(1.0-cos(turn)) if soaring else turn*0.86
	life.block(at,Vector3(0.16,0.14,0.48)*scale,tone,yaw,bank)
	if kind in [Kind.GOOSE,Kind.CRANE,Kind.PELICAN,Kind.GODWIT]:
		var bill := kind in [Kind.GODWIT,Kind.PELICAN]
		life.block(at+forward*0.35*scale,Vector3(0.085,0.08,0.33)*scale,WARM if bill else tone,yaw)
	if kind == Kind.CRANE:
		life.block(at-forward*0.36*scale,Vector3(0.08,0.06,0.32)*scale,DARK,yaw)
		life.block(at+forward*0.52*scale,Vector3.ONE*0.12*scale,Color("#c94c36"),yaw)
	if soaring:
		life.block(at-forward*0.27*scale,Vector3(0.27,0.08,0.25)*scale,WARM,yaw)
	for side in [-1,1]:
		var joint := at+forward*0.07*scale
		for tip in 2:
			var tilt: float = bank+side*(stroke+0.12-tip*0.32)
			var wing: Vector3 = (right*cos(tilt)+Vector3.UP*sin(tilt))*side*span*0.5*scale
			var tint := tone if tip==0 else (GRAY if kind in [Kind.GULL,Kind.GODWIT] else DARK)
			life.block(joint+wing*0.5,Vector3(span*0.53,0.065,0.23-tip*0.08)*scale,tint,yaw,tilt)
			joint += wing-forward*0.105*scale
