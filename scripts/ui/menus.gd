class_name StreetMenus
extends RefCounted
## Each page describes its content once. Drawing and input use the same bounds.
const LOGO := preload("res://assets/ui/gridlock.svg")
const INK := StreetLayout.INK
const PAPER := StreetLayout.PAPER
const YELLOW := StreetLayout.YELLOW
const MUTED := StreetLayout.MUTED
const DIVIDER := StreetLayout.DIVIDER
var hud: Control
var game: Node3D
var actions: Dictionary = {}
var rows: Array[Dictionary] = []
var box := Rect2()
var row_height := 54.0
var text_scale := 1.0
var title := ""
var eyebrow := ""
var subtitle := ""
var hero := ""
var inspection := false

func _init(owner: Control, controller: Node3D) -> void:
	hud = owner
	game = controller

func add_row(items: Array, height: float = 0.0) -> void:
	rows.append({"items": items, "height": height if height > 0 else row_height})

func item(action: String, name: String, detail: String = "", style: String = "row", icon: int = -1) -> Dictionary:
	return {"action": action, "name": name, "detail": detail, "style": style, "icon": icon}

func note(value: String, height: float = 36.0) -> void:
	add_row([item("", value, "", "note")], height)

func choice(action: String, name: String, selected: bool) -> Dictionary:
	return item(action, name, "", "selected" if selected else "choice")

func primary(action: String, name: String, detail: String = "") -> void:
	add_row([item(action, name, detail, "primary")], maxf(row_height, 62.0))

func back() -> void:
	add_row([item("back", "‹  Back")])

func board_title() -> String:
	return Traffic.LEVEL_NAMES[game.level] if game.special == null else SpecialShift.TITLES[SpecialShift.KEYS.find(game.special.key)]

func mode_summary() -> String:
	if game.special != null:
		return ArrivalDirector.DIFFICULTY_NAMES[game.special.difficulty]
	return ArrivalDirector.DIFFICULTY_NAMES[game.difficulty] + " · " + ("Continuous Flow" if game.continuous_flow else "Single release")

func layout() -> void:
	actions.clear()
	rows.clear()
	title = ""
	subtitle = ""
	eyebrow = ""
	hero = ""
	inspection = false
	row_height = maxf(52.0, StreetLayout.touch_size(hud.get_viewport()))
	text_scale = StreetLayout.text_scale(hud.get_viewport())
	if game.at_title and not game.suspended:
		layout_title()
		return
	if not game.suspended:
		if game.is_terminal():
			if game.inspect_result:
				inspection = true
				actions["show_result"] = Rect2(18, hud.size.y - hud.safe_bottom - 64, hud.size.x - 36, 60)
			else:
				result()
		else:
			actions["pause"] = hud.pause_rect()
			return
	else:
		match game.menu:
			"pause": pause()
			"neighborhoods": levels()
			"level_detail": level_detail()
			"specials": specials()
			"settings", "special_settings": settings()
			"conditions": conditions()
			"help": help_page()
			"breakdown": breakdown()
			_: pause()
	if inspection:
		return
	var heading_height := header_height()
	var total: float = heading_height + hud.safe_bottom + 14.0
	for row in rows:
		total += float(row.height)
	var width := minf(hud.size.x, 500.0)
	box = Rect2((hud.size.x - width) / 2.0, hud.size.y - total, width, total)
	# Every secondary page is bounded to a small set of rows. Short viewports
	# use the expanding project canvas, which provides at least 844 units.
	var y := box.position.y + heading_height
	for row in rows:
		var rects := row_rects(y, row)
		for i in range(row.items.size()):
			var action: String = row.items[i].action
			if not action.is_empty():
				actions[action] = rects[i]
		y += float(row.height)

func header_height() -> float:
	return 21.0 + ((20.0 if not eyebrow.is_empty() else 0.0) + (85.0 if not hero.is_empty() else 38.0) + (27.0 if not subtitle.is_empty() else 0.0)) * text_scale

func row_rects(y: float, row: Dictionary) -> Array[Rect2]:
	var count: int = row.items.size()
	var width := (box.size.x - 48.0 - (count - 1) * 8.0) / count
	var rects: Array[Rect2] = []
	for i in range(count):
		rects.append(Rect2(box.position.x + 24.0 + i * (width + 8.0), y, width, float(row.height)))
	return rects

