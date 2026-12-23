class_name TourRelief
extends TourStage
## The coastline image separates land from sea. A tile-sized batch of
## blocks replaces thousands of scene nodes and stays put while the camera pans.
const CHUNK := 32
const MASK := "res://assets/ui/world.png"
const RESOLUTION := 2048
const SEA := Color("#20aee1")
const RIDGES := [
	Vector3(-119,53,8), Vector3(-108,39,6), Vector3(-72,-12,4), Vector3(-70,-36,4),
	Vector3(10,46,4), Vector3(10,62,4), Vector3(38,8,4), Vector3(86,31,9),
	Vector3(99,35,6), Vector3(138,36,2), Vector3(170,-44,3),
]
var chunks := {}
var coastline: PackedByteArray
var divisions := 0
var block := BoxMesh.new()
var layer := Node3D.new()
var plane := Node3D.new()
var flight := 0.0
var extent := Vector2.ZERO
var transforms: Array[Transform3D] = []
var colors := PackedColorArray()

func create(town: Town) -> void:
	setup(SEA, 45.0)
	# Imported as an 8-bit Image. No GPU texture uploads or readbacks on zoom.
	var image: Image = load(MASK)
	coastline = image.get_data()
	add_child(layer)
	add_child(plane)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	block.material = mat
	# A toy prop plane crosses the water south of the continents.
	var red := Color("#fa5135")
	town.rounded(plane,Vector3.ZERO,Vector3(19,4,4),Color.WHITE,0.9)
	town.box(plane,Vector3(1,0,0),Vector3(5,1.3,21),red)
	town.box(plane,Vector3(-7,0,0),Vector3(3,1.2,9),red)
	town.box(plane,Vector3(-8,2,0),Vector3(3,4,1),red)
	town.box(plane,Vector3(4,1.7,0),Vector3(4,2,3),Town.GLASS)
	town.box(plane,Vector3(9,0,0),Vector3(2,3,3),StreetLayout.YELLOW)
	batch(town,plane)

func display(rect: Rect2, center: Vector2, zoom: float, reduced: bool) -> void:
	extent = rect.size
	frame(rect,rect.size.y,Vector3.ZERO)
	var lod := 128 * roundi(pow(2,roundf(log(zoom)/log(2.0))))
	if divisions != lod:
		divisions = lod
		for old in chunks.values():
			old.visible = false
			old.queue_free()
		chunks.clear()
	var units := Vector2(divisions,divisions/2.0)
	var focus := (Vector2(center.x,-center.y)/360.0)*divisions + units*0.5
	var span := TourMap.SPAN*divisions/(360*zoom)
	var cell := extent/span
	layer.scale = Vector3(cell.x,3.0,cell.y*sqrt(2.0))
	layer.position = -Vector3(focus.x,0,focus.y)*layer.scale
	var first := Vector2i(((focus-span/2)/CHUNK).floor())
	var last := Vector2i(((focus+span/2+Vector2(0,5))/CHUNK).floor())
	for key: Vector2i in chunks.keys():
		if key.x < first.x or key.x > last.x or key.y < first.y or key.y > last.y:
			chunks[key].visible = false
			chunks[key].queue_free()
			chunks.erase(key)
	for y in range(first.y,last.y+1):
		for x in range(first.x,last.x+1):
			var key := Vector2i(x,y)
			if not chunks.has(key):
				chunks[key] = _build(key*CHUNK)
	plane.visible = zoom==1.0
	set_process(plane.visible and not reduced)
	render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if is_processing() else SubViewport.UPDATE_ONCE
	_fly()

func _process(delta: float) -> void:
	flight += delta
	_fly()

func _fly() -> void:
	var t := fposmod(0.16 + flight*0.049,1.0)
	plane.position = Vector3((extent.x+44)*(t-0.5),20,20+extent.y*(0.37+0.049*cos(t*TAU))*sqrt(2.0))
	plane.rotation.y = 0.29*sin(t*TAU)
	plane.rotation.x = 0.20*sin(t*TAU)

