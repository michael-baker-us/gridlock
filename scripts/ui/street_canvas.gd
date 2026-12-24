class_name StreetCanvas
extends Control
## Drawing primitives shared by the road HUD and the two moving menu surfaces.
const INK := StreetLayout.INK
const CREAM := StreetLayout.PAPER
const MINT := Color("#adf7be")
const TYPEFACE := preload("res://assets/Nunito-Bold.ttf")
const HEAVY_TYPEFACE := preload("res://assets/Nunito-Black.ttf")
var font: Font = TYPEFACE
var bold: Font = HEAVY_TYPEFACE
var styles: Dictionary = {}

func panel(rect: Rect2, color: Color, radius: int = 16) -> void:
	var key := Vector4(color.r, color.g, color.b, color.a)
	var cache_key := str(key) + ":" + str(radius)
	if not styles.has(cache_key):
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.set_corner_radius_all(radius)
		styles[cache_key] = style
	draw_style_box(styles[cache_key], rect)

func label(at: Vector2, value: String, size_px: int, color: Color = INK, centered: bool = false, heavy: bool = false) -> void:
	var face := bold if heavy else font
	var offset := face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x / 2.0 if centered else 0.0
	draw_string(face, at - Vector2(offset, 0), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, color)

func card(rect: Rect2, color: Color, radius: int = 18) -> void:
	panel(Rect2(rect.position + Vector2(0, 4), rect.size), Color(INK, 0.22), radius)
	panel(rect, color, radius)

func fit_label(at: Vector2, value: String, font_size: int, max_width: float, color: Color = CREAM, centered: bool = false, heavy: bool = true) -> void:
	var face := bold if heavy else font
	while font_size > 11 and face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_width:
		font_size -= 1
	label(at, value, font_size, color, centered, heavy)

func tour_pin(at: Vector2, index: int, cleared: bool, selected: bool) -> void:
	var center := at-Vector2(0,4)
	var tint := StreetLayout.YELLOW if selected else (MINT if cleared else Color("#ed573e"))
	for layer in range(2):
		var ink := INK if layer==0 else tint
		var p := center+Vector2(0,1-layer)
		var radius := 19.0-2.0*layer
		draw_colored_polygon(PackedVector2Array([p+Vector2(-radius*0.72,11),p+Vector2(radius*0.72,11),p+Vector2(0,26-2*layer)]),ink)
		draw_circle(p,radius,ink,true,-1,true)
	label(center+Vector2(0,6),"%02d" % (index-WorldTour.FIRST+1),17,INK if selected or cleared else Color.WHITE,true,true)
	if cleared:
		var tick := center+Vector2(16,12)
		draw_circle(tick,9,INK,true,-1,true)
		draw_polyline(PackedVector2Array([tick+Vector2(-4,0),tick+Vector2(-1,3),tick+Vector2(4,-3)]),MINT,2.4,true)

func landmark(at: Vector2, index: int, earned: bool) -> void:
	# Small original landmark silhouettes derived from each town's theme.
	var colors := [Color("#d98167"), Color("#70aaa8"), Color("#8bbabb"), Color("#91b2ca"), Color("#e6aa69"), Color("#b3a498"), Color("#87aa85"), Color("#69c7ca"), Color("#dcb88b"), Color("#94bc78"), Color("#9acac0")]
	var tint: Color = colors[index % colors.size()]
	panel(Rect2(at - Vector2(25, 25), Vector2(50, 50)), Color("#294a4c"), 12)
	if index == 2 or index == 6 or index == 10:
		draw_circle(at, 17, tint)
		draw_circle(at, 10, Color("#446463"))
		draw_circle(at, 5, CREAM)
	elif index == 3:
		for i in range(3):
			draw_rect(Rect2(at + Vector2(-17 + i * 12, -18 + i * 5), Vector2(10, 34 - i * 5)), tint.lightened(i * 0.15))
	elif index in [4, 5, 7, 9]:
		draw_rect(Rect2(at - Vector2(19, 9), Vector2(38, 18)), tint)
		for offset in [-11, 0, 11]:
			draw_line(at + Vector2(offset, -16), at + Vector2(offset, 16), CREAM, 3, true)
	else:
		draw_rect(Rect2(at - Vector2(16, 5), Vector2(32, 22)), tint)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-20, -5), at + Vector2(0, -20), at + Vector2(20, -5)]), CREAM)
		draw_rect(Rect2(at + Vector2(-5, 4), Vector2(10, 13)), Color("#446463"))
	if earned:
		draw_circle(at + Vector2(19, 19), 10, MINT)
		var stamp := at + Vector2(19, 19)
		draw_polyline(PackedVector2Array([stamp + Vector2(-5, 0), stamp + Vector2(-1, 4), stamp + Vector2(6, -5)]), INK, 2.5, true)

