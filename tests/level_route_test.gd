extends SceneTree
## Campaign access, old save conversion, and direct-route navigation.
var game: Node3D
var checks := 0
var failures := 0
var save_path := "user://gridlock-route-test-%d.cfg" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)

func tap(at: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = true
	game._input(event)
	event.pressed = false
	game._input(event)

func up_swipe() -> void:
	var origin := Vector2(65, game.hud.size.y * 0.65)
	var event := InputEventScreenTouch.new()
	event.position = origin
	event.pressed = true
	game._input(event)
	var drag := InputEventScreenDrag.new()
	drag.position = origin + Vector2.UP * 40
	game._input(drag)
	event.position = drag.position
	event.pressed = false
	game._input(event)

func finish_current() -> void:
	game.model.started = true
	game.model.cleared = game.model.goal()
	game.model.score = game.model.cleared * 10
	game._physics_process(Traffic.DT)

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.direct_run = true
	game.save_path = save_path
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	game.window_active = true
	game.sound_enabled = false
	game.haptics_enabled = false
	game.reduced_motion = true
	var initial := LevelRoute.initial_access()
	check(game.available_levels == initial, "Fresh profile has both entry points and eight open routes")
	check(game.today_drive("2026-12-22").is_empty(), "Daily stays locked until Park Avenue is open")
	for page in range(LevelRoute.CHAPTERS.size()):
		for board in LevelRoute.page_levels(page):
			check(LevelRoute.page_of(board) == page and LevelRoute.LESSONS.has(board), "Every board has a chapter and lesson")
			game.level = board
			check(game.next_destination() < 0 or game.level_available(game.next_destination()), "Every shortcut points to an available next neighborhood")
	game.level = 0
	game._reset("test", 1725)
	game._suspend()
	tap(game.hud.action_rect("leave_daily" if not game.daily_date.is_empty() else "neighborhoods").get_center())
	while game.menu_page < LevelRoute.page_of(Traffic.INCIDENT):
		tap(game.hud.action_rect("page_%d" % (game.menu_page + 1)).get_center())
	tap(game.hud.action_rect("level_%d" % Traffic.INCIDENT).get_center())
	tap(game.hud.action_rect("play_level").get_center())
	check(game.level == Traffic.INCIDENT and not game.suspended, "Jump to the last open route through the picker")
	finish_current()
	check(game.records.has_clear(Traffic.INCIDENT) and game.next_destination() == 0, "A locked next board sends the player to an available prerequisite")
	check(not game.level_available(5) and game.available_levels == initial, "An open route clear does not unlock a later City board")
	up_swipe()
	check(game.level == 0 and game.model.commands.size() == 1, "A single swipe follows the available prerequisite")
	finish_current()
	check(game.level_available(1) and not game.level_available(2), "Market clear opens Park Avenue only")
	up_swipe()
	finish_current()
	check(game.level_available(2) and game.next_destination() == 8, "Park Avenue unlocks Bakery and continues to Old Town")
	up_swipe()
	finish_current()
	check(game.level_available(9) and not game.level_available(10), "Old Town opens Garden Bend within its own track")
	up_swipe()
	finish_current()
	check(game.level_available(10) and game.next_destination() == Traffic.MAPLE, "Garden Bend opens Crescent Circle and continues to Maple Street")
	# Old counters were numeric ranges. Test every pair, including profiles
	# with no clear-stamp history and a selected board in each original track.
	for city in range(Traffic.ORIGINAL_LEVEL_COUNT):
		for side in range(Traffic.ORIGINAL_LEVEL_COUNT, Traffic.CLASSIC_LEVEL_COUNT):
			var config := ConfigFile.new()
			config.set_value("player", "unlocked_level", city)
			config.set_value("player", "unlocked_new_level", side)
			var selected := city if side % 2 == 0 else side
			config.set_value("player", "selected_level", selected)
			for flow in [false, true]:
				for difficulty in range(3):
					var key: String = (game.FLOW_BEST_KEYS if flow else game.BEST_KEYS)[difficulty]
					var bests: Array[int] = []
					for board in range(Traffic.LEVEL_COUNT):
						bests.append(board + difficulty + (20 if flow else 0))
					config.set_value("player", key, bests)
			config.set_value("settings", "sound", false)
			config.set_value("settings", "difficulty", 2)
			config.set_value("settings", "continuous_flow", false)
			config.save(save_path)
			game._load()
			var expected := initial.duplicate()
			for board in range(1, city + 1):
				expected.append(board)
			for board in range(9, side + 1):
				expected.append(board)
			expected.sort()
			check(game.available_levels == expected and game.level == selected, "Legacy unlock boundaries and selection survive conversion")
			check(game.records.clears.is_empty(), "Availability does not invent clear stamps")
			game._save()
			game._load()
			check(game.available_levels == expected and game.level == selected, "Migration is idempotent")
			check(not game.sound_enabled and game.difficulty == 2 and not game.continuous_flow, "Preferences survive migration")
			for flow in [false, true]:
				for difficulty in range(3):
					var key: String = (game.FLOW_BEST_KEYS if flow else game.BEST_KEYS)[difficulty]
					check(game._bests_for(difficulty, flow) == config.get_value("player", key), "Each score array stays indexed by board ID")
	# A mixture of old score-only progress, observed clears and daily records.
	var legacy := ConfigFile.new()
	legacy.set_value("player", "unlocked_level", 3)
	legacy.set_value("player", "selected_level", 3)
	legacy.set_value("player", "level_bests", [120, 220, 350, 1000])
	legacy.set_value("drives", "clears", {"5": true})
	legacy.set_value("drives", "nonstop_bests", {"2/0/1": 12})
	var day := {"version": 1, "level": 2, "seed": 1725, "flow_score": 350, "flow_clear": true, "flow_nonstop": 12}
	legacy.set_value("drives", "days", {"2026-12-22": day})
	legacy.save(save_path)
	game._load()
	check(game.level == 3 and game.level_available(4) and game.level_available(5) and game.level_available(7), "Old Downtown score preserves Harbor and earns its new endless successor")
	check(game.records.clears == {"5": true} and game.records.nonstop_best(2, 0, true) == 12, "Existing clear and mastery records survive")
	check(game.records.best(3, 0, false) == 0 and game.records.daily_best("2026-12-22", true) == 0 and game.records.classic_daily_best("2026-12-22", true) == 350, "Classic scores remain archived and new records begin empty")
	check(game.today_drive("2026-12-22") == day, "Previously scheduled daily stays pinned to its board, seed and records")
	game._save()
	game._load()
	check(game.today_drive("2026-12-22") == day and game.records.stamp_count() == 1, "Daily record survives the second load")
	print("Level route: %d checks, %d failures" % [checks, failures])
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	quit(1 if failures else 0)
