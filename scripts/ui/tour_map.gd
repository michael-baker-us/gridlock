class_name TourMap
extends RefCounted
## Map coordinates are longitude and latitude. The camera belongs to the
## menu session, never to the road simulation or its save file.
const OVERVIEW := "res://assets/ui/world.png"
const OCEAN := Color("#102f43")
const INK := StreetLayout.INK
const PAPER := StreetLayout.PAPER
const YELLOW := StreetLayout.YELLOW
const MINT := Color("#71e7b9")
const HOME := Vector2(23, 10)
const SPAN := Vector2(360, 166)
const MAX_ZOOM := 16.0

var enabled := false
var selected := WorldTour.FIRST
var center := HOME
var zoom := 1.0
var bounds := Rect2()
var markers: Array[Dictionary] = []
var _target := 46.0
var _layout_key: Array = []
var _overview: Texture2D
var _tiles: Dictionary = {}
var _labels: Array[Dictionary] = []

func start(board: int) -> void:
	enabled = WorldTour.contains(board)
	selected = board if enabled else WorldTour.FIRST
	reset_camera()

func release_textures() -> void:
	# Preserve the camera and preview across tabs without keeping detailed
	# map textures in memory behind the 3D town.
	_tiles.clear()
	_overview = null

func reset_camera() -> void:
	center = HOME
	zoom = 1.0

func location(board: int) -> Vector2:
	return WorldTour.data(board).location

func _scale() -> Vector2:
	return bounds.size * zoom / Vector2(SPAN.x, -SPAN.y)

func project(point: Vector2) -> Vector2:
	return bounds.get_center() + (point - center) * _scale()

func _move(to: Vector2) -> void:
	# Keep the same Pacific seam as the overview, including the New Zealand
	# stops. Allow the northern and southern coasts to reach the window edge.
	var travel := SPAN * 0.5 * (1.0 - 1.0 / zoom)
	center = to.clamp(HOME - travel, HOME + travel)

func pan(from: Vector2, delta: Vector2) -> void:
	_move(from - delta / _scale())

func zoom_at(factor: float, at: Vector2) -> void:
	var world := center + (at - bounds.get_center()) / _scale()
	zoom = clampf(zoom * factor, 1.0, MAX_ZOOM)
	_move(world - (at - bounds.get_center()) / _scale())

func focus(board: int) -> void:
	selected = board
	# A step through the catalog should point to a named stop, even if
	# the last camera would combine it with neighboring stops.
	zoom = 4.0
	while true:
		_move(location(board))
		_build_markers()
		if zoom >= MAX_ZOOM: break
		var grouped := false
		for marker in markers:
			if board in marker.boards and marker.boards.size() > 1:
				grouped = true
				break
		if not grouped: break
		zoom *= 2.0
	_layout_key.clear()

func activate(action: String) -> void:
	match action:
		"map_world": reset_camera()
		"map_plus":
			var point := location(selected)
			if bounds.has_point(project(point)):
				zoom = minf(MAX_ZOOM, zoom*2.0)
				_move(point)
			else:
				zoom_at(2.0, bounds.get_center())
		"map_minus": zoom_at(0.5, bounds.get_center())
		"map_prev", "map_next":
			var step := 1 if action == "map_next" else -1
			focus(WorldTour.FIRST + posmod(selected - WorldTour.FIRST + step, WorldTour.COUNT))
		_:
			for marker in markers:
				if marker.action != action: continue
				var boards: Array = marker.boards
				if boards.size() == 1:
					selected = boards[0]
				else:
					var area := Rect2(location(boards[0]), Vector2.ZERO)
					for board in boards:
						area = area.expand(location(board))
					# A cluster tap frames all its members, even for a pair
					# very close together. Nothing launches until confirmed.
					var fit := SPAN / area.size.max(Vector2.ONE)
					zoom = minf(MAX_ZOOM, maxf(zoom * 2.0, minf(fit.x, fit.y) * 0.68))
					_move(area.get_center())
					if selected not in boards:
						selected = boards[0]
				break