func special_icon(at: Vector2, index: int) -> void:
	panel(Rect2(at - Vector2(29, 29), Vector2(58, 58)), Color("#294a4c"), 12)
	var tint := [Color("#70bac9"), Color("#e8b066"), Color("#acd5d5")][index] as Color
	if index == 0:
		draw_colored_polygon(PackedVector2Array([at + Vector2(-17, -12), at + Vector2(17, -12), at + Vector2(17, 11), at + Vector2(0, 21), at + Vector2(-17, 11)]), tint)
		draw_rect(Rect2(at + Vector2(-10, -9), Vector2(20, 17)), CREAM)
		draw_line(at + Vector2(0, -21), at + Vector2(0, -10), CREAM, 3)
	elif index == 1:
		panel(Rect2(at - Vector2(15, 20), Vector2(30, 39)), tint, 6)
		draw_rect(Rect2(at - Vector2(10, 14), Vector2(20, 10)), INK)
		for x in [-8, 8]:
			draw_circle(at + Vector2(x, 10), 4, CREAM)
			draw_line(at + Vector2(x, 20), at + Vector2(x * 2, 27), CREAM, 2)
	else:
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -24), at + Vector2(5, -10), at + Vector2(23, 5), at + Vector2(23, 11), at + Vector2(5, 4), at + Vector2(4, 16), at + Vector2(10, 22), at + Vector2(0, 19), at + Vector2(-10, 22), at + Vector2(-4, 16), at + Vector2(-5, 4), at + Vector2(-23, 11), at + Vector2(-23, 5), at + Vector2(-5, -10)]), tint)

## The face and its contents travel together. The base and hit region stay put.
func keycap(bounds: Rect2, fill: Color, side: Color, pressure: float, travel: float, outlined := false, reduced := false) -> Rect2:
	var radius := 12 if outlined else 9
	var border := 2.5 if outlined else 0.0
	var drop := 0.0 if reduced else roundf(travel*pressure)
	var face := Rect2(bounds.position + Vector2(border,border+drop), bounds.size - Vector2(2*border,travel+2*border))
	if outlined:
		panel(Rect2(bounds.position+Vector2(0,3),bounds.size),Color(INK,0.27),radius)
		panel(bounds,INK,radius)
	panel(bounds.grow(-border),side,radius-2)
	panel(face,fill.darkened(0.11) if pressure>0.45 else fill,radius-2)
	var start := face.position+Vector2(radius,1.5)
	draw_line(start,Vector2(face.end.x-radius,start.y),Color(Color.WHITE,0.43 if outlined else 0.65),2,true)
	return face

func chevron(at: Vector2, direction: int, color: Color, width := 2.5) -> void:
	draw_polyline(PackedVector2Array([at+Vector2(-3*direction,-6),at+Vector2(3*direction,0),at+Vector2(-3*direction,6)]),color,width,true)

func dock_icon(at: Vector2, key: String) -> void:
	match key:
		"neighborhoods":
			# Parcel with a ribbon and two folded loops.
			for side in [-1,1]:
				var corner := at+Vector2(side*11,-12)
				draw_polyline(PackedVector2Array([at-Vector2(0,6),corner,corner+Vector2(0,6),at-Vector2(0,6)]),StreetLayout.YELLOW,3,true)
			panel(Rect2(at-Vector2(13,5), Vector2(26,20)),Color("#ee6754"),3)
			panel(Rect2(at-Vector2(15,7), Vector2(30,7)),Color("#ff9775"),2)
			draw_rect(Rect2(at-Vector2(3,7),Vector2(6,22)),StreetLayout.YELLOW)
		"tour":
			# Folded road map and pin.
			for i in range(3):
				var a := at+Vector2(i*10-15,-6+4*(i%2))
				var b := a+Vector2(10,4 if i!=1 else -4)
				draw_colored_polygon(PackedVector2Array([a,b,b+Vector2(0,16),a+Vector2(0,16)]),Color("#5ec6b1") if i==1 else MINT)
			var pin := at+Vector2(1,-7)
			draw_colored_polygon(PackedVector2Array([pin+Vector2(-6,3),pin+Vector2(6,3),pin+Vector2(0,12)]),Color("#ff7751"))
			draw_circle(pin,7,Color("#ff7751"),true,-1,true)
			draw_circle(pin,3,CREAM,true,-1,true)
		"specials":
			var points := PackedVector2Array()
			for v: Vector2 in [Vector2(0,-17),Vector2(3,-14),Vector2(3,-6),Vector2(15,2),Vector2(15,6),Vector2(3,2),Vector2(2,10),Vector2(7,13),Vector2(7,16),Vector2(0,14),Vector2(-7,16),Vector2(-7,13),Vector2(-2,10),Vector2(-3,2),Vector2(-15,6),Vector2(-15,2),Vector2(-3,-6),Vector2(-3,-14)]:
				points.append(at+v.rotated(0.65))
			draw_colored_polygon(points,StreetLayout.YELLOW)
			draw_line(at+Vector2(-1,1),at+Vector2(7,-9),CREAM,3,true)
		"settings":
			var blue := Color("#8edde9")
			for i in range(8):
				var v := Vector2.RIGHT.rotated(i*PI/4)
				draw_line(at+v*8,at+v*14,blue,5,true)
			draw_circle(at,11,blue,true,-1,true)
			draw_circle(at,5,INK,true,-1,true)

