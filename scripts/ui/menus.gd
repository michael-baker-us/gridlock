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
var paint: StreetCanvas
var motion: StreetMotion
var game: Node3D
var actions: Dictionary = {}
var rows: Array[Dictionary] = []
var box := Rect2()
var row_height := 54.0
var text_scale := 1.0
var title := ""
var eyebrow := ""
var subtitle := ""
var tabs: Array[Dictionary] = []
var tab_bounds: Array[Rect2] = []
var footer: Dictionary = {}
var footer_bounds := Rect2()
var export_bounds := Rect2()
var body_height := 0.0
var chapter_controls: Array[Dictionary] = []
var chapter_bounds: Array[Rect2] = []
var inspection := false
var tour_map := TourMap.new()

func _init(owner: Control, controller: Node3D) -> void:
	hud = owner
	game = controller
	motion = hud.motion
	motion.sheet.draw.connect(draw_sheet)
	motion.title.draw.connect(draw_title)

func add_row(items: Array, height: float = 0.0) -> void:
	rows.append({"items": items, "height": height if height > 0 else row_height})

func item(action: String, name: String, detail: String = "", style: String = "row", icon: int = -1) -> Dictionary:
	return {"action": action, "name": name, "detail": detail, "style": style, "icon": icon}

func note(value: String, height: float = 36.0) -> void:
	add_row([item("", value, "", "note")], height)

func choice(action: String, name: String, selected: bool) -> Dictionary:
	return item(action, name, "", "selected" if selected else "choice")

func primary(action: String, name: String, detail: String = "") -> void:
	footer = item(action, name, detail, "primary")

func board_title() -> String:
	if game.arcade.get("kind","") == "trial": return game.arcade.title
	return Traffic.LEVEL_NAMES[game.level] if game.special == null else SpecialShift.TITLES[SpecialShift.KEYS.find(game.special.key)]

func mode_summary() -> String:
	if game.special != null:
		return ArrivalDirector.DIFFICULTY_NAMES[game.special.difficulty]
	var control := "Continuous Flow" if game.continuous_flow else "Single release"
	var rules := "" if game.model.queue_overload else " · Gridlock only"
	return ArrivalDirector.DIFFICULTY_NAMES[game.difficulty] + " · " + control + rules

func overlay_visible() -> bool:
	return game.suspended or (game.is_terminal() and game.loss_hold <= 0 and not game.inspect_result and not game.at_title)

func current_tab() -> String:
	if not game.suspended:
		return "run_tab"
	match game.menu:
		"tour": return "tour"
		"neighborhoods", "specials": return "neighborhoods"
		"settings", "special_settings", "conditions": return "special_settings" if game.special != null else "settings"
	return "run_tab"

func build_tabs() -> void:
	var name := "Home" if game.at_title else ("Results" if game.is_terminal() else "Run")
	if game.special != null or game.detour():
		tabs = [item("run_tab", name), item("special_settings" if game.special != null else "settings", "Settings")]
	else:
		tabs = [item("run_tab", name), item("tour", "Tour"), item("neighborhoods", "Bonus"), item("settings", "Settings")]
	for tab in tabs:
		tab.style = "tab_selected" if tab.action == current_tab() else "tab"

func layout() -> void:
	if not tour_visible() and overlay_visible(): tour_map.release_scenes()
	actions.clear()
	rows.clear()
	tabs.clear()
	tab_bounds.clear()
	chapter_controls.clear()
	chapter_bounds.clear()
	footer.clear()
	title = ""
	subtitle = ""
	eyebrow = ""
	inspection = false
	text_scale = StreetLayout.text_scale(hud.get_viewport())
	var height_limit: float = (hud.size.y - hud.safe_top - hud.safe_bottom - header_height() - 36.0) / 7.0
	row_height = clampf(StreetLayout.touch_size(hud.get_viewport()), 52.0, maxf(52.0, height_limit))
	if game.at_title and not game.suspended:
		layout_title()
		return
	if not overlay_visible():
		if game.is_terminal():
			inspection = true
			var width := minf(hud.size.x - 36, 440)
			var height := maxf(60, row_height)
			actions["show_result"] = Rect2((hud.size.x-width)/2, hud.size.y - hud.safe_bottom - height - 4, width, height)
		else:
			actions["pause"] = hud.pause_rect()
		return
	build_tabs()
	var page: String = game.menu if game.suspended else "pause"
	match page:
		"arcade","passport","rankings","missions","trials","card": arcade_page(page)
		"tour":
			if tour_map.cards: postcards()
			elif tour_map.enabled: map_levels()
			else: world_levels()
		"neighborhoods": levels()
		"specials": specials()
		"settings", "special_settings": settings()
		"conditions": conditions()
		_:
			if game.is_terminal():
				result()
			else:
				pause()
	if footer.is_empty():
		primary("dismiss", "Back to title" if game.at_title else ("View scene" if game.is_terminal() else "Resume"))
	# All tabs share a sheet, with room for the largest chapter.
	# Header, body start, tab strip and footer are invariant within a viewport.
	body_height = maxf(4.0 * maxf(row_height, 62.0) + row_height, 58.0 + 30.0 + 32.0 + 28.0 + 2.0 * row_height)
	var footer_height := maxf(row_height, 62.0)
	var total: float = 22.0 + row_height + header_height() + body_height + footer_height + hud.safe_bottom + 14.0
	var width := minf(hud.size.x, 500.0)
	box = Rect2((hud.size.x - width) / 2.0, hud.size.y - total, width, total)
	if StreetLayout.wide(hud.size):
		width = maxf(540.0, 8.0 * row_height + 48.0)
		box = Rect2((hud.size - Vector2(width, total)) / 2, Vector2(width, total))
	var tab_row := {"items": tabs, "height": row_height}
	tab_bounds = row_rects(box.position.y + 22.0, tab_row)
	for i in range(tabs.size()):
		actions[tabs[i].action] = tab_bounds[i]
	var heading_top := box.position.y + 22.0 + row_height
	if not chapter_controls.is_empty():
		var right := box.end.x - 24.0
		var target := row_height if chapter_controls.size()==2 else row_height*1.5
		for i in range(chapter_controls.size()):
			var rect := Rect2(right - (chapter_controls.size() - i) * target - (chapter_controls.size() - 1 - i) * 6.0, heading_top + 14.0, target, row_height)
			chapter_bounds.append(rect)
			var action: String = chapter_controls[i].action
			if not action.is_empty():
				actions[action] = rect
	var y := heading_top + header_height()
	# Leave a gap between the last row and the footer, even after rounding.
	var footer_top := y + body_height + 2.0
	if page=="card":
		export_bounds = Rect2(box.position.x+10,heading_top,box.size.x-20,header_height()+190)
	if tour_visible():
		var touch := StreetLayout.touch_size(hud.get_viewport())
		if StreetLayout.wide(hud.size):
			actions["map_spin"] = Rect2((box.position.x-touch)/2, hud.size.y-hud.safe_bottom-touch-24, touch, touch)
		elif box.position.y > hud.safe_top+touch+12:
			actions["map_spin"] = Rect2(box.end.x-touch-10, box.position.y-touch-10, touch, touch)
	if map_visible():
		var touch := StreetLayout.touch_size(hud.get_viewport())
		var map_rect := Rect2(box.position.x + 16, y, box.size.x - 32, body_height - row_height - 4)
		tour_map.layout(map_rect, touch, actions, hud.bold)
		y = map_rect.end.y + 2
	for row in rows:
		var rects := row_rects(y, row)
		for i in range(row.items.size()):
			var action: String = row.items[i].action
			if not action.is_empty():
				actions[action] = rects[i]
		y += float(row.height)
	footer_bounds = Rect2(box.position.x + 24.0, footer_top, box.size.x - 48.0, footer_height)
	actions[footer.action] = footer_bounds

func header_height() -> float:
	return 84.0 * text_scale

func row_rects(y: float, row: Dictionary) -> Array[Rect2]:
	var count: int = row.items.size()
	var width := (box.size.x - 48.0 - (count - 1) * 8.0) / count
	var rects: Array[Rect2] = []
	for i in range(count):
		rects.append(Rect2(box.position.x + 24.0 + i * (width + 8.0), y, width, float(row.height)))
	return rects