func layout(rect: Rect2, touch: float, actions: Dictionary, font: Font) -> void:
	var key := [rect, touch, center, zoom, selected]
	if key != _layout_key:
		_layout_key = key
		bounds = rect
		_target = touch
		_build_markers()
		_place_labels(font)
	for marker in markers:
		actions[marker.action] = _hit_box(marker.at)

func _hit_box(at: Vector2) -> Rect2:
	return Rect2(at - Vector2.ONE * (_target * 0.5), Vector2.ONE * _target)

func _inside(at: Vector2) -> Vector2:
	var inset := bounds.grow(-_target * 0.5 - 1.0)
	return at.clamp(inset.position, inset.end)

func _build_markers() -> void:
	markers.clear()
	for board in range(WorldTour.FIRST, WorldTour.FIRST + WorldTour.COUNT):
		var at := project(location(board))
		if not bounds.has_point(at): continue
		markers.append({"at": _inside(at), "boards": [board], "action": "pin_%d" % board})
	if zoom >= MAX_ZOOM:
		_separate_pins()
		return
	# Merge the closest conflicting hit boxes, not just their visible dots.
	# Centroids are weighted by city count. Iteration order breaks ties.
	while true:
		var first := -1
		var second := -1
		var best := INF
		for i in range(markers.size()):
			var a: Vector2 = markers[i].at
			for j in range(i + 1, markers.size()):
				var gap: Vector2 = (a - markers[j].at).abs()
				if maxf(gap.x,gap.y) < _target + 1 and gap.length_squared() < best:
					first = i
					second = j
					best = gap.length_squared()
		if first < 0: break
		var left := markers[first]
		var right := markers[second]
		var weight: float = float(right.boards.size()) / (left.boards.size() + right.boards.size())
		left.at = left.at.lerp(right.at, weight)
		left.boards.append_array(right.boards)
		markers.remove_at(second)

func _separate_pins() -> void:
	# London/Swindon and Rotterdam/Harderwijk can be closer than one thumb
	# even at full zoom. Offset the badges and draw leaders to the real sites.
	var occupied: Array[Rect2] = []
	for marker in markers:
		var anchor: Vector2 = marker.at
		var best := INF
		for y in range(-2,3):
			for x in range(-2,3):
				var at := _inside(anchor + Vector2(x,y) * (_target + 2.0))
				var distance := at.distance_squared_to(anchor)
				if distance >= best: continue
				var hit := _hit_box(at)
				var blocked := false
				for other in occupied:
					if hit.intersects(other):
						blocked = true
						break
				if not blocked:
					marker.at = at
					best = distance
		occupied.append(_hit_box(marker.at))

func label_at(at: Vector2) -> String:
	for label in _labels:
		if label.rect.has_point(at): return label.action
	return ""

func _place_labels(font: Font) -> void:
	_labels.clear()
	var occupied: Array[Rect2] = []
	for marker in markers:
		occupied.append(_hit_box(marker.at))
	# Give the selected pin first choice. Avoid another pin's entire touch
	# area, so tapping the displayed name always selects that same city.
	for active in [true, false]:
		for i in range(markers.size()):
			var marker := markers[i]
			if marker.boards.size()!=1 or (marker.boards[0]==selected)!=active: continue
			var name: String = WorldTour.data(marker.boards[0]).name
			var width := font.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+12
			var candidates := [Vector2(0,29),Vector2(0,-29),Vector2(width/2+17,0),Vector2(-width/2-17,0)]
			for offset: Vector2 in candidates:
				var at: Vector2 = marker.at + offset
				if offset.x==0:
					at.x = clampf(at.x,bounds.position.x+width/2+3,bounds.end.x-width/2-3)
				var rect := Rect2(at-Vector2(width/2,11),Vector2(width,22))
				if not bounds.encloses(rect): continue
				var blocked := false
				for j in range(occupied.size()):
					if j!=i and occupied[j].intersects(rect):
						blocked = true
						break
				if blocked: continue
				occupied.append(rect.grow(1))
				_labels.append({"rect":rect, "name":name, "chosen":active, "action":marker.action})
				break