func tour_badge(at: Vector2) -> void:
	# A short destination sign tucked into the logo's extruded edge.
	var sign_rect := Rect2(at-Vector2(100,18),Vector2(200,36))
	panel(Rect2(sign_rect.position+Vector2(0,4),sign_rect.size),Color("#0a202a"),9)
	panel(sign_rect,INK,9)
	for side in [-1,1]:
		for row in range(3):
			var start := at+Vector2(67*side,5*(row-1))
			draw_line(start,start+Vector2(side*(20-4*row),0),StreetLayout.YELLOW,2.6,true)
	label(at+Vector2(0,7),"WORLD TOUR",18,MINT,true,true)

# A miniature of the street taxi, in the same three-quarter view as the board.
func taxi(at: Vector2, shine := 0.0) -> void:
	draw_set_transform(at.round())
	var yellow := StreetLayout.YELLOW.lerp(CREAM,shine)
	var glass := Color("#70ccd8")
	var shade := Color("#dd7522")
	for x in [-10,4]:
		draw_circle(Vector2(x,7),4,Color("#08181e"),true,-1,true)
		draw_circle(Vector2(x,7),2,Color("#92afb3"),true,-1,true)
	draw_colored_polygon(PackedVector2Array([Vector2(-16,-3),Vector2(6,1),Vector2(6,8),Vector2(-16,4)]),shade)
	draw_colored_polygon(PackedVector2Array([Vector2(6,1),Vector2(16,-4),Vector2(16,3),Vector2(6,8)]),yellow)
	draw_colored_polygon(PackedVector2Array([Vector2(-16,-3),Vector2(-6,-8),Vector2(16,-4),Vector2(6,1)]),Color("#ffe38a"))
	draw_colored_polygon(PackedVector2Array([Vector2(-13,-4),Vector2(-10,-10),Vector2(0,-8),Vector2(4,-1)]),yellow)
	draw_colored_polygon(PackedVector2Array([Vector2(-10,-10),Vector2(-2,-14),Vector2(8,-12),Vector2(0,-8)]),Color("#fff1b8"))
	draw_colored_polygon(PackedVector2Array([Vector2(0,-8),Vector2(8,-12),Vector2(12,-5),Vector2(4,-1)]),glass)
	draw_line(Vector2(3,-8),Vector2(6,-3),Color("#b8edef"),2,true)
	draw_colored_polygon(PackedVector2Array([Vector2(-11,-5),Vector2(-9,-9),Vector2(-2,-8),Vector2(1,-3)]),Color("#245567"))
	draw_line(Vector2(-6,-9),Vector2(-6,-4),yellow,1.5)
	for x in [8,13]:
		draw_rect(Rect2(x,2 if x==8 else -1,3,2),Color.WHITE)
	draw_rect(Rect2(-16,-2,3,3),Color("#ff5434"))
	draw_set_transform(Vector2.ZERO)

func phase_arrow(center: Vector2, vertical: bool, color: Color) -> void:
	var axis := Vector2.UP if vertical else Vector2.RIGHT
	draw_line(center-axis*10,center+axis*10,color,3,true)
	for side in [-1,1]:
		var tip: Vector2 = center+axis*10*side
		var base: Vector2 = tip-axis*6*side
		draw_polyline(PackedVector2Array([base+axis.orthogonal()*6,tip,base-axis.orthogonal()*6]),color,3,true)

func checkers(at: Vector2, columns: int, rows: int, cell: int, tint: Color) -> void:
	for y in rows:
		for x in columns:
			if (x+y)%2 == 0:
				draw_rect(Rect2(at+Vector2(x,y)*cell,Vector2.ONE*cell),tint)
