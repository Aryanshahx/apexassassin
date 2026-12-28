extends SceneTree
## Repeated real level -> saved collect -> Home -> next level transitions.
## Runs only in disposable user data; no network or live ads are used.
var checks := 0
var failures := 0
func _init() -> void: call_deferred("_run")
func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: ", message)
func frames() -> void:
	await process_frame; await process_frame; await process_frame
func _run() -> void:
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing transition test outside disposable data"); quit(1); return
	var gs = root.get_node("GameState")
	gs.sound_enabled = false; gs.haptics_enabled = false
	gs.cash = 1000; gs.current_level = 1; gs.unlocked_level = 1
	gs.pending_victory15 = {}; gs.pending_bonus_level = 0; gs.active_bonus_level = 0
	gs.keys_collected = 0; gs.locker_board = {}; gs.selected_assassin = "ronin"; gs.save_game()
	gs.start_level(1); await frames()
	var shared_depot: Texture2D = gs.depot_textures()["blue_cap_a"]
	var node_counts := []
	var transitions_usec := []
	for number in range(1, 10):
		var level = current_scene
		check(level != null and int(level.data.id) == number, "level %d loads from home" % number)
		check(level.map_backplate != null and level.map_backplate.show_behind_parent and level.map_cover != null, "level %d uses retained floor and cover layers" % number)
		check(gs.depot_textures()["blue_cap_a"] == shared_depot and gs._level_catalog.size() == 100, "level %d reuses art and parsed level data" % number)
		if number == 1:
			await process_frame
			var floor_draws: int = level.map_backplate.draw_count
			var cover_draws: int = level.map_cover.draw_count
			for frame in range(6): await process_frame
			check(floor_draws > 0 and cover_draws > 0 and level.map_backplate.draw_count == floor_draws and level.map_cover.draw_count == cover_draws, "static floor and cover do not redraw every frame")
		level.set_physics_process(false)
		var previous_id: int = level.get_instance_id()
		var cash_before: int = gs.cash
		level.kills = level.total; level._win()
		check(gs.current_level == number and gs.cash == cash_before and not gs.pending_victory15.is_empty(), "level %d journals without paying before collection" % number)
		level._show_win15()
		var result = level.overlay
		result.set_process(false); result._make_interactive(); result._on_collect_normal()
		check(gs.current_level == number + 1 and gs.cash == cash_before + 50 + number * 5, "level %d collection saves its exact bonus and next level" % number)
		var started := Time.get_ticks_usec()
		result._advance(1.2); await frames()
		check(instance_from_id(previous_id) == null and current_scene != null and current_scene.scene_file_path == "res://scenes/home/home.tscn", "level %d is freed and returns home after collection" % number)
		if number < 9:
			gs.start_level(number + 1); await frames()
		transitions_usec.append(Time.get_ticks_usec() - started)
		node_counts.append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	check(node_counts.max() < 250, "scene nodes do not accumulate over repeated transitions")
	print("TRANSITIONS node_counts=", node_counts, " transition_usec=", transitions_usec)
	print("TRANSITION %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