func layout_title() -> void:
	var w := minf(hud.size.x - 48.0, 440.0)
	var dock := Rect2((hud.size.x - w) / 2, hud.size.y - hud.safe_bottom - row_height - 6, w, row_height)
	var labels := ["neighborhoods", "specials", "settings"]
	for i in range(3):
		actions[labels[i]] = Rect2(dock.position + Vector2(i * w / 3, 0), Vector2(w / 3, dock.size.y))
	var width := minf(w, 290.0)
	actions["play"] = Rect2((hud.size.x - width) / 2, dock.position.y - 88, width, 70)

func pause() -> void:
	eyebrow = "PAUSED"
	title = board_title()
	subtitle = mode_summary()
	var leaving: bool = game.special != null or not game.daily_date.is_empty()
	add_row([item("special_return" if game.special != null else ("leave_daily" if leaving else "neighborhoods"), "Return to town" if leaving else "Levels", "›")])
	add_row([item("special_settings" if game.special != null else "settings", "Settings", "›"), item("conditions", "Time & weather", "›")])
	add_row([item("sound", "Sound " + ("on" if game.sound_enabled else "off")), item("help", "How to play")])
	if game.special != null:
		note("%d / %d %s · %d pts · %.1fs" % [game.special.cleared, game.special.units.size(), game.special.noun(), game.special.score, maxf(0, (game.special.deadline - game.special.tick) / 60.0)], 28)
	else:
		note("%d pts · Best %d" % [game.model.score, game.best] if game.best > 0 else "%d pts" % game.model.score, 28)
	primary("resume", "Resume")

func levels() -> void:
	eyebrow = "NEIGHBORHOODS   %d / %d" % [game.menu_page + 1, LevelRoute.CHAPTERS.size()]
	title = LevelRoute.CHAPTERS[game.menu_page]
	var cleared: int = LevelRoute.ORDER.filter(func(board): return Traffic.GOALS[board] > 0 and game.records.has_clear(board)).size()
	subtitle = "%d / %d cleared" % [cleared, Traffic.LEVEL_COUNT - 1]
	add_row([item("page_%d" % (game.menu_page - 1) if game.menu_page > 0 else "", "‹  Previous", "", "choice"), item("page_%d" % (game.menu_page + 1) if game.menu_page + 1 < LevelRoute.CHAPTERS.size() else "", "Next  ›", "", "choice")])
	for index in LevelRoute.page_levels(game.menu_page):
		var available: bool = game.level_available(index)
		var earned: bool = game.records.has_clear(index)
		var state := "Current" if game.level == index else ("Cleared" if earned else ("Endless" if Traffic.GOALS[index] == 0 else "Ready"))
		if not available:
			state = "Clear " + Traffic.LEVEL_NAMES[LevelRoute.track_neighbor(index, -1)]
		add_row([item("level_%d" % index if available else "", Traffic.LEVEL_NAMES[index], state, "level", index)], maxf(row_height, 64.0))
	add_row([item("specials", "Specials", "3 shifts")])
	var daily_ready: bool = game.level_available(1)
	var entry: Dictionary = game.records.days.get(game.browsed_date, {})
	var daily_note := "Clear Market Corner"
	if daily_ready and not entry.is_empty():
		daily_note = "%s · %s · Best %d" % [game.browsed_date, Traffic.LEVEL_NAMES[entry.level], game.records.daily_best(game.browsed_date, game.continuous_flow)]
	add_row([item("daily" if daily_ready else "", "Today's drive · %d stamps" % game.records.stamp_count(), daily_note, "stack")])
	back()

func level_detail() -> void:
	var index: int = game.selected_menu_level
	eyebrow = "NEIGHBORHOOD"
	title = Traffic.LEVEL_NAMES[index]
	subtitle = LevelRoute.LESSONS[index]
	var goal := roundi(Traffic.GOALS[index] * ArrivalDirector.TRAFFIC_RATES[game.difficulty])
	note("%s · %s" % [ArrivalDirector.DIFFICULTY_NAMES[game.difficulty], "%d cars" % goal if goal else "Endless traffic"])
	var record: int = game.records.best(index, game.difficulty, game.continuous_flow)
	note("Best %d points" % record if record else "Set your first record")
	var classic: int = game._bests_for(game.difficulty, game.continuous_flow)[index]
	if classic > 0:
		note("Classic record %d" % classic)
	primary("play_level", "Play")
	back()