func layout_title() -> void:
	var w := minf(hud.size.x - 48.0, 440.0)
	var wide := StreetLayout.wide(hud.size)
	var dock_height := maxf(68, row_height)
	var x := (hud.size.x - w) / 2
	var bottom: float = hud.size.y - hud.safe_bottom - (24 if wide else 6)
	if hud.keyboard_hints: bottom -= 52
	var dock := Rect2(x, bottom - dock_height, w, dock_height)
	var side := roundf(w * 0.218)
	actions["arcade"] = Rect2(dock.end.x - 3 * side,dock.position.y,side,dock.size.y)
	actions["tour"] = Rect2(dock.position, Vector2(w - 3 * side, dock.size.y))
	actions["neighborhoods"] = Rect2(dock.end.x - 2 * side, dock.position.y, side, dock.size.y)
	actions["settings"] = Rect2(dock.end.x - side, dock.position.y, side, dock.size.y)
	var arrow := maxf(50, StreetLayout.touch_size(hud.get_viewport()))
	var y := dock.position.y - 86.0
	actions["play"] = Rect2(dock.position.x + arrow, y, w - 2 * arrow, 74)
	actions["previous_stop"] = Rect2(dock.position.x, y, arrow, 74)
	actions["next_stop"] = Rect2(dock.end.x - arrow, y, arrow, 74)

const Book = DriveRecords.Passport

func arcade_page(page: String) -> void:
	var book = game.records.book
	var m: Traffic = game.model
	eyebrow = "WORLD TOUR"
	title = "Arcade"
	subtitle = mode_summary()
	if page == "arcade":
		var board: int = game.level if WorldTour.contains(game.level) else game.tour_stop
		var times: Array = book.ranks.get(Book.ladder(m,"survival/%d"%board),[])
		var city: String = Traffic.LEVEL_NAMES[board]
		if not times.is_empty(): city += " · " + Book.clock(times[0][0])
		add_row([item("survival","City Survival",city,"stack"),item("endless","Endless Tour","Until gridlock","stack")])
		add_row([item("missions","City missions","8 city goals","stack"),item("trials","Network trials","%d road layouts"%Traffic.City.TRIALS.size(),"stack")])
		for kind in ["week","season"]:
			var c := Book.challenge(game.browsed_date,kind)
			var done: bool = book.badges.has(Book.ladder(m,c.id))
			var task: String = "5 cities · Finish in " + Traffic.LEVEL_NAMES[Book.rally_stop(c.level,4)] if kind=="week" else "15 quick trips · Earn " + Book.PAINTS[Book.season_index(game.browsed_date)]
			add_row([item(kind,c.title+" · "+Traffic.LEVEL_NAMES[c.level],"Completed" if done else task,"stack")])
		add_row([item("passport","Passport"),item("rankings","Records")])
	elif page == "trials":
		title = "Network trials"
		subtitle = "Choose a road challenge"
		chapter_controls = [item("trial_page","%d / %d ›"%[game.trial_page+1,Traffic.City.TRIALS.size()/4],"","choice")]
		for index in range(game.trial_page*4,game.trial_page*4+4):
			var id: int = Traffic.City.TRIALS.keys()[index]
			var spec: Array = Traffic.City.TRIALS[id]
			var done: bool = book.badges.has(Book.ladder(m,"trial/%d"%id))
			add_row([item("trial_%d"%id,spec[0]+(" · Done" if done else ""),spec[1],"stack")],maxf(62,row_height))
		primary("arcade","Arcade")
	elif page == "missions":
		title = "Missions"
		subtitle = "Select a city to start"
		chapter_controls = [item("mission_page","%d / 2 ›"%(game.mission_page+1),"","choice")]
		for index in range(game.mission_page*4,game.mission_page*4+4):
			var id: int = Traffic.City.MISSIONS.keys()[index]
			var spec: Array = Traffic.City.MISSIONS[id]
			var done: bool = book.badges.has(Book.ladder(m,"mission/%d"%id))
			add_row([item("mission_%d"%id,Traffic.LEVEL_NAMES[id]+(" · Done" if done else ""),spec[1],"stack")],maxf(62,row_height))
		primary("arcade","Arcade")
	elif page == "passport":
		var pages := Book.pages()
		var at := pages.find(game.passport_page)
		var region := Book.region(game.passport_page)
		var ids: Array = Book.REGIONS.values()[region]
		var start := ids.find(game.passport_page)
		title = Book.REGIONS.keys()[region]
		eyebrow = "PASSPORT   %d / %d" % [book.stamps.size(), WorldTour.COUNT]
		subtitle = "%d / %d  ·  %s"%[book.collected(region),ids.size(),Book.RIDES[region]]
		chapter_controls = [item("region_%d"%pages[at-1],"‹","","choice"),item("region_%d"%pages[(at+1)%pages.size()],"›","","choice")]
		for id in ids.slice(start,start+4):
			var earned: bool = book.stamps.has(str(id))
			add_row([item("level_%d"%id,Traffic.LEVEL_NAMES[id],"Stamped" if earned else "Visit","stamp",id)])
		if book.themes.is_empty():
			note("Medals · 6 streak / 60% quick / 1 priority",42)
		else:
			add_row([item("paint","Theme · "+("Original" if book.theme < 0 else Book.PAINTS[book.theme]),"Tap to change","stack")])
		primary("arcade","Arcade")
	elif page == "rankings":
		eyebrow = "ON THIS DEVICE"
		title = "Records"
		var stats := item("","","","stats")
		var pb: Array = book.personal.get(Book.rules(m),[0,0,0])
		stats.values = [["CONVOY",str(pb[0])],["RECOVERED",str(pb[1])],["CARS",str(pb[2])]]
		add_row([stats],60)
		var ranks: Array = book.ranks.get(Book.ladder(m,game.contest_id()),[])
		note("Top five · "+game.arcade.get("title",board_title()),35)
		if ranks.is_empty(): note("Finish a drive to set a record")
		for i in ranks.size():
			var value := Book.clock(ranks[i][0]) if m.city.mode == "survival" else "%d pts"%ranks[i][0]
			note("%d    %s    ·    %d cars    ·    %s"%[i+1,value,ranks[i][1],ranks[i][2]],35)
		primary("card_back" if game.is_terminal() else "arcade","Results" if game.is_terminal() else "Arcade")
	elif page == "card":
		eyebrow = "GRIDLOCK   /   "+game.today()
		title = board_title()
		add_row([item("",game.arcade.get("title","Daily" if not game.daily_date.is_empty() else ("World Tour" if not m.tour.is_empty() else "Bonus")),"Clear" if m.completed else ("Stop %d"%(game.leg+1) if m.city.mode=="endless" else "Attempt"),"stamp",m.level)],62)
		add_row([item("",Book.clock(m.tick) if m.city.mode=="survival" else "%d points"%game.total_score(),"","score")],62)
		var stats := item("","","","stats")
		stats.values = [["CARS",str(game.total_cars+m.cleared)],["CONVOY",str(m.longest_streak)],["NONSTOP",str(game.total_nonstop+m.nonstop)]]
		add_row([stats],62)
		note(game.card_status if not game.card_status.is_empty() else "Save the card and share it from your device",40)
		add_row([item("rankings","Records"),item("card_back","Results")])
		primary("save_card","Save PNG")

func draw_stamp(point: Vector2, board: int, earned: bool) -> void:
	# A small ink print of the actual street network in each city.
	var ink := Color("#087064") if earned else MUTED
	paint.draw_circle(point,19,Color("#afe7cb") if earned else Color("#e3e6db"))
	paint.draw_arc(point,18,0,TAU,36,ink,1.8,true)
	if not WorldTour.contains(board): return
	var city := WorldTour.data(board)
	var bounds := Rect2()
	var points := PackedVector2Array()
	for p in city.points:
		var pt := Vector2(p[0],p[2]).rotated(-0.38)
		points.append(pt)
		bounds = bounds.expand(pt)
	for i in points.size():
		points[i] = point+(points[i]-bounds.get_center())*27/maxf(1,bounds.size.length())
	for road in city.roads:
		if road[0] in ["H","T"]: continue
		for n in range(1,road[1].size()):
			paint.draw_line(points[road[1][n-1]],points[road[1][n]],ink,2,true)
	for pt in points: paint.draw_circle(pt,2.6,ink,true,-1,true)
	paint.draw_circle(points[0],1.6,YELLOW)

