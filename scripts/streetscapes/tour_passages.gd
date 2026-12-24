extends "res://scripts/streetscapes/tour_monuments.gd"
## Street-scale structures. Each entry selects a lane and the segment it
## leaves, so the structure follows the actual road grade and bend.
const PASSAGES := {
	"Seattle": [0,0,"ferry"],
	"Dubai": [0,1,"resort"],
	"Chongqing": [3,1,"rail"],
	"Sani Pass": [0,1,"cut"],
	"Dakar": [0,1,"terminal"],
	"Hong Kong": [0,0,"walkway"],
	"Guanajuato": [1,0,"stone"],
	"Lagos": [0,0,"terminal"],
	"Singapore": [1,0,"airport"],
	"Kuala Lumpur": [3,0,"tunnel"],
	"Petra": [0,0,"cut"],
	"Beijing": [0,1,"fort"],
	"Shanghai": [2,0,"walkway"],
	"Kyoto": [0,0,"lanterns"],
	"Las Vegas": [0,1,"neon"],
	"Nairobi": [0,0,"walkway"],
	"Tunis": [0,0,"blue"],
	"Grand Canyon": [0,1,"cut"],
	"Cappadocia": [0,0,"cut"],
	"Cartagena": [0,0,"stone"],
	"Bali": [0,1,"split"],
}
const EDGES := {
	"Barcelona": ["c47852","f6dab1"], "Rio de Janeiro": ["efebe0","364755"],
	"Lisbon": ["e6c965","efeee3"], "Atlantic Road": ["f4e6bb","637881"],
	"Monte Carlo": ["df3c31","fffbea"], "Bogotá": ["b04739","efe3bb"],
	"Nazca": ["b9824e","d5af83"], "Cairo": ["f5de8d","485861"],
	"São Paulo": ["c6df74","679161"], "Springfield": ["eee1ab","61605e"],
	"Machu Picchu": ["678559","908374"], "Mexico City": ["489880","e3dabb"],
	"Havana": ["eee8d2","659498"], "Lima": ["ab5839","c99261"],
}