func specials() -> void:
	title = "Specials"
	subtitle = "One swipe per dispatch"
	var options := []
	for i in range(3):
		options.append(choice("special_mode_%d" % i, ArrivalDirector.DIFFICULTY_NAMES[i], game.special_mode == i))
	add_row(options)
	for i in range(3):
		var record: int = game.records.special_best(SpecialShift.KEYS[i], game.special_mode)
		var detail: String = ["Fill and share the lock", "Arrange a passing meet", "Reserve runway arrival slots"][i]
		if record > 0:
			detail += " · Best %d" % record
		add_row([item("special_" + SpecialShift.KEYS[i], SpecialShift.TITLES[i], detail, "special", i)], maxf(row_height, 76.0))
	back()

func settings() -> void:
	var is_special: bool = game.special != null
	title = "Settings"
	subtitle = "Preferences apply immediately"
	for i in range(3):
		var enabled: bool = [game.sound_enabled, game.haptics_enabled, game.reduced_motion][i]
		add_row([item(["sound", "haptics", "motion"][i], ["Sound", "Haptics", "Reduced motion"][i], "On" if enabled else "Off")])
	add_row([item("conditions", "Time & weather", game.condition_summary() + "  ›")])
	if not game.daily_date.is_empty():
		note("Today's drive fixes controls and traffic.")
	else:
		note("These changes restart traffic", 28)
		if not is_special:
			add_row([choice("single", "Single release", not game.pending_flow), choice("continuous", "Continuous Flow", game.pending_flow)])
		var options := []
		for i in range(3):
			options.append(choice("difficulty_%d" % i, ArrivalDirector.DIFFICULTY_NAMES[i], game.pending_difficulty == i))
		add_row(options)
	var changed: bool = game.pending_difficulty != game.special.difficulty if is_special else game.settings_changed() and game.daily_date.is_empty()
	primary("special_apply" if is_special else "apply", "Restart with changes" if changed else "Done")
	back()

func conditions() -> void:
	title = "Time & weather"
	subtitle = game.condition_summary()
	for is_weather in [false, true]:
		note("Weather" if is_weather else "Time of day", 27)
		var options: Array = TownConditions.WEATHER_NAMES if is_weather else TownConditions.TIME_NAMES
		var selected: int = game.weather_choice if is_weather else game.time_choice
		for start in range(0, options.size(), 3):
			var group := []
			for i in range(start, mini(start + 3, options.size())):
				group.append(choice(("weather_" if is_weather else "time_") + str(i), options[i], i == selected))
			add_row(group)
	back()

func help_page() -> void:
	title = "How to play"
	if game.special == null:
		note("Swipe up/down or left/right.", 36)
		note("Both directions stay green in Continuous Flow.", 40)
		note("Single release sends a group per swipe.", 36)
		note("Clear queues before their bars fill.", 36)
		note("When gates close, hold traffic upstream.", 36)
		note("10 pts per car + up to 10 for short waits.", 36)
		note("Lose 1 bonus point per half-second stopped.", 36)
		note("+5 for nonstop linked crossings.", 36)
	else:
		var index := SpecialShift.KEYS.find(game.special.key)
		note(hud._special_legend(game.special), 44)
		note(SpecialShift.LESSONS[index], 44)
		note("Dispatch every vehicle before time expires.", 36)
		note("10 pts + up to 10 for short waits.", 36)
		note(["+5 per boat in a full lock", "+5 per train without signal delay", "+5 first-pass landing or timed departure"][index], 44)
	back()

func result() -> void:
	eyebrow = board_title().to_upper()
	var model: Traffic = game.model
	var shift: SpecialShift = game.special
	if shift != null:
		title = "Shift complete" if shift.completed else "Shift ended"
		hero = "%d points" % shift.score
		subtitle = "%d / %d %s · %s" % [shift.cleared, shift.units.size(), shift.noun(), "New best" if shift.completed and shift.score > game.special_best else "Best %d" % game.special_best]
		note(shift.summary())
		add_row([item("same_seed", "Same traffic"), item("special_return", "Return to town")])
		add_row([item("breakdown", "Breakdown"), item("inspect", "View scene")])
		primary("advance", "New shift")
		return
	title = "Neighborhood clear" if model.completed else ("Queue overload" if model.overloaded else "Gridlock")
	hero = "%d points" % model.score
	var progress := "%d / %d cars" % [model.cleared, model.goal()] if model.goal() > 0 else "%d cars" % model.cleared
	var best := "New best" if model.score > game.starting_best and (model.completed or model.goal() == 0) else "Best %d" % game.best
	subtitle = progress + " · " + best
	if not model.completed:
		var reason := "%d/%d blocked · No direction can move" % [model.blocked_count(), model.crossing_count()]
		if model.overloaded:
			var crossing: int = model.roads[model.failed_lane].crossings[model.failed_segment]
			reason = "Queue filled · switch sooner"
			if model.gate_blocked(crossing):
				reason = "Closed gate queue filled · hold upstream"
			elif model.automatic_crossing(crossing):
				reason = "Exit queue filled · clear the road ahead"
		note(reason, 34)
	elif not game.starting_clear:
		note("Daily stamp earned" if not game.daily_date.is_empty() else "Landmark earned", 28)
	add_row([item("same_seed", "Same traffic"), item("breakdown", "Breakdown")])
	add_row([item("inspect", "View scene"), item("neighborhoods" if game.daily_date.is_empty() else "leave_daily", "Levels" if game.daily_date.is_empty() else "Return to town")])
	var destination: int = game.next_destination() if model.completed and game.daily_date.is_empty() else -1
	primary("advance", "Next · " + Traffic.LEVEL_NAMES[destination] if destination >= 0 else ("Replay" if model.completed or not game.daily_date.is_empty() else "Retry"), "Swipe up")