func pause() -> void:
	eyebrow = "READY" if game.at_title else "PAUSED"
	if game.special == null and not game.detour():
		chapter_controls = [item("arcade","Arcade","","choice")]
		eyebrow += "   /   " + ("WORLD TOUR   %02d / %d" % [game.level - WorldTour.FIRST + 1, WorldTour.COUNT] if WorldTour.contains(game.level) else "BONUS")
	title = board_title()
	subtitle = mode_summary()
	var stats := item("", "", "", "drive")
	if game.special != null:
		var shift: SpecialShift = game.special
		stats.values = [["CLEARED","%d / %d"%[shift.cleared,shift.units.size()]],["POINTS",str(shift.score)],["TIME","%.1fs"%maxf(0,(shift.deadline-shift.tick)/60.0)]]
		add_row([stats],66)
		note(hud._special_legend(shift),28)
		note("Expert · " + SpecialShift.CHALLENGES[SpecialShift.KEYS.find(shift.key)],28)
		note(SpecialShift.LESSONS[SpecialShift.KEYS.find(shift.key)],28)
		add_row([item("special_return","Return to road","›"),item("sound","Sound "+("on" if game.sound_enabled else "off"))])
		add_row([item("conditions","Time & weather","›")])
	else:
		var model: Traffic = game.model
		var progress := "%d / %d"%[model.cleared,model.goal()] if model.goal()>0 else str(model.cleared)
		stats.values = [["CARS",progress],["POINTS",str(game.total_score())],["BEST",Book.clock(game.best) if model.city.mode=="survival" else (str(game.best) if game.best > 0 else "–")]]
		add_row([stats],66)
		if game.continuous_flow:
			add_row([item("","Up / down","W / S" if hud.keyboard_hints else "Swipe vertically","axis",0),
				item("","Left / right","A / D" if hud.keyboard_hints else "Swipe sideways","axis",1)],58)
		else:
			note("Use arrow keys or WASD to send traffic." if hud.keyboard_hints else "Swipe to send traffic in that direction.",42)
		if not game.arcade.is_empty():
			match model.city.mode:
				"trial":
					note(Traffic.City.TRIALS[model.level][1],30)
					note("%d / %d"%[model.city.milestone,Traffic.City.TRIALS[model.level][2]],30)
				"survival":
					note("City Survival · "+Book.clock(model.tick),30)
					note("Traffic increases over five minutes",30)
				"week":
					note("Weekly rally · %d / 5"%(game.leg+1),30)
					note("Final city" if game.leg == 4 else "Next · "+Traffic.LEVEL_NAMES[Book.rally_stop(game.arcade.level,game.leg+1)],30)
				_:
					note(Traffic.City.MISSIONS[model.level][1] if model.city.mode=="mission" else game.arcade.title,30)
					note("Priority vehicles earn +75 under 5s stopped",30)
		elif not model.tour.is_empty():
			note(model.tour.tip, 27)
			var progress_local := DriveRecords.goal_text(model.level,model.get(model.tour.skill))
			note(progress_local, 27)
			if game.daily_date.is_empty():
				if model.difficulty>0:
					note("Twin marks mean faster curb fill" if model.continuous_flow and not model.tour.is_empty() and model.city.mode not in ["mission","trial"] else "Short stripes track priority wait",27)
				else: note("Gold %d · Quick trips stop under 2s" % DriveRecords.gold(model.level,model.difficulty,model.continuous_flow),27)
			else:
				note("Finish to earn today’s stamp", 23)
		else:
			if game.daily_date.is_empty(): note("Clear queues before the curb fills." if model.queue_overload else "Striped curbs warn of congestion.",30)
			note("3 quick trips raise the multiplier, up to 4×.",30)
			note("Stay under 2s stopped per trip to keep it.",30)
		add_row([item("sound","Sound "+("on" if game.sound_enabled else "off")), item("conditions","Time & weather","›")])
		if not game.arcade.is_empty(): add_row([item("leave_arcade","Return to road","›")])
		elif not game.daily_date.is_empty():
			add_row([item("leave_daily", "Return to road", "›")])
	if not game.detour():
		note("Click outside or press Esc to close." if hud.keyboard_hints else "Tap outside or swipe down to close.",30)
	if not game.at_title:
		primary("resume", "Resume")

func levels() -> void:
	eyebrow = "BONUS ROADS   %d / %d" % [game.menu_page + 1, LevelRoute.CHAPTERS.size()]
	title = LevelRoute.CHAPTERS[game.menu_page]
	var cleared: int = LevelRoute.ORDER.filter(func(board): return Traffic.GOALS[board] > 0 and game.records.has_clear(board)).size()
	subtitle = "%d / %d cleared" % [cleared, Traffic.CITY_LEVEL_COUNT - 1]
	chapter_controls = [item("page_%d" % (game.menu_page - 1) if game.menu_page > 0 else "", "‹", "", "choice"), item("page_%d" % (game.menu_page + 1) if game.menu_page + 1 < LevelRoute.CHAPTERS.size() else "", "›", "", "choice")]
	# Selecting an unlocked row is the play action. Best scores live in that row.
	for index in LevelRoute.page_levels(game.menu_page):
		var available: bool = game.level_available(index)
		var earned: bool = game.records.has_clear(index)
		var state := "Current" if game.level == index else ("Cleared" if earned else ("Endless" if Traffic.GOALS[index] == 0 else "Ready"))
		if not available:
			state = "Clear " + Traffic.LEVEL_NAMES[LevelRoute.track_neighbor(index, -1)]
		else:
			var record: int = game.records.best(index, game.difficulty, game.continuous_flow)
			var classic: int = game.records.previous_best(index, game.difficulty, game.continuous_flow)
			if classic == 0:
				classic = game._bests_for(game.difficulty, game.continuous_flow)[index]
			state += " · Best %d" % record if record > 0 else (" · Previous %d" % classic if classic > 0 else "")
		add_row([item("level_%d" % index if available else "", Traffic.LEVEL_NAMES[index], state, "level", index)], maxf(row_height, 62.0))
	var daily_ready: bool = game.level_available(1)
	var entry: Dictionary = game.records.days.get(game.browsed_date, {})
	var daily_note := "Clear Market Corner"
	if daily_ready and not entry.is_empty():
		var best_today: int = game.records.daily_best(game.browsed_date, game.continuous_flow)
		daily_note = ("Best %d pts"%best_today) if best_today>0 else Traffic.LEVEL_NAMES[entry.level]
	add_row([item("daily" if daily_ready else "", "Today's drive", daily_note, "stack"), item("specials", "Specials  ›", "Boat, train, plane", "stack")])

func map_visible() -> bool:
	return tour_visible() and not tour_map.cards

func tour_visible() -> bool:
	return game.suspended and game.menu == "tour" and tour_map.enabled

func tour_cleared() -> int:
	var cleared := 0
	for index in range(WorldTour.FIRST, Traffic.LEVEL_COUNT):
		cleared += int(game.records.has_clear(index))
	return cleared

func map_levels() -> void:
	var board := tour_map.selected
	var data := WorldTour.data(board)
	eyebrow = "%d / %d   ·   DAILY IN CARDS" % [tour_cleared(), WorldTour.COUNT]
	title = "World Tour"
	if hud.keyboard_hints:
		subtitle = "Scroll to zoom or drag the map"
	else:
		subtitle = "Tap a number to zoom" if tour_map.zoom == 1.0 else "Tap a pin or drag the map"
	chapter_controls = [item("postcards", "Cards", "", "choice"), item("world_list", "List", "", "choice")]
	add_row([
		item("map_minus" if tour_map.zoom>1 else "", "−", "", "map_tool"),
		item("map_plus" if tour_map.zoom<TourMap.MAX_ZOOM else "", "+", "", "map_tool"),
		item("map_world", "World", "", "map_tool"),
		item("map_prev", "‹", "", "map_tool"),
		item("map_next", "›", "", "map_tool"),
	])
	var detail: String = data.district + " · " + data.country
	var best: int = game.records.best(board,game.difficulty,game.continuous_flow)
	var previous: int = game.records.previous_best(board,game.difficulty,game.continuous_flow)
	if best>0: detail += " · Best %d" % best
	elif previous>0: detail += " · Previous %d" % previous
	var verb := "Choose " if game.at_title else ("Resume " if board==game.level and not game.is_terminal() else "Play ")
	primary("level_%d" % board,verb+data.name,detail)