func build(owner: Town) -> void:
	town = owner
	var m := town.board
	var city: String = m.tour.name
	if city=="San Francisco":
		_lombard_gardens()
	if EDGES.has(city):
		# A continuous curb on the actual curve, interrupted by stop lines.
		var lane := 3 if city=="São Paulo" else 0
		var road := m.roads[lane]
		for i in range(m.segment_count(lane)-1):
			var start := m.clearance_for(lane,i)+0.57
			var end := m.stop_for(lane,i+1)-0.26
			var count := ceili((end-start)/0.67)
			for side in [-1,1]:
				var offset: float = side*0.86
				if road.divided: offset += Traffic.LANE_OFFSET*(side - (-1 if m.tour.left else 1))
				for j in count:
					var a := lerpf(start,end,float(j)/count)
					var b := lerpf(start,end,float(j+1)/count)
					town._road_ribbon(lane,a,b,0.083,offset,0.096,Color(EDGES[city][j%2]))
	if not PASSAGES.has(city): return
	var spec: Array = PASSAGES[city]
	var lane: int = spec[0]
	var link: int = spec[1]
	var kind: String = spec[2]
	var start := m.clearance_for(lane,link)
	var end := m.stop_for(lane,link+1)
	var p := (start+end)*0.5
	var heading := m.heading_at(lane,p)
	var normal := heading.cross(Vector3.UP).normalized()
	var at := m.world(lane,p)
	var edge := 1.18
	if m.roads[lane].divided:
		at -= normal*Traffic.LANE_OFFSET*(-1.0 if m.tour.left else 1.0)
		edge += Traffic.LANE_OFFSET
	root = Node3D.new()
	town.add_child(root)
	root.position = at
	root.rotation.y = atan2(-normal.z,normal.x)
	var accent := Color(Town.TourFleet.FLEETS[city][4])
	var deep := kind in ["cut","split","lanterns","tunnel"]
	var broad := kind in ["cut","split"]
	for side in [-1,1]:
		var x: float = (edge+(0.42 if broad else 0.0))*side
		var half := 1.32 if deep else 0.61
		var bounds := Rect2()
		for a in [-1,1]:
			for b in [-1,1]:
				var point: Vector3 = at+normal*(x+a*(0.78 if broad else 0.31))+heading*half*b
				var pt := Vector2(point.x,point.z)
				bounds = Rect2(pt,Vector2.ZERO) if a==-1 and b==-1 else bounds.expand(pt)
		town.support_bounds.append(bounds)
		match kind:
			"split":
				for i in 7:
					var w := 1.13-i*0.126
					var px: float = (edge-0.05+w/2)*side
					_box(px,-0.19+i*0.38,0,w,0.42,1.25-i*0.09,BRONZE)
					_box(px,0.13+i*0.38,0,w+0.16,0.105,1.39-i*0.09,CHARCOAL)
				_taper(x,0.74,0.92,0.39,0.04,0.22,GOLD)
				_drum(x,-0.16,0.92,0.086,0.92,STONE)
			"cut":
				var tint := Color("#a26443") if city=="Grand Canyon" else (Color("#c58160") if city=="Petra" else (STONE if city=="Cappadocia" else Color("#83634f")))
				for j in range(-1,2):
					var rise := 1.32+sin(j*1.97+side)*0.33
					for i in 4:
						var r := 0.57-i*0.075
						_taper(x,-0.34+rise*i*0.25,j*0.72,r,r-0.04,rise*0.29,tint.lightened(0.085*i),6)
			"lanterns":
				for j in [-1,1]:
					_drum(x,0,j*0.93,0.072,1.39,BRICK)
					_box(x,1.34,j*0.93,0.19,0.16,0.18,CHARCOAL)
					_drum(x,0.78,j*0.93,0.19,0.49,RED,8)
					_drum(x,0.96,j*0.93,0.194,0.09,IVORY,8)
				_box(x,0,0,0.21,0.29,2.31,BRICK)
			"stone","fort","blue","tunnel":
				var tint := IVORY if kind=="blue" else (SILVER if kind=="tunnel" else STONE)
				var depth := 2.27 if deep else 0.79
				for i in 6:
					_box(x,-0.28+i*0.33,0,0.43,0.33,depth,tint.darkened(0.047*(i%2)))
				_box(x,1.51,0,0.56,0.17,depth+0.09,GLASS if kind=="blue" else BRICK)
			_:
				_box(x,-0.32,0,0.22,1.98,0.48,SILVER)
				_box(x,0.13,0,0.24,0.39,0.51,accent)
	match kind:
		"split","cut","lanterns": return
		"stone","fort","blue","tunnel":
			var roof := GLASS if kind=="blue" else (CHARCOAL if kind=="tunnel" else STONE)
			for j in range(-5,6):
				var angle := j*0.198
				_box(sin(angle)*edge*1.08,1.06+cos(angle)*0.81,0,edge*0.24,0.33,0.71,roof.lightened(0.06*(j%2))).rotation.z=-angle*0.7
			if kind=="fort":
				_box(0,2.11,0,edge*2.26,0.23,0.82,STONE)
				for i in range(-4,5): _box(i*0.48,2.33,0,0.26,0.21,0.78,BRICK)
			if kind=="tunnel":
				for z in [-0.99,0.99]:
					_box(0,1.68,z,edge*2.41,0.26,0.28,SILVER)
					_box(0,1.57,z,edge*1.45,0.1,0.16,GOLD)
		"terminal","airport","resort","ferry":
			_box(0,1.63,0,edge*2+0.59,0.16,1.18,IVORY)
			for j in range(-3,4):
				_box(j*edge*0.32,1.78,0,edge*0.32,0.075,1.16,accent if j%2 else SILVER)
		_:
			_box(0,1.63,0,edge*2+0.35,0.14,0.69,CHARCOAL)
			_box(0,1.77,0,edge*2+0.32,0.44,0.61,GLASS)
			if kind=="rail":
				_box(0,1.98,0,edge*2+0.31,0.14,0.64,RED)
			else:
				for i in range(-5,6):
					_box(i*edge*0.2,1.77,0,0.074,0.48,0.65,Color("#ff7599") if kind=="neon" else IVORY)
			_box(0,2.21,0,edge*2+0.45,0.08,0.72,GOLD if kind=="neon" else SILVER)

# The two descending links have raised sidewalks. Bed edges follow both
# grade and heading, ending before the crosswalk on each landing.
func _lombard_gardens() -> void:
	var m := town.board
	for segment in 2:
		var start := m.clearance_for(0,segment)+0.52
		var end := m.stop_for(0,segment+1)-0.35
		var count := ceili((end-start)/0.40)
		for side in [-1,1]:
			town._road_ribbon(0,start,end,0.21,side*1.02,0.22,Color("#c17e60"))
			for j in count:
				var distance := lerpf(start,end,(j+0.5)/count)
				var edge := town._street_normal(0,distance)
				var at: Vector3 = town._street_position(0,distance)+edge*side*1.04
				var tangent := m.heading_at(0,distance)
				var wall := town.box(town,Vector3(at.x,(at.y+0.17)/2,at.z),Vector3(0.32,at.y+0.18,0.51),Color("#ae6249"))
				wall.rotation.y = atan2(tangent.x,tangent.z)
				var leaf := Color("#2d7953").lightened(0.09*(j%3))
				town._ellipsoid(town,at+Vector3.UP*0.26,Vector3(0.52,0.32,0.52),leaf)
				var bloom: Color = [Color("#fb6893"),Color("#ffbddd"),Color("#968aff"),Color("#fff1b3")][posmod(j/3+segment+side,4)]
				if j%5!=1:
					var offset := Vector3.UP*(0.39+0.036*cos(j*4.5))+edge*sin(j*1.7)*0.078
					town._ellipsoid(town,at+offset,Vector3(0.31,0.20,0.29),bloom)
