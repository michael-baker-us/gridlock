class_name StreetMotion
extends RefCounted
## Presentation only. The active menu, traffic and command timing are always
## authoritative. Moving surfaces retain their last draw commands on exit.
var sheet := StreetCanvas.new()
var title := StreetCanvas.new()
var indicator := Rect2()
var depth := 0.0
var action := ""
var _hud: Control
var _game: Node3D
var _press: Tween
var _slide: Tween
var _intro: Tween
var _tab: Tween
var _target := Rect2()
var _open := false
var _home := false
var _pulling := false
var _capture := Vector2.ZERO
var _held := false
var _switch: Tween
var switch_key := ""
var switch_left := 0.0

func setup(owner: Control, game: Node3D) -> void:
	_hud = owner
	_game = game
	for layer in [title,sheet]:
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.visible = false
		owner.add_child(layer)
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func animating() -> bool:
	return (_press and _press.is_running()) or (_slide and _slide.is_running()) \
		or (_tab and _tab.is_running()) or (_intro and _intro.is_running()) \
		or (_switch and _switch.is_running())

func offset() -> Vector2:
	if _hud.menus.overlay_visible(): return sheet.position if _open else Vector2.ZERO
	if _game.at_title and _home: return title.position
	return Vector2.ZERO

func input_offset() -> Vector2:
	return _capture if _held else offset()

# Hold the transform from touch-down for this gesture. The sheet can
# finish moving while the same finger is still over its original target.
func begin() -> void:
	_capture = offset()
	_held = true

func press(key: String) -> void:
	if _press: _press.kill()
	action = key
	depth = 0.0
	if key.is_empty(): return
	if key=="dismiss" and _held and not _hud.menus.footer_bounds.has_point(_game.origin-_capture):
		action = ""
		return
	if _game.reduced_motion:
		depth = 1.0
	else:
		depth = 0.52
		_press = _hud.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_press.tween_method(_set_depth,depth,1.0,0.055)

func switch(key: String) -> void:
	if _switch: _switch.kill()
	switch_key = key
	switch_left = 0.0
	if _game.reduced_motion: return
	switch_left = 1.0
	_switch = _hud.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_switch.tween_method(_knob,1.0,0.0,0.14)

func _knob(value: float) -> void:
	switch_left = value
	if _open: sheet.queue_redraw()

func _set_depth(value: float) -> void:
	depth = value
	_hud.queue_redraw()

func release(confirmed := false) -> void:
	_held = false
	if _press: _press.kill()
	if _game.reduced_motion or depth==0:
		depth = 0.0
		return
	if confirmed: depth = 1.0
	_press = _hud.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if confirmed: _press.tween_interval(0.026)
	_press.tween_method(_set_depth,depth,0.0,0.095)

func pressure(key: String) -> float:
	if key.is_empty() or key!=action: return 0.0
	if _game.reduced_motion: return float(key==_game.tap_action)
	return depth

func _move_sheet(y: float) -> void:
	sheet.position.y = roundf(y)
	_hud.queue_redraw()

func _land() -> void:
	sheet.visible = _open
	_move_sheet(0.0)

func show_layers(open: bool, home: bool, height: float, drag: float) -> void:
	if home!=_home:
		_home = home
		if _intro: _intro.kill()
		if not _game.reduced_motion and (home or title.visible):
			title.visible = true
			if home:
				title.position.y = 16
				title.modulate.a = 0.35
			_intro = _hud.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_intro.tween_property(title,"position:y",0.0 if home else 28.0,0.14 if home else 0.10)
			_intro.tween_property(title,"modulate:a",1.0 if home else 0.0,0.14 if home else 0.10)
			if not home: _intro.chain().tween_callback(title.hide)
	if _game.reduced_motion:
		if _slide: _slide.kill()
		if _intro: _intro.kill()
		_open = open
		_pulling = false
		title.visible = home
		title.position = Vector2.ZERO
		title.modulate.a = 1
		sheet.visible = open
		sheet.position = Vector2.ZERO
		return
	if drag>0 and open:
		if _slide: _slide.kill()
		sheet.visible = true
		sheet.position.y = minf(height,drag)
		_pulling = true
		_open = true
		return
	if open==_open and not _pulling: return
	var snap := _pulling and open
	_pulling = false
	_open = open
	if _slide: _slide.kill()
	if not sheet.visible:
		sheet.position.y = height
		_target = Rect2()
	sheet.visible = true
	_slide = _hud.create_tween().set_trans(Tween.TRANS_CUBIC if open else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if open else Tween.EASE_IN)
	_slide.tween_method(_move_sheet,sheet.position.y,0.0 if open else height+12,0.21 if open and not snap else 0.13)
	_slide.tween_callback(_land)

func select_tab(rect: Rect2) -> void:
	if _game.reduced_motion or _target.size!=rect.size or _target.position.y!=rect.position.y:
		if _tab: _tab.kill()
		indicator = rect
	elif rect!=_target:
		if _tab: _tab.kill()
		_tab = _hud.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tab.tween_method(_shift,indicator,rect,0.15)
	_target = rect

func _shift(rect: Rect2) -> void:
	indicator = rect
	if _open: sheet.queue_redraw()