func postcards() -> void:
	var board := tour_map.selected
	var flow: bool = game.continuous_flow
	var mode: int = game.difficulty
	var records: DriveRecords = game.records
	var data := WorldTour.data(board)
	var marks := item("", "", "", "medals")
	marks.earned = records.marks(board, mode, flow)
	eyebrow = "POSTCARDS   /   %d OF %d" % [tour_cleared(), WorldTour.COUNT]
	title = data.name
	subtitle = mode_summary()
	chapter_controls = [item("world_map", "Map", "", "choice"), item("world_list", "List", "", "choice")]
	add_row([marks], 59)
	note("Local · " + DriveRecords.goal_text(board), 26)
	var target := DriveRecords.gold(board, mode, flow)
	var best := records.best(board, mode, flow)
	note("Gold %d · Best %d · %s" % [target, best, "%d to go" % (target-best) if best < target else "Earned"], 26)
	var unvisited := records.next_task(board,mode,flow,true)
	var nearby := records.next_task(board,mode,flow,false)
	add_row([item("unvisited" if unvisited >= 0 else "", "Unvisited" if unvisited >= 0 else "All visited"),
		item("challenge" if nearby >= 0 else "", "Nearby task" if nearby >= 0 else "All done")])
	var daily := records.tour_day(game.browsed_date)
	var week := item("", "", "", "week")
	week.earned = records.tour_week(game.browsed_date)
	add_row([week], 42)
	var stamp: String = "tour/" + game.browsed_date
	var daily_best := records.daily_best(stamp, flow)
	var task := DriveRecords.goal_text(daily.level)
	add_row([item("tour_daily", "Today · " + Traffic.LEVEL_NAMES[daily.level], "Best %d · %s" % [daily_best, "Local earned" if daily.get("skill",false) else task], "stack")], maxf(62,row_height))
	var verb := "Choose " if game.at_title else ("Resume " if board == game.level and not game.is_terminal() else "Play ")
	primary("level_%d" % board, verb + data.name, data.district + " · " + data.country)

func world_levels() -> void:
	var page: int = game.tour_page - LevelRoute.CHAPTERS.size()
	var group: int = page / 2
	eyebrow = "WORLD TOUR   %d / %d" % [group + 1, WorldTour.SETS.size()]
	title = WorldTour.SETS[group]
	subtitle = "%d / %d cleared · %d/2" % [tour_cleared(), WorldTour.COUNT, page % 2 + 1]
	chapter_controls = [item("page_%d" % (game.tour_page - 1) if page > 0 else "", "‹", "", "choice"), item("page_%d" % (game.tour_page + 1) if game.tour_page + 1 < LevelRoute.page_count() else "", "›", "", "choice")]
	for board in LevelRoute.page_levels(game.tour_page):
		var data := WorldTour.data(board)
		var best: int = game.records.best(board, game.difficulty, game.continuous_flow)
		var previous: int = game.records.previous_best(board,game.difficulty,game.continuous_flow)
		var detail: String = data.district + (" · %d pts" % best if best > 0 else (" · Previous %d" % previous if previous > 0 else " · " + data.country))
		add_row([item("level_%d" % board, data.name, detail, "level", board)], maxf(row_height, 62.0))
	var jumps: Array = [item("world_map", "Map", "", "choice")]
	# Keep two rows of thumb-sized shortcuts. Neighbors wrap at both ends.
	var names := ["First", "Streets", "Water", "Heights", "Transit", "Open", "Rush", "Feats",
		"Wonders", "Harbors", "East", "Capitals", "Lights", "Africa", "Peaks", "South", "Finale"]
	for delta in [-3, -2, -1, 1, 2, 3, 4]:
		var index := posmod(group + delta, WorldTour.SETS.size())
		jumps.append(item("page_%d" % (LevelRoute.CHAPTERS.size() + index * 2), names[index], "", "choice"))
	add_row(jumps.slice(0, 4))
	add_row(jumps.slice(4))


func specials() -> void:
	eyebrow = "BONUS   /   DISPATCH"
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
			detail = ("Expert · " if game.records.efficiency.get("%s/%d" % [SpecialShift.KEYS[i],game.special_mode],false) else "") + SpecialShift.CHALLENGES[i] + " · Best %d" % record
		add_row([item("special_" + SpecialShift.KEYS[i], SpecialShift.TITLES[i], detail, "special", i)], maxf(row_height, 76.0))

func settings() -> void:
	var is_special: bool = game.special != null
	eyebrow = "PREFERENCES"
	title = "Settings"
	subtitle = "Sound and appearance apply immediately"
	add_row([item("sound", "Sound " + ("on" if game.sound_enabled else "off")), item("haptics", "Haptics " + ("on" if game.haptics_enabled else "off"))])
	add_row([item("motion", "Reduce motion", "On" if game.reduced_motion else "Off", "switch"), item("conditions", "Time & weather", ("Live · " + board_title() if game.using_live() else game.condition_summary()), "stack")])
	if game.detour():
		note("This drive fixes controls and traffic.")
		note("Queue overload on" if game.model.queue_overload else "Gridlock only")
	else:
		subtitle = "Traffic changes restart the drive"
		if not is_special:
			add_row([choice("single", "Single release", not game.pending_flow), choice("continuous", "Continuous Flow", game.pending_flow)])
		var options := []
		for i in range(3):
			options.append(choice("difficulty_%d" % i, ArrivalDirector.DIFFICULTY_NAMES[i], game.pending_difficulty == i))
		add_row(options)
		if not is_special:
			var detail := "On · A full curb ends the drive" if game.pending_overload else "Off · Only gridlock ends the drive"
			add_row([item("queue_overload", "Queue overload", detail, "switch")])
			if game.pending_flow and WorldTour.contains(game.level) and game.pending_difficulty > 0:
				subtitle = "Allow %.2fs for green when switching" % (Traffic.CHANGE_TICKS[game.pending_difficulty]/60.0)
	var changed: bool = game.pending_difficulty != game.special.difficulty if is_special else game.settings_changed() and not game.detour()
	if changed:
		primary("special_apply" if is_special else "apply", "Restart with changes")
	else:
		primary("dismiss", "Done")

func conditions() -> void:
	eyebrow = "PREFERENCES"
	title = "Time & weather"
	var city: bool = game.special == null and WorldTour.contains(game.level)
	var active: bool = game.using_live()
	subtitle = "Choose a preset to leave Live" if active else game.condition_summary()
	if city:
		if active:
			eyebrow = "CITY CONDITIONS"
			chapter_controls = [item("city_source", "Open-Meteo", "CC BY 4.0", "source")]
		add_row([item("live_city", "Live · " + board_title(), game.live_status(), "switch")])
	# On compact devices move each label onto its Auto button.
	var caption := 20 if city else 27
	var compact := city and row_height > 52
	for is_weather in [false, true]:
		if not compact: note("Weather" if is_weather else "Time of day", caption)
		var options: Array = TownConditions.WEATHER_NAMES if is_weather else TownConditions.TIME_NAMES
		var selected: int = game.weather_choice if is_weather else game.time_choice
		for start in range(0, options.size(), 3):
			var group := []
			for i in range(start, mini(start + 3, options.size())):
				var name: String = options[i]
				if compact and i == 0: name = "Auto sky" if is_weather else "Auto time"
				group.append(choice(("weather_" if is_weather else "time_") + str(i), name, not active and i == selected))
			add_row(group)
	# The Settings tab remains at the same location and returns directly to preferences.