func _blit(hud: Control, texture: Texture2D, frame: Rect2, visible: Rect2) -> void:
	var ratio := texture.get_size() / frame.size
	var source := Rect2((visible.position-frame.position)*ratio, visible.size*ratio)
	hud.draw_texture_rect_region(texture,visible,source)

func _draw_land(hud: Control) -> void:
	hud.draw_rect(bounds, OCEAN)
	# Only the visible portion is submitted. Clipping in texture coordinates
	# also keeps the moving map inside a sheet being dragged down.
	var used := {}
	for offset in [0,360]:
		var start := project(Vector2(offset-180,90))
		var world := Rect2(start, project(Vector2(offset+180,-90)) - start)
		var visible := world.intersection(bounds)
		if not visible.has_area(): continue
		if zoom < 6.0:
			if _overview == null: _overview = load(OVERVIEW)
			_blit(hud, _overview, world, visible)
			continue
		_overview = null
		var tile_size := world.size / Vector2(8,4)
		for y in range(4):
			for x in range(8):
				var tile := Rect2(start+Vector2(x,y)*tile_size,tile_size)
				var clipped := tile.intersection(visible)
				if not clipped.has_area(): continue
				var key := Vector2i(x,y)
				if not _tiles.has(key):
					_tiles[key] = load("res://assets/ui/coasts/%d-%d.png" % [y,x])
				used[key] = _tiles[key]
				if used[key] != null:
					_blit(hud, used[key], tile, clipped)
				else:
					if _overview == null: _overview = load(OVERVIEW)
					_blit(hud, _overview, world, clipped)
	_tiles = used
	var step := maxi(5, roundi(45.0/zoom))
	var grid := Color("#a4d2d3",0.095)
	for longitude in range(-180,211,step):
		var x := project(Vector2(longitude,0)).x
		if x > bounds.position.x and x < bounds.end.x:
			hud.draw_line(Vector2(x,bounds.position.y),Vector2(x,bounds.end.y),grid,1)
	for latitude in range(-90,91,step):
		var y := project(Vector2(0,latitude)).y
		if y > bounds.position.y and y < bounds.end.y:
			hud.draw_line(Vector2(bounds.position.x,y),Vector2(bounds.end.x,y),grid,1)

func draw(hud: Control, game: Node3D) -> void:
	_draw_land(hud)
	for marker in markers:
		var at: Vector2 = marker.at
		var boards: Array = marker.boards
		var chosen := selected in boards
		var cleared := 0
		for board in boards:
			var point := project(location(board))
			if game.records.has_clear(board): cleared += 1
			if boards.size()==1 and point.distance_to(at)>12:
				hud.draw_line(at,point,PAPER,1.5,true)
				if bounds.grow(-3).has_point(point):
					hud.draw_circle(point,2.6,YELLOW if board==selected else PAPER)
		var radius := 15.0 if boards.size()>1 else (12.0 if chosen else 9.0)
		var color := YELLOW if chosen else (MINT if cleared==boards.size() else PAPER)
		if game.tap_action==marker.action: radius += 2.0
		if game.focus_action==marker.action:
			hud.draw_circle(at,radius+5,Color("#61e9ff"),false,2,true)
		hud.draw_circle(at+Vector2(0,2),radius+2.5,Color(INK,0.7),true,-1,true)
		hud.draw_circle(at,radius+2,INK,true,-1,true)
		hud.draw_circle(at,radius,color,true,-1,true)
		if boards.size()>1:
			hud.fit_label(at+Vector2(0,5),str(boards.size()),15,26,INK,true)
			if cleared>0:
				hud.draw_arc(at,radius+1,-PI/2,-PI/2+TAU*cleared/boards.size(),32,MINT,3,true)
		elif cleared>0:
			hud.draw_polyline(PackedVector2Array([at+Vector2(-5,0),at+Vector2(-1,4),at+Vector2(5,-4)]),INK,2.5,true)
		else:
			hud.draw_circle(at,radius*0.44,INK,true,-1,true)
	for label in _labels:
		hud.panel(label.rect,Color(OCEAN,0.94),4)
		hud.label(label.rect.get_center()+Vector2(0,5),label.name,14,YELLOW if label.chosen else PAPER,true,true)