func _box(pos: Vector3, dimensions: Vector3, tint: Color) -> void:
	transforms.append(Transform3D(Basis.from_scale(dimensions),pos))
	colors.append(tint)

func _build(origin: Vector2i) -> MultiMeshInstance3D:
	transforms.clear()
	colors.clear()
	# Sample a one-cell border to outline beaches across batch boundaries.
	var stride := CHUNK+2
	var land := PackedByteArray()
	land.resize(stride*stride)
	var step := RESOLUTION/divisions
	for j in range(stride):
		var row := (origin.y+j-1)*step + step/2
		if row<0 or row>=RESOLUTION/2: continue
		for i in range(stride):
			var column := posmod(origin.x+i-1,divisions)*step + step/2
			land[j*stride+i] = int(coastline[row*RESOLUTION+column]>0)
	for j in range(CHUNK):
		for i in range(CHUNK):
			var idx := (j+1)*stride+i+1
			var neighbors := land[idx-1]+land[idx+1]+land[idx-stride]+land[idx+stride]
			var x := origin.x+i
			var y := origin.y+j
			var at := Vector3(x+0.5,0,y+0.5)
			var seed_value := hash(Vector2i(x,y))%1000
			if not land[idx]:
				if neighbors>0:
					_box(at,Vector3(1,0.12,1),Color("#6de6dc"))
				elif seed_value<14:
					_box(at,Vector3(1.94,0.06,0.32),Color("#69dfef"))
				continue
			var geo := Vector2(posmod(x,divisions)+0.5,-y-0.5)*360.0/divisions+Vector2(-180,90)
			_ground(at,geo,neighbors,seed_value)
	var node := MultiMeshInstance3D.new()
	layer.add_child(node)
	if transforms.is_empty(): return node
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = block
	multi.instance_count = transforms.size()
	for i in range(transforms.size()):
		multi.set_instance_transform(i,transforms[i])
		multi.set_instance_color(i,colors[i])
	node.multimesh = multi
	return node

func _ground(at: Vector3, geo: Vector2, neighbors: int, roll: int) -> void:
	var lat := geo.y
	var lon := geo.x
	var dry := (lat>13 and lat<33 and lon>-18 and lon<61) or (lon>117 and lon<146 and lat < -18 and lat > -32) or (lat < -17 and lat > -28 and lon>12 and lon<25)
	var polar := lat > 67 or (lat>60 and lon>-58 and lon < -21)
	var h := 2.10 if neighbors==4 else 1.40
	var patch := sin(at.x*0.28 + sin(at.z*0.52))+cos(at.z*0.37)
	var tint := Color("#8dce47") if patch>0.2 else Color("#61be55")
	if dry: tint = Color("#ffc357") if patch>0.1 else Color("#ffdb79")
	if polar: tint = Color("#e6faff")
	if neighbors<3 and not polar: tint = Color("#ffe298")
	if neighbors==4:
		for ridge: Vector3 in RIDGES:
			if absf(geo.x-ridge.x)>=ridge.z or absf(geo.y-ridge.y)>=ridge.z: continue
			var d := geo.distance_to(Vector2(ridge.x,ridge.y))/ridge.z
			if divisions>256:
				d += absf(sin(at.x*0.38+sin(at.z*0.5)))*0.40 + absf(sin(at.z*0.42))*0.22
			if d<1.0:
				h += floorf((1.0-d)*6.8 + (roll%7)*0.24)
				if h>2.2: tint = Color("#f6faf3") if h>6 else Color("#86959b")
				break
	_box(at+Vector3.UP*h/2,Vector3(1,h,1),tint)
	if neighbors==4 and h<2.2 and not dry and not polar and roll<24:
		var top := at+Vector3.UP*h
		_box(top+Vector3.UP*0.36,Vector3(0.30,0.72,0.30),Color("#895339"))
		_box(top+Vector3.UP*1.05,Vector3(1.60,1.82,1.60),Color("#168755") if roll<13 else Color("#379941"))
		_box(top+Vector3.UP*2.20,Vector3(1.02,0.8,1.02),Color("#47ac50"))