func compare_run(model: Traffic, prior: Dictionary) -> String:
	if model.goal() > 0 and model.cleared != prior.cleared:
		return "%+d cars · %d left" % [model.cleared - int(prior.cleared), maxi(0, model.goal() - model.cleared)]
	var delta := model.score - int(prior.score)
	if model.completed and prior.get("completed", false):
		var changes := {"short wait": model.wait_points - int(prior.wait_points),
			"Nonstop": model.nonstop_points - int(prior.nonstop_points),
			"streak": model.streak_points - int(prior.streak_points),
			"city":model.city.points-int(prior.get("city_points",0))}
		var largest := "streak"
		for label in changes:
			if absi(changes[label]) > absi(changes[largest]): largest = label
		return "%+d pts · %s %+d" % [delta, largest, changes[largest]]
	return "%+d pts · %+.1fs stopped / car" % [delta,
		(model.cleared_wait_ticks / maxf(1, model.cleared) - float(prior.wait_ticks) / maxf(1,prior.cleared)) / 60.0]

func result() -> void:
	eyebrow = board_title().to_upper()
	var model: Traffic = game.model
	var shift: SpecialShift = game.special
	if shift != null:
		title = "Shift complete" if shift.completed else "Shift ended"
		subtitle = "%d / %d %s" % [shift.cleared, shift.units.size(), shift.noun()]
		add_row([item("", "%d points" % shift.score, "", "score")], 58)
		note("New best" if shift.completed and shift.score > game.special_best else "Best %d" % game.special_best, 30)
		note("%d complete + %d short wait + %d skill" % [shift.cleared * 10, shift.wait_points, shift.skill_points], 32)
		note(("Expert · " if shift.efficient() else "") + shift.summary(), 32)
		if not game.special_prior.is_empty():
			note("Replay %+d points" % (shift.score - int(game.special_prior.score)), 28)
		add_row([item("same_seed", "Same seed"), item("special_return", "Return to road")])
		add_row([item("inspect", "View scene")])
		primary("advance", "New shift", "Up arrow" if hud.keyboard_hints else "Swipe up")
		return
	chapter_controls = [item("card","Share","","choice")]
	if not model.completed and not game.film.frames.is_empty(): chapter_controls.append(item("watch","Watch","","choice"))
	if not game.arcade.is_empty():
		eyebrow = game.arcade.title.to_upper()
		title = "Complete" if model.completed else ("Queue overload" if model.overloaded else "Gridlock")
		subtitle = "Stop %d · %s"%[game.leg+1,board_title()] if model.city.mode=="endless" else board_title()
		if model.city.mode == "week": subtitle = "City %d / 5 · %s"%[game.leg+1,board_title()]
		if model.city.mode == "survival":
			add_row([item("",Book.clock(model.tick),"","score")],58)
			note("%d cars  ·  %d pts  ·  Best %s"%[model.cleared,model.score,Book.clock(game.best)])
		else:
			add_row([item("","%d points"%game.total_score(),"","score")],58)
			note("%d cars  ·  Best convoy %d  ·  Best %d"%[game.total_cars+model.cleared,model.longest_streak,game.best])
		if model.city.mode == "trial": note(Traffic.City.TRIALS[model.level][1])
		if model.city.mode == "season" and model.completed: note("Theme earned · "+Book.PAINTS[int(game.arcade.id.get_slice("/",2))])
		if model.city.mode=="mission": note(Traffic.City.MISSIONS[model.level][1])
		add_row([item("rankings","Records"),item("same_seed","Same seed")])
		add_row([item("leave_arcade","Return to road")])
		primary("advance","New tour" if model.city.mode=="endless" else "Retry","Up arrow" if hud.keyboard_hints else "Swipe up")
		return
	var on_tour: bool = WorldTour.contains(game.level) and game.daily_date.is_empty()
	var victory := "Bonus cleared" if game.daily_date.is_empty() else "Daily cleared"
	if on_tour:
		var count := tour_cleared()
		eyebrow = "WORLD TOUR   /   " + eyebrow
		victory = "Tour complete" if count==WorldTour.COUNT and not game.starting_clear else ("Stop cleared" if game.starting_clear else "Postcard earned")
	title = victory if model.completed else ("Queue overload" if model.overloaded else "Gridlock")
	subtitle = "%d / %d cars" % [model.cleared, model.goal()] if model.goal() > 0 else "%d cars" % model.cleared
	if on_tour:
		subtitle += "   ·   %d / %d stops cleared" % [tour_cleared(), WorldTour.COUNT]
	var record := "Best %d" % game.best if game.best > 0 else "Finish to set a best"
	if model.score > game.starting_best and (model.completed or model.goal() == 0):
		record = "New best +%d" % (model.score - game.starting_best) if game.starting_best > 0 else "First record"
	if game.starting_best == 0 and game.classic_best() > 0:
		record += " · Previous rules %d" % game.classic_best()
	if on_tour and model.completed:
		record += "  ·  %d/3 medals" % game.records.book.medal_count(model.level)
	add_row([item("", "%d points" % model.score, record, "score")], 86)
	var breakdown := item("", "", "", "breakdown")
	breakdown.values = [["BASE",str(model.cleared*Traffic.CLEAR_POINTS)],["LOW WAIT",str(model.wait_points)],["NONSTOP",str(model.nonstop_points)],["STREAK",str(model.streak_points)]]
	if model.city.points > 0: breakdown.values.append(["CITY",str(model.city.points)])
	add_row([breakdown],58)
	note("Best streak %d cars   ·   %d nonstop" % [model.longest_streak,model.nonstop],28)
	if not game.replay_result.is_empty():
		note(compare_run(model, game.replay_result), 28)
	if not model.completed:
		var reason := "%d/%d blocked · No direction can move" % [model.blocked_count(), model.crossing_count()]
		if on_tour and not model.overloaded:
			reason = "%d/%d blocked · Clear amber queues earlier" % [model.blocked_count(), model.crossing_count()]
		if model.overloaded:
			var crossing: int = model.roads[model.failed_lane].crossings[model.failed_segment]
			var heading := model.direction_at(model.failed_lane, model.failed_segment)
			reason = "Serve %s sooner · curb filled" % (Traffic.phase_name(heading) if model.continuous_flow else Traffic.NAMES[heading])
			if Traffic.same_phase(heading, model.phase.pending):
				reason = "Change queued · switch before amber"
			elif model.held_exit_direction(model.failed_lane, model.failed_segment) >= 0:
				reason = "Exit full · clear the next block first"
			if model.gate_blocked(crossing,model.failed_lane):
				reason = "Closed gate queue filled · hold upstream"
			elif model.automatic_crossing(crossing):
				reason = "Exit queue filled · clear the road ahead"
		note(reason, 36)
	elif on_tour:
		var gap := DriveRecords.gold(model.level,model.difficulty,model.continuous_flow) - model.score
		var local := "Local earned" if DriveRecords.skill_met(model) else DriveRecords.goal_text(model.level,model.get(model.tour.skill))
		note(local + (" · Gold" if gap <= 0 else " · %d to Gold" % gap), 28)
	elif not game.starting_clear or not game.daily_date.is_empty():
		note(("Daily stamp + Local" if DriveRecords.skill_met(model) else "Daily stamp earned") if not game.daily_date.is_empty() else "Landmark earned", 28)
	add_row([item("same_seed", "Same seed"), item("rankings","Records"), item("inspect", "View scene") if game.daily_date.is_empty() else item("leave_daily", "Return to road")])
	var destination: int = game.next_destination() if model.completed and game.daily_date.is_empty() else -1
	primary("advance", "Next · " + Traffic.LEVEL_NAMES[destination] if destination >= 0 else ("Replay" if model.completed or not game.daily_date.is_empty() else "Retry"), "Up arrow" if hud.keyboard_hints else "Swipe up")

func action_at(at: Vector2) -> String:
	layout()
	var spin: Rect2 = actions.get("map_spin", Rect2())
	if spin.has_point(at): return "map_spin"
	at -= motion.input_offset()
	for action in actions:
		if action!="map_spin" and actions[action].has_point(at):
			return action
	if map_visible() and tour_map.bounds.has_point(at):
		return tour_map.label_at(at)
	if overlay_visible() and not box.has_point(at):
		return "dismiss"
	return ""