func breakdown() -> void:
	title = "Breakdown"
	if game.special != null:
		var shift: SpecialShift = game.special
		hero = "%d points" % shift.score
		note("%d complete + %d short wait + %d skill" % [shift.cleared * 10, shift.wait_points, shift.skill_points])
		note(shift.summary())
		note("Best %d" % maxi(game.special_best, shift.score if shift.completed else 0))
		if not game.special_prior.is_empty():
			note("Replay %+d points" % (shift.score - int(game.special_prior.score)))
	else:
		var model: Traffic = game.model
		hero = "%d points" % model.score
		note("%d car points" % (model.cleared * Traffic.CLEAR_POINTS))
		note("%d short wait points" % model.wait_points)
		note("%d Nonstop points" % model.nonstop_points)
		note("Best %d · %d Nonstop trips" % [game.best, model.nonstop])
		if game.classic_best() > 0:
			note("Classic record %d" % game.classic_best())
		if not game.replay_result.is_empty():
			note("Replay %+d pts · %+.1fs waiting" % [model.score - int(game.replay_result.score), (model.cleared_wait_ticks - int(game.replay_result.wait_ticks)) / 60.0])
	back()

func action_at(at: Vector2) -> String:
	layout()
	for action in actions:
		if actions[action].has_point(at):
			return action
	return ""

func rect_for(action: String) -> Rect2:
	layout()
	return actions.get(action, Rect2())

func draw() -> void:
	layout()
	if game.at_title and not game.suspended:
		draw_title()
		return
	if inspection:
		draw_item(actions.show_result, item("show_result", "Results", "", "primary"))
		return
	hud.draw_rect(Rect2(Vector2.ZERO, hud.size), Color(INK, 0.29))
	hud.draw_rect(box, PAPER)
	hud.draw_rect(Rect2(box.position, Vector2(box.size.x, 5)), INK)
	for i in range(5):
		var at := box.position + Vector2(box.size.x - 75 + i * 10, 0)
		hud.draw_colored_polygon(PackedVector2Array([at, at + Vector2(6, 0), at + Vector2(3, 5), at + Vector2(-3, 5)]), YELLOW)
	var x := box.position.x + 24.0
	var y := box.position.y + 21.0
	if not eyebrow.is_empty():
		y += 15 * text_scale
		scaled_label(Vector2(x, y), eyebrow, 13, box.size.x - 48, MUTED)
		y += 5 * text_scale
	y += 30 * text_scale
	scaled_label(Vector2(x, y), title, 30, box.size.x - 48, Color("#993b27") if title in ["Queue overload", "Gridlock", "Shift ended"] else INK)
	if not hero.is_empty():
		y += 47 * text_scale
		scaled_label(Vector2(x, y), hero, 42, box.size.x - 48, INK)
	if not subtitle.is_empty():
		y += 24 * text_scale
		scaled_label(Vector2(x, y), subtitle, 16, box.size.x - 48, MUTED, false, false)
	# The heading includes the score line when showing a result.
	y = box.position.y + header_height()
	for row in rows:
		var rects := row_rects(y, row)
		for i in range(row.items.size()):
			draw_item(rects[i], row.items[i])
		y += float(row.height)