func rect_for(action: String) -> Rect2:
	layout()
	var rect: Rect2 = actions.get(action, Rect2())
	if action!="map_spin" and rect.has_area(): rect.position += motion.offset()
	return rect

func sync_layers() -> void:
	var open := overlay_visible()
	if open or game.at_title or game.is_terminal(): layout()
	var travel := hud.size.y - box.position.y
	motion.show_layers(open, game.at_title and not open, travel, game.menu_drag_offset)
	if not open and not motion.sheet.visible: tour_map.release_scenes()
	if motion.sheet.visible and not tour_visible() and box.size.y>0:
		var fraction := 1.0-clampf(motion.sheet.position.y/maxf(1, travel),0,1)
		hud.draw_rect(Rect2(Vector2.ZERO,hud.size),Color(INK,0.32*fraction))
	if open:
		for i in range(tabs.size()):
			if tabs[i].style=="tab_selected": motion.select_tab(tab_bounds[i])
		motion.sheet.queue_redraw()
	elif game.at_title:
		motion.title.queue_redraw()

func draw_backdrop() -> void:
	if game.at_title and not game.suspended: return
	if game.loss_hold > 0 and not game.suspended: return
	if inspection:
		paint = hud
		draw_item(actions.show_result, item("show_result", "Results", "", "primary"))
		return
	if tour_visible():
		tour_map.show_preview(hud, game, box, actions.get("map_spin",Rect2()))

# A miniature of the region's actual two-tone reward in the passport.
func _regional_vehicle(at: Vector2) -> void:
	var index: int = Book.region(game.passport_page)
	var earned: bool = game.records.book.unlocked(index)
	var parts: Array = Book.LIVERIES[index]
	var body := Color(parts[1]) if earned else Color("#c0ccc5")
	var trim := Color(parts[2]) if earned else Color("#80938e")
	var wagon := index in [1,3,4]
	paint.panel(Rect2(at+Vector2(-26,9),Vector2(52,5)),Color(INK,0.18),3)
	paint.panel(Rect2(at+Vector2(-25,-4),Vector2(50,14)),INK,4)
	paint.panel(Rect2(at+Vector2(-23,-3),Vector2(46,10)),body,2)
	paint.panel(Rect2(at+Vector2(-20 if wagon else -15,-13),Vector2(33 if wagon else 28,12)),INK,3)
	paint.panel(Rect2(at+Vector2(-18 if wagon else -13,-11),Vector2(29 if wagon else 24,8)),Color("#9ed7db"),2)
	paint.draw_rect(Rect2(at+Vector2(-3,-12),Vector2(3,10)),INK)
	paint.draw_rect(Rect2(at+Vector2(-22,1),Vector2(44,3)),trim)
	paint.draw_rect(Rect2(at+Vector2(18,-2),Vector2(5,4)),YELLOW)
	if index in [2,5]: paint.panel(Rect2(at+Vector2(-6,-17),Vector2(11,5)),trim,1)
	for side in [-1,1]:
		var wheel := at+Vector2(15*side,8)
		paint.draw_circle(wheel,6,INK)
		paint.draw_circle(wheel,2.5,PAPER)

func draw_sheet() -> void:
	if not overlay_visible(): return
	paint = motion.sheet
	var base := box if StreetLayout.wide(hud.size) else box.grow_individual(0,0,0,28)
	paint.panel(base.grow_individual(0,5,0,5), Color(INK,0.21), 26)
	paint.panel(base, PAPER, 24)
	paint.panel(Rect2(box.get_center().x-21,box.position.y+9,42,5),Color("#92a49e"),3)
	var rail: Rect2 = tab_bounds.front().merge(tab_bounds.back())
	paint.panel(rail.grow_individual(3,-3,3,-3),Color("#e6e4d5"),12)
	var tab_face := motion.indicator.grow_individual(1,-6,1,-7)
	paint.panel(Rect2(tab_face.position+Vector2.DOWN*2,tab_face.size),Color("#d3a34a"),9)
	paint.panel(tab_face,Color("#ffda78"),9)
	for i in range(tabs.size()):
		draw_item(tab_bounds[i], tabs[i])
	var x := box.position.x + 24.0
	var heading_top := box.position.y + 22.0 + row_height
	var title_width := box.size.x - 48.0
	if not chapter_bounds.is_empty():
		title_width = chapter_bounds.front().position.x - x - 6.0
	for i in range(chapter_controls.size()):
		draw_item(chapter_bounds[i],chapter_controls[i])
	scaled_label(Vector2(x, heading_top + 18 * text_scale), eyebrow, 13, title_width, MUTED)
	var name_width := title_width
	if game.menu == "passport" and game.suspended and title_width > 149:
		_regional_vehicle(Vector2(x+title_width-30,heading_top+39*text_scale))
		name_width -= 62
	scaled_label(Vector2(x, heading_top + 48 * text_scale), title, 28, name_width, Color("#993b27") if title in ["Queue overload", "Gridlock", "Shift ended"] else INK)
	scaled_label(Vector2(x, heading_top + 72 * text_scale), subtitle, 16, title_width, MUTED, false, false)
	var y := heading_top + header_height()
	if map_visible():
		tour_map.draw(paint,game)
		y = tour_map.bounds.end.y + 2
	for row in rows:
		var rects := row_rects(y, row)
		for i in range(row.items.size()):
			draw_item(rects[i], row.items[i])
		y += float(row.height)
	draw_item(footer_bounds, footer)