func draw_title() -> void:
	var w := minf(hud.size.x - 36.0, 440)
	var h := w * LOGO.get_height() / LOGO.get_width()
	hud.draw_texture_rect(LOGO, Rect2((hud.size.x - w) / 2, hud.safe_top + 34, w, h), false)
	var goal: int = game.model.goal()
	draw_item(actions.play, item("play", "Swipe to play", "%s · %s" % [board_title(), "%d cars" % goal if goal > 0 else "Endless"], "primary"))
	var dock: Rect2 = actions.neighborhoods.merge(actions.settings)
	hud.panel(dock, INK, 8)
	for action in ["neighborhoods", "specials", "settings"]:
		var rect: Rect2 = actions[action]
		var name: String = {"neighborhoods": "Levels", "specials": "Specials", "settings": "Settings"}[action]
		if action != "neighborhoods":
			hud.draw_line(rect.position + Vector2(0, 12), rect.position + Vector2(0, rect.size.y - 12), Color("#53676c"), 1)
		if game.tap_action == action:
			hud.panel(rect.grow(-3), MUTED, 5)
		scaled_label(rect.get_center() + Vector2(0, 6), name, 17, rect.size.x - 8, PAPER, true)

func draw_item(rect: Rect2, data: Dictionary) -> void:
	var center := rect.get_center()
	var pressed: bool = not data.action.is_empty() and game.tap_action == data.action
	var focused: bool = not data.action.is_empty() and game.focus_action == data.action
	var tint := INK if not data.action.is_empty() else MUTED
	match data.style:
		"primary":
			hud.panel(rect.grow(-2), INK, 9)
			var face := Rect2(rect.position + Vector2(5, 5 if pressed else 1), rect.size - Vector2(10, 9))
			hud.panel(face, YELLOW, 6)
			scaled_label(center + Vector2(0, 6 if data.detail.is_empty() else -3), data.name, 22, rect.size.x - 26, INK, true)
			if not data.detail.is_empty():
				scaled_label(center + Vector2(0, 19), data.detail, 15, rect.size.x - 26, INK, true, false)
		"choice", "selected":
			hud.panel(rect.grow(-3), INK if data.style == "selected" else (Color("#d0cbbd") if pressed else Color("#e9e5d5")), 5)
			var chosen: bool = data.style == "selected"
			if chosen:
				var mark := rect.position + Vector2(11, rect.size.y / 2)
				hud.draw_polyline(PackedVector2Array([mark + Vector2(-3, 0), mark + Vector2(0, 4), mark + Vector2(6, -5)]), PAPER, 2.0, true)
			scaled_label(center + Vector2(7 if chosen else 0, 6), data.name, 16, rect.size.x - (24 if chosen else 10), PAPER if chosen else tint, true)
		"note":
			scaled_label(rect.position + Vector2(0, rect.size.y / 2 + 6), data.name, 16, rect.size.x, MUTED, false, false)
		"level", "special", "stack":
			hud.draw_line(rect.position, Vector2(rect.end.x, rect.position.y), DIVIDER, 1)
			if pressed:
				hud.draw_rect(rect, Color("#e6e0cc"))
			var offset := 0.0
			if data.icon >= 0:
				if data.style == "level":
					hud.landmark(Vector2(rect.position.x + 25, center.y), data.icon, game.records.has_clear(data.icon))
				else:
					hud.special_icon(Vector2(rect.position.x + 29, center.y), data.icon)
				offset = 68.0
			scaled_label(Vector2(rect.position.x + offset, center.y - 4), data.name, 19, rect.size.x - offset, tint)
			scaled_label(Vector2(rect.position.x + offset, center.y + 17), data.detail, 14, rect.size.x - offset, MUTED, false, false)
		_:
			hud.draw_line(rect.position, Vector2(rect.end.x, rect.position.y), DIVIDER, 1)
			if pressed:
				hud.draw_rect(rect, Color("#e6e0cc"))
			var detail_width: float = hud.font.get_string_size(data.detail, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(14 * text_scale)).x if not data.detail.is_empty() else 0.0
			detail_width = minf(detail_width, rect.size.x * 0.54)
			scaled_label(rect.position + Vector2(0, rect.size.y / 2 + 6), data.name, 17, rect.size.x - detail_width - 5, tint)
			if detail_width > 0:
				scaled_label(Vector2(rect.end.x - detail_width, center.y + 5), data.detail, 14, detail_width, MUTED, false, false)
	if focused:
		hud.draw_rect(rect.grow(-2), Color("#2166ad"), false, 2)

func scaled_label(at: Vector2, value: String, font_size: int, max_width: float, tint: Color, centered: bool = false, heavy: bool = true) -> void:
	hud.fit_label(at, value, roundi(font_size * text_scale), max_width, tint, centered, heavy)