func draw_title() -> void:
	if not game.at_title or game.suspended: return
	paint = motion.title
	var w := minf(hud.size.x - 36.0, 440)
	var h := w * LOGO.get_height() / LOGO.get_width()
	var top: float = hud.safe_top + 21.0
	var center: float = actions.play.get_center().x
	paint.draw_texture_rect(LOGO, Rect2(center - w/2, top, w, h), false)
	paint.tour_badge(Vector2(center,top+h+12))
	var goal: int = game.model.goal()
	var place := board_title()
	if WorldTour.contains(game.level):
		var country: String = WorldTour.data(game.level).country
		var detail := "%s, %s · %d cars" % [place, country, goal]
		if paint.font.get_string_size(detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x <= actions.play.size.x - 24:
			place += ", " + country
	else:
		place = "Bonus · " + place
	for step in [-1, 1]:
		var action := "previous_stop" if step < 0 else "next_stop"
		var box_rect: Rect2 = actions[action]
		var face := paint.keycap(box_rect.grow_individual(-3,-5,-3,-5),Color("#21464e"),INK,motion.pressure(action),5,true,game.reduced_motion)
		paint.chevron(face.get_center(), step, YELLOW, 4)
		if game.focus_action == action: paint.draw_rect(box_rect.grow(-2), YELLOW, false, 2)
	var target := "%d cars" % goal if goal > 0 else "Endless"
	if game.best > 0:
		place = board_title()
		target = "Best %d" % game.best
	draw_item(actions.play, item("play", "Play" if hud.keyboard_hints else "Swipe up to play", "%s · %s" % [place,target], "primary"))
	if hud.keyboard_hints:
		var dock: Rect2 = actions.tour.merge(actions.settings)
		var hints := Rect2(dock.position.x+3,dock.end.y+10,dock.size.x-6,40)
		paint.panel(hints,INK,10)
		var guide := "Enter to play   ·   WASD or arrows to drive   ·   Esc to pause"
		if hints.size.x < 390: guide = "Enter to play   ·   Arrows to drive   ·   Esc to pause"
		paint.fit_label(hints.get_center()+Vector2(0,5),guide,15,hints.size.x-12,PAPER,true)
	for key in ["tour","arcade","neighborhoods","settings"]:
		var rect: Rect2 = actions[key]
		var tint := Color("#086c65") if key=="tour" else Color("#21464e")
		var face := paint.keycap(rect.grow_individual(-3,0,-3,0),tint,Color("#0c222a"),motion.pressure(key),5,true,game.reduced_motion)
		if key == "tour":
			paint.dock_icon(face.get_center()+Vector2(-24,-10),key)
			scaled_label(face.get_center()+Vector2(16,-6),"%d/%d" % [tour_cleared(),WorldTour.COUNT],14,face.size.x-39,StreetCanvas.MINT,true)
			scaled_label(face.get_center()+Vector2(0,21),"Tour map",16,face.size.x-6,PAPER,true)
		elif key == "arcade":
			var start := face.get_center()+Vector2(-10,-19)
			paint.draw_line(start,start+Vector2.DOWN*23,YELLOW,2.5)
			paint.checkers(start,4,3,5,YELLOW)
			scaled_label(face.get_center()+Vector2(0,21),"Arcade",16,face.size.x-6,PAPER,true)
		else:
			paint.dock_icon(face.get_center()+Vector2(0,-10),key)
			scaled_label(face.get_center()+Vector2(0,21), "Bonus" if key=="neighborhoods" else "Settings", 16, face.size.x-6, PAPER, true)
		if game.focus_action==key: paint.draw_rect(rect.grow(-2),YELLOW,false,2)

func _button(rect: Rect2, key: String, fill := Color("#fffefa"), travel := 3.0) -> Rect2:
	var face := rect.grow_individual(0,-3,0,-4)
	if key.is_empty():
		paint.panel(face,Color("#ede9da"),8)
		return face
	var side := Color("#98aba8") if fill!=INK else Color("#091b22")
	return paint.keycap(face,fill,side,motion.pressure(key),travel,false,game.reduced_motion)

func _switch_on(key: String) -> bool:
	match key:
		"live_city": return game.live_enabled
		"queue_overload": return game.pending_overload
		"sound": return game.sound_enabled
		"motion": return game.reduced_motion
		_: return game.haptics_enabled

func _toggle(face: Rect2, key: String) -> void:
	var on := _switch_on(key)
	var pos := Vector2(face.end.x-26,face.get_center().y)
	paint.panel(Rect2(pos-Vector2(17,10),Vector2(34,20)),Color("#087258") if on else Color("#687775"),10)
	var slide := motion.switch_left if motion.switch_key==key and not game.reduced_motion else 0.0
	paint.draw_circle(pos+Vector2((7 if on else -7)*(1-2*slide),0),7,Color.WHITE,true,-1,true)

func _postcard_icon(point: Vector2, index: int, earned: bool) -> void:
	var color: Color = [Color("#73ddb9"), Color("#8ccdf6"), YELLOW, Color("#ff986c")][index]
	var ink := INK if earned else MUTED
	paint.draw_circle(point+Vector2.DOWN*2,16,ink,true,-1,true)
	paint.draw_circle(point,16,color if earned else PAPER.lerp(color,0.32),true,-1,true)
	paint.draw_arc(point,14,0,TAU,32,ink,1.2,true)
	match index:
		0:
			paint.draw_circle(point+Vector2.UP*3,6,ink,true,-1,true)
			paint.draw_colored_polygon(PackedVector2Array([point+Vector2(-5,0),point+Vector2(5,0),point+Vector2(0,9)]),ink)
			paint.draw_circle(point+Vector2.UP*3,2.5,PAPER)
		1:
			for i in range(3):
				var height := 13 if i == 1 else 8
				paint.draw_rect(Rect2(point+Vector2(i*6-8,6-height),Vector2(4,height)),ink)
		2:
			var star := PackedVector2Array()
			for i in range(10): star.append(point+Vector2.UP.rotated(i*PI/5)*(10 if i%2 == 0 else 4.5))
			paint.draw_colored_polygon(star,ink)
		3:
			for dx in [-4,3]:
				paint.draw_polyline(PackedVector2Array([point+Vector2(dx-2,-6),point+Vector2(dx+2,0),point+Vector2(dx-2,6)]),ink,3,true)
	if earned:
		var corner := point+Vector2(13,10)
		paint.draw_circle(corner,7,INK,true,-1,true)
		paint.draw_polyline(PackedVector2Array([corner+Vector2(-4,0),corner+Vector2(-1,3),corner+Vector2(4,-3)]),PAPER,2,true)

# Keep the result and the share card visually identical, including time records.
func _result_banner(rect: Rect2, data: Dictionary) -> void:
	var face := rect.grow_individual(0,-2,0,-4)
	var center := face.get_center()
	paint.panel(face,INK,13)
	for side in [-1,1]:
		var at := Vector2(center.x+side*(face.size.x/2-22),center.y)
		paint.checkers(at-Vector2(12,12),3,3,8,Color("#487075"))
	var offset := 3 if not data.detail.is_empty() else 11
	var base := center+Vector2(0,offset)
	scaled_label(base+Vector2.DOWN*2,data.name,32,face.size.x-80,Color("#ac5723"),true)
	scaled_label(base,data.name,32,face.size.x-80,YELLOW,true)
	if not data.detail.is_empty():
		scaled_label(center+Vector2(0,25),data.detail,15,face.size.x-20,PAPER,true)

func _stats(rect: Rect2, data: Dictionary) -> void:
	var values: Array = data.values
	var center := rect.get_center()
	var w := rect.size.x/values.size()
	var driving: bool = data.style=="drive"
	if driving: paint.panel(rect.grow_individual(0,-1,0,-5),INK,12)
	var peak := 0
	if data.style=="breakdown":
		for pair in values: peak = maxi(peak,int(pair[1]))
	for i in values.size():
		var x := rect.position.x+(i+0.5)*w
		var main := driving and i==1
		if i>0 and data.style!="breakdown":
			paint.draw_line(Vector2(x-w/2,center.y-18),Vector2(x-w/2,center.y+14),Color("#48646a") if driving else DIVIDER,1)
		var ink := PAPER if driving else INK
		var accent := StreetCanvas.MINT if driving else MUTED
		var y := center.y-3 if data.style=="breakdown" else center.y
		scaled_label(Vector2(x,y-9),values[i][0],12,w-6,YELLOW if main else accent,true)
		scaled_label(Vector2(x,y+15),values[i][1],27 if main else 21,w-8,YELLOW if main else ink,true)
		if data.style=="breakdown":
			var track := Rect2(x-w/2+6,y+20,w-12,4)
			paint.panel(track,Color("#e3dfce"),2)
			var amount := int(values[i][1])
			if amount>0:
				track.size.x = maxf(2,roundf(track.size.x*amount/peak))
				paint.panel(track,Color("#db7923") if amount==peak else Color("#118578"),2)

func _axis_hint(rect: Rect2, data: Dictionary) -> void:
	var face := rect.grow_individual(0,-3,0,-4)
	var model: Traffic = game.model
	var heading := Traffic.NORTH if data.icon==0 else Traffic.EAST
	var active := model.is_green(heading)
	var pending := model.changing_phase() and Traffic.same_phase(model.green_direction,heading)
	var arrow := Vector2(face.position.x+22,face.get_center().y)
	var hint: String = "Green now" if active else ("Changing" if pending else data.detail)
	paint.panel(face,Color("#d9f0d9") if active else (Color("#ffe2a8") if pending else Color("#eeeadd")),9)
	paint.phase_arrow(arrow,data.icon==0,Color("#087258") if active else INK)
	scaled_label(arrow+Vector2(19,-3),data.name,16,rect.size.x-46,INK)
	scaled_label(arrow+Vector2(19,14),hint,14,rect.size.x-46,MUTED,false,false)

func draw_item(rect: Rect2, data: Dictionary) -> void:
	var center := rect.get_center()
	var depth := motion.pressure(data.action)
	var focused: bool = not data.action.is_empty() and game.focus_action == data.action
	var tint := INK if not data.action.is_empty() else MUTED
	match data.style:
		"tab", "tab_selected":
			var active: bool = data.style == "tab_selected"
			if depth>0.4: paint.panel(rect.grow_individual(0,-6,0,-7),YELLOW if active else Color("#ffdd8b"),9)
			var offset := 0.0 if game.reduced_motion else roundf(depth*2)
			scaled_label(center+Vector2(0,5+offset),data.name,16,rect.size.x-3,INK if active else MUTED,true)
		"score":
			_result_banner(rect,data)
		"primary":
			var face := paint.keycap(rect.grow(-1),YELLOW,Color("#e08a23"),depth,6,true,game.reduced_motion)
			center = face.get_center()
			var pad := 10.0
			scaled_label(center+Vector2(0,7 if data.detail.is_empty() else -1),data.name,22,face.size.x-2*pad,INK,true)
			if not data.detail.is_empty():
				scaled_label(center+Vector2(0,18),data.detail,15,face.size.x-2*pad,INK,true,false)
		"map_tool":
			center = _button(rect.grow_individual(-1,-1,-1,-1),data.action).get_center()
			var tool_tint := DIVIDER if data.action.is_empty() else INK
			if data.action=="map_world":
				scaled_label(center+Vector2(0,5),data.name,16,rect.size.x-2,tool_tint,true)
			else:
				var step := int(data.name=="›")-int(data.name=="‹")
				if step==0:
					paint.draw_line(center-Vector2(8,0),center+Vector2(8,0),tool_tint,3,true)
					if data.name=="+": paint.draw_line(center-Vector2(0,8),center+Vector2(0,8),tool_tint,3,true)
				else:
					paint.draw_polyline(PackedVector2Array([center+Vector2(-4*step,-8),center+Vector2(4*step,0),center+Vector2(-4*step,8)]),tool_tint,3,true)
		"choice", "selected":
			var chosen: bool = data.style == "selected"
			var face := _button(rect,data.action,INK if chosen else Color("#fffefa"))
			center = face.get_center()
			if data.name in ["‹","›"]:
				paint.chevron(center,1 if data.name=="›" else -1,DIVIDER if data.action.is_empty() else INK,3)
			else:
				if chosen:
					var mark := Vector2(face.position.x+12,center.y)
					paint.draw_polyline(PackedVector2Array([mark+Vector2(-4,0),mark+Vector2(0,4),mark+Vector2(7,-5)]),StreetCanvas.MINT,2.5,true)
				scaled_label(center+Vector2(8 if chosen else 0,5),data.name,16,face.size.x-(25 if chosen else 7),PAPER if chosen else tint,true)
		"note":
			scaled_label(Vector2(rect.position.x,center.y+5),data.name,16,rect.size.x,MUTED,false,false)
		"medals", "week":
			var week: bool = data.style == "week"
			var names := ["Visit", "Local", "Gold", "Rush"]
			var left := rect.position.x + (94.0 if week else 0.0)
			var step: float = (rect.end.x - left) / data.earned.size()
			if week:
				scaled_label(Vector2(rect.position.x+4,center.y+5),"Last 7 days",14,88,INK)
			for i in range(data.earned.size()):
				var point := Vector2(left+(i+0.5)*step, center.y-(0 if week else 10))
				if not week:
					_postcard_icon(point,i,data.earned[i])
					scaled_label(point+Vector2(0,36),names[i],14,step-4,INK,true)
					continue
				var radius := 9.0
				var earned: bool = data.earned[i]
				paint.draw_circle(point+Vector2.DOWN*2,radius,INK if earned else DIVIDER)
				paint.draw_circle(point,radius,StreetCanvas.MINT if earned else Color("#e3e7de"))
				if i == 6: paint.draw_arc(point,radius+2,0,TAU,24,INK,1.8,true)
				if earned:
					paint.draw_polyline(PackedVector2Array([point+Vector2(-0.5,0)*radius,point+Vector2(-0.12,0.38)*radius,point+Vector2(0.55,-0.39)*radius]),INK,2.6,true)
				else:
					paint.draw_circle(point,2.2,MUTED)
		"stamp":
			var face := _button(rect,data.action)
			var earned: bool = game.records.book.stamps.has(str(data.icon))
			draw_stamp(Vector2(face.position.x+27,face.get_center().y),data.icon,earned)
			scaled_label(Vector2(face.position.x+55,face.get_center().y+6),data.name,18,face.size.x-133,INK)
			if earned and data.action.begins_with("level_"):
				var bits := int(game.records.book.medals.get(str(data.icon),0))
				for i in 3:
					var point := Vector2(face.end.x-61+20*i,face.get_center().y)
					var won := (bits & (1<<i)) != 0
					paint.draw_circle(point,8,INK if won else Color("#d7ded9"))
					paint.draw_circle(point,5,YELLOW if won else PAPER)
			else:
				scaled_label(Vector2(face.end.x-72,face.get_center().y+5),data.detail,14,67,MUTED)
		"stats", "drive", "breakdown":
			_stats(rect,data)
		"axis":
			_axis_hint(rect,data)
		"source":
			var face := _button(rect,data.action)
			var mid := face.get_center()
			scaled_label(mid+Vector2(0,-2),data.name,13,face.size.x-6,INK,true)
			scaled_label(mid+Vector2(0,12),data.detail,11,face.size.x-6,MUTED,true,false)
		"switch":
			var face := _button(rect,data.action,Color("#dcf3e0") if _switch_on(data.action) else Color("#fffefa"))
			var x := face.position.x+11
			var y := face.get_center().y
			scaled_label(Vector2(x,y-2),data.name,17,face.size.x-68,INK)
			scaled_label(Vector2(x,y+15),data.detail,14,face.size.x-68,MUTED,false,false)
			_toggle(face,data.action)
		"level", "special", "stack":
			var current: bool = data.style=="level" and data.icon==game.level
			var face := _button(rect,data.action,Color("#dcf3e0") if current else Color("#fffefa"))
			center = face.get_center()
			var x := face.position.x+10
			var right := face.end.x-9
			if data.icon>=0:
				if data.style=="level" and WorldTour.contains(data.icon):
					paint.tour_pin(Vector2(face.position.x+29,center.y),data.icon,game.records.has_clear(data.icon),current)
				elif data.style=="level":
					paint.landmark(Vector2(face.position.x+29,center.y), data.icon, game.records.has_clear(data.icon))
				else:
					paint.special_icon(Vector2(face.position.x+34,center.y), data.icon)
				x += 55 if data.style=="level" else 63
				right -= 18
				var mark := Vector2(face.end.x-18,center.y)
				if data.action.is_empty():
					paint.draw_arc(mark-Vector2(0,2),4,PI,TAU,12,MUTED,2,true)
					paint.panel(Rect2(mark-Vector2(6,2),Vector2(12,10)),MUTED,2)
				else:
					paint.chevron(mark,1,MUTED)
			if data.action=="conditions":
				paint.chevron(Vector2(face.end.x-14,center.y),1,MUTED)
				right -= 16
			if data.action in ["week","season","paint"]:
				var tint_band: Color = StreetCanvas.MINT if data.action=="week" else Book.COLORS[Book.season_index(game.browsed_date)]
				if data.action == "paint": tint_band = Book.COLORS[game.records.book.theme] if game.records.book.theme >= 0 else MUTED
				paint.panel(Rect2(face.position + Vector2(7,7),Vector2(5,face.size.y-14)),tint_band,2)
				x += 9
			var stack: bool = data.style=="stack"
			scaled_label(Vector2(x,center.y-2),data.name,16 if stack else 19,right-x,tint)
			scaled_label(Vector2(x,center.y+15 if stack else center.y+17),data.detail,14,right-x,MUTED,false,false)
		_:
			var face := _button(rect,data.action)
			var toggle: bool = data.action in ["sound","haptics"]
			var width := face.size.x - (53 if toggle else (31 if data.detail=="›" else 16))
			scaled_label(Vector2(face.position.x+9 if toggle or not data.detail.is_empty() else face.get_center().x,face.get_center().y+5),data.name,16,width,tint,not toggle and data.detail.is_empty())
			if toggle: _toggle(face,data.action)
			elif data.detail=="›": paint.chevron(Vector2(face.end.x-14,face.get_center().y),1,MUTED)
	if focused:
		paint.draw_rect(rect.grow(-2), Color("#2166ad"), false, 2)

func scaled_label(at: Vector2, value: String, font_size: int, max_width: float, tint: Color, centered: bool = false, heavy: bool = true) -> void:
	paint.fit_label(at, value, roundi(font_size * text_scale), max_width, tint, centered, heavy)
