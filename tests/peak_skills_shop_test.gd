extends SceneTree
## Tests only use a disposable XDG user-data directory and synthetic ad events.
var checks := 0
var failures := 0

func _init() -> void: call_deferred("_run")
func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: ", message)

func _mouse_button(point: Vector2, down: bool) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.pressed = down
	return event

func _mouse_motion(point: Vector2) -> InputEventMouseMotion:
	var event := InputEventMouseMotion.new()
	event.position = point
	return event

func _touch(at: Vector2, pressed: bool, index := 0) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = pressed
	Input.parse_input_event(event)
	await process_frame

func _touch_drag(at: Vector2, index := 0) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = at
	Input.parse_input_event(event)
	await process_frame

func _screen_center(node: Control) -> Vector2:
	return root.get_stretch_transform() * node.get_global_rect().get_center()

func _run() -> void:
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing Peak Skills test outside disposable user data")
		quit(1); return
	var gs = root.get_node("GameState")
	var ads = root.get_node("Ads")
	gs.sound_enabled = false
	gs.haptics_enabled = false
	var old := {"schema":4,"gems":73,"cash":1111,"current_level":12,"unlocked_level":16,
		"total_kills":42,"keys_collected":2,"key_levels_claimed":{"7":true},
		"sound_enabled":false,"haptics_enabled":false,"upgrades":{"health":2}}
	var f := FileAccess.open("user://apex_save_v3.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(old)); f.close()
	gs.load_game()
	check(gs.peak_skill_count("grenade") == 3 and gs.peak_skill_count("smoke") == 3, "old save receives exactly three of each")
	check(gs.cash == 1111 and gs.gems == 73 and gs.current_level == 12 and gs.keys_collected == 2 and gs.upgrades.health == 2, "migration preserves old balance, progress and keys")
	check(not gs.buy_peak_skill("unknown") and not gs.consume_peak_skill("unknown"), "invalid skill IDs never spend or create stock")
	check(gs.buy_peak_skill("grenade") and gs.cash == 1011 and gs.peak_skill_count("grenade") == 4, "grenade costs exactly 100 cash")
	check(gs.buy_peak_skill("smoke") and gs.cash == 936 and gs.peak_skill_count("smoke") == 4, "smoke costs exactly 75 cash")
	check(gs.consume_peak_skill("grenade") and gs.peak_skill_count("grenade") == 3, "throw consumes one saved grenade")
	gs.load_game()
	check(gs.peak_skill_count("grenade") == 3 and gs.peak_skill_count("smoke") == 4 and gs.cash == 936, "stock and cash survive reload")
	gs.cash = 0
	check(not gs.buy_peak_skill("grenade") and gs.peak_skill_count("grenade") == 3, "insufficient cash does not create a skill")
	gs.cash = 500
	var tmp_path := ProjectSettings.globalize_path("user://apex_save_v3.json.tmp")
	DirAccess.make_dir_absolute(tmp_path)
	check(not gs.buy_peak_skill("smoke") and gs.cash == 500 and gs.peak_skill_count("smoke") == 4, "failed purchase save rolls cash and stock back")
	check(not gs.consume_peak_skill("smoke") and gs.peak_skill_count("smoke") == 4, "failed throw save does not consume stock")
	DirAccess.remove_absolute(tmp_path)

	# Three displays per local calendar day, including a closed/no-reward ad.
	gs.key_ad_day = ""; gs.key_ad_views = 0; gs.locker_board = {}; gs.key_reserve = 0
	var first: Dictionary = gs.reserve_key_ad_view("2026-10-30")
	var second: Dictionary = gs.reserve_key_ad_view("2026-10-30")
	var third: Dictionary = gs.reserve_key_ad_view("2026-10-30")
	check(not first.is_empty() and not second.is_empty() and not third.is_empty(), "three local daily view tickets can be reserved")
	check(gs.key_ad_views_left("2026-10-30") == 0 and gs.reserve_key_ad_view("2026-10-30").is_empty(), "fourth view is blocked")
	check(not gs.refund_key_ad_view(first) and gs.key_ad_views == 3, "an old ticket cannot refund a newer view")
	check(gs.refund_key_ad_view(third) and gs.key_ad_views_left("2026-10-30") == 1, "failed show returns its latest view")
	third = gs.reserve_key_ad_view("2026-10-30")
	check(gs.key_ad_views_left("2026-10-31") == 3, "limit resets on next device-local day")
	gs.save_game(); gs.key_ad_views = 0; gs.load_game()
	check(gs.key_ad_views_left("2026-10-30") == 0, "daily cap survives restart")

	# Only an earned callback credits the key, once. Closing alone never pays.
	gs.locker_board = {}; gs.keys_collected = 0; gs.key_reserve = 0
	gs.key_ad_day = ""; gs.key_ad_views = 0
	var ticket: Dictionary = gs.reserve_key_ad_view()
	ads._session = 17; ads._view_ticket = ticket; ads._reward_seen = false; ads._showing = true; ads.pending_credit = false; ads._pending_credits = 0
	ads._reward_sessions = {17:{"earned":false,"failed":false,"closed":false,"ad":null}}
	ads._on_dismissed(17)
	check(gs.keys_collected == 0 and not ads.pending_credit, "dismissal without the earned callback awards no key")
	ads._finish_session(17)
	ads._session = 18
	ads._on_earned_reward(16, RewardedItem.new(1,"key"))
	check(gs.keys_collected == 0, "unknown callback cannot grant a key")
	ads._on_earned_reward(17, RewardedItem.new(99,"any"))
	check(gs.keys_collected == 1, "a late earned callback gives exactly one key, even after the next session starts")
	ads._on_earned_reward(17, RewardedItem.new(1,"key"))
	check(gs.keys_collected == 1, "duplicate callback never credits twice")
	# A failed disk write never loses the in-memory retry or mutates balance.
	ads._reward_sessions[18] = {"earned":false,"failed":false,"closed":false,"ad":null}
	DirAccess.make_dir_absolute(tmp_path)
	ads._on_earned_reward(18, RewardedItem.new(1,"key"))
	check(ads.pending_credit and ads._pending_credits == 1 and gs.keys_collected == 1, "failed reward save stays pending and rolls back")
	ads._on_earned_reward(18, RewardedItem.new(1,"key"))
	check(ads._pending_credits == 1, "duplicate failed callback does not queue an extra reward")
	DirAccess.remove_absolute(tmp_path)
	ads._retry_credit()
	check(not ads.pending_credit and gs.keys_collected == 2, "retry saves exactly one pending reward")
	var failed_ticket: Dictionary = gs.reserve_key_ad_view()
	ads._session = 19; ads._view_ticket = failed_ticket; ads._reward_seen = false; ads._showing = true
	ads._reward_sessions[19] = {"earned":false,"failed":false,"closed":false,"ad":null}
	var before_failed_view: int = gs.key_ad_views
	ads._on_show_failed(19,null)
	check(gs.key_ad_views == before_failed_view-1, "failed-to-show callback refunds its reserved view")
	ads._on_earned_reward(19,RewardedItem.new(1,"key"))
	check(gs.keys_collected == 2, "a callback after failed-to-show cannot create an unearned key")

	# Extra ad keys are never dropped when the existing 3-key board is pending.
	gs.locker_board = {}; gs.keys_collected = 2; gs.key_reserve = 0
	check(gs.credit_rewarded_key() and gs.locker_pending() and gs.keys_collected == 0, "third earned key creates a normal pending board")
	var original_board: Dictionary = gs.locker_board.duplicate(true)
	check(gs.credit_rewarded_key() and gs.credit_rewarded_key() and gs.credit_rewarded_key() and gs.key_reserve == 3, "three extra keys queue safely behind that board")
	gs.load_game()
	check(gs.key_reserve == 3 and gs.locker_board == original_board, "pending board and queued keys survive reload without reroll")
	gs.locker_board.eligible = true
	gs.locker_board.opened = [{"index":0,"kind":"diamonds","amount":1},{"index":1,"kind":"diamonds","amount":1},{"index":2,"kind":"diamonds","amount":1}]
	check(gs.finish_locker_board() and gs.locker_pending() and gs.key_reserve == 0 and not gs.locker_ready(), "queued three create the next board with the original win gate")
	gs.locker_board = {}; gs.keys_collected = 0; gs.key_reserve = 0; gs.key_levels_claimed = {}
	gs.current_level = 1; gs.pending_bonus_level = 0; gs.cash = 1000
	gs.key_ad_day = ""; gs.key_ad_views = 0; gs.save_game()

	# Every resource plus and the Shop card lead to a separate non-weapon shop.
	root.size = Vector2i(360,640)
	var home = load("res://scenes/home/home.tscn").instantiate()
	root.add_child(home); current_scene = home
	await process_frame; await process_frame
	for id in ["CashButton", "DiamondsButton", "KeysButton", "ShopButton"]:
		var button = home.find_child(id,true,false)
		check(button != null, id + " exists")
		if button == null: continue
		button.pressed.emit(); await process_frame
		check(home.find_child("WatchKeyAdButton",true,false) != null and home.find_child("TwentyWeaponGrid",true,false) == null, id + " opens the reward shop, not weapons")
		home._close_overlay(); await process_frame
	home._open_knives(); await process_frame
	check(home.find_child("PeakSkillsHeading",true,false) != null, "Peak Skills appears in Knives")
	var grid = home.find_child("TwentyWeaponGrid",true,false)
	check(grid != null and grid.get_child_count() == 20, "all 20 weapon choices remain in Knives")
	check(home.find_child("BuyGrenade",true,false) != null and home.find_child("BuySmoke",true,false) != null, "both replacement controls are present")
	var stock_before: int = gs.peak_skill_count("grenade")
	home.find_child("BuyGrenade",true,false).pressed.emit(); await process_frame
	check(gs.peak_skill_count("grenade") == stock_before + 1 and gs.cash == 900, "Knives button purchases one grenade once")
	home._open_settings(); await process_frame
	check(home.find_child("BuildIdentity",true,false) == null, "Settings has no build text")
	var settings_buttons := []
	for button in home.overlay.find_children("*","Button",true,false): settings_buttons.append((button as Button).text)
	check(not settings_buttons.has("Select Level") and settings_buttons.has("Privacy Policy"), "level select removed; privacy policy remains")
	home.queue_free(); await process_frame

	# Exercise an actual level, selection, screen-to-world drag and release.
	gs.cash = 1000; gs.current_level = 1; gs.locker_board = {}; gs.peak_stock = {"grenade":3,"smoke":3}; gs.save_game()
	var lv = load("res://scenes/level/level.tscn").instantiate()
	root.add_child(lv); current_scene = lv; lv.set_physics_process(false)
	await process_frame; await process_frame
	check(is_instance_valid(lv.peak_control) and is_instance_valid(lv.peak_visual), "level creates skill button and top-world visual layer")
	check(lv.peak_visual.z_index > lv.map_grass.z_index, "red marker is rendered above the map and grass")
	for safe: Rect2 in [Rect2(0,0,720,1280),Rect2(14,40,690,1180),Rect2(8,9,900,500),Rect2(0,0,160,240)]:
		lv._layout_hud_for_rect(safe)
		var actual := Rect2(lv.peak_control.position,lv.peak_control.size*lv.peak_control.scale)
		check(safe.grow(0.5).encloses(actual), "Peak Skills control stays inside safe rect %s" % safe)
	lv._layout_hud()
	var target: Vector2 = lv.player_pos
	for cell in lv.region_by_cell:
		var p: Vector2 = lv._cell_center(cell.x,cell.y)
		if p.distance_to(lv.player_pos) > 32.0 and p.distance_to(lv.player_pos) < 90.0 and lv._peak_target_valid(p):
			target = p; break
	check(target != lv.player_pos, "found a valid nearby target in the real map")
	# Go through Godot's actual GUI/input routing at a half-size viewport.
	var main_at := _screen_center(lv.peak_control.main_button)
	await _touch(main_at,true); await _touch(main_at,false)
	check(lv.peak_control.menu_open and lv.peak_armed.is_empty(), "tap on Peak button opens choices without moving or throwing")
	var smoke_at := _screen_center(lv.peak_control.smoke_button)
	await _touch(smoke_at,true); await _touch(smoke_at,false)
	check(lv.peak_armed == "smoke", "touching smoke choice actually arms it")
	lv._cancel_peak_aim()
	main_at = _screen_center(lv.peak_control.main_button)
	await _touch(main_at,true)
	var grenade_at := _screen_center(lv.peak_control.grenade_button)
	await _touch_drag(grenade_at); await _touch(grenade_at,false)
	check(lv.peak_armed == "grenade" and lv.peak_aim_help.visible, "hold-and-slide selects grenade in scaled viewport")
	var to_screen: Transform2D = root.get_stretch_transform() * lv.get_global_transform_with_canvas()
	var screen_a: Vector2 = to_screen * lv.player_pos
	var screen_b: Vector2 = to_screen * target
	await _touch(screen_a,true); await _touch_drag(screen_b); await _touch(screen_b,false)
	check(lv.peak_armed.is_empty() and lv.peak_flights.size() == 1 and gs.peak_skill_count("grenade") == 2, "drag and release consumes one grenade and launches once")
	var victim: Dictionary = lv.guards[0]
	victim.pos = target; victim.rig.position = target
	lv._update_peak_skills(0.5)
	check(not victim.alive and lv.kills == 1, "grenade blast eliminates an exposed guard through existing loot flow")
	gs.load_game()
	check(gs.peak_skill_count("grenade") == 2, "grenade consumption persists across level reload")
	lv.peak_control._choose("smoke")
	await _touch(screen_a,true); await _touch_drag(screen_b); await _touch(screen_b,false)
	check(gs.peak_skill_count("smoke") == 2 and lv.peak_flights.size() == 1, "smoke uses the same drag-and-release control")
	lv._update_peak_skills(0.5)
	check(lv.peak_smoke.size() == 1 and lv._peak_in_smoke(target), "smoke appears at target")
	var draw_state := {"count":0}
	lv.peak_visual.draw.connect(func(): draw_state.count += 1)
	await process_frame; await process_frame
	var prior_draws: int = draw_state.count
	check(prior_draws > 0, "smoke visual is actually drawn")
	check(lv._peak_smoke_blocks(target + Vector2(-150,0),target + Vector2(150,0)), "smoke blocks sight through the cloud")
	check(not lv._peak_smoke_blocks(target + Vector2(-150,150),target + Vector2(150,150)), "smoke does not block unrelated sight lines")
	lv.blocking_rects.clear(); lv.grass_rects.clear(); lv.player_pos = target
	var smoke_guard: Dictionary = lv.guards[1]
	smoke_guard.pos = target + Vector2(130,0); smoke_guard.rig.position = smoke_guard.pos
	smoke_guard.face = PI; smoke_guard.state = lv.GState.PATROL; smoke_guard.sees_player = false
	lv._update_guards(0.0)
	check(not smoke_guard.sees_player and not lv._fire(smoke_guard), "smoke blocks guard sight and firing at a distance")
	smoke_guard.pos = target + Vector2(5,0); smoke_guard.rig.position = smoke_guard.pos
	lv._update_guards(0.0)
	check(lv._guard_touches_player(smoke_guard) and smoke_guard.sees_player and lv._fire(smoke_guard), "body contact still exposes and permits firing inside smoke")
	lv._update_peak_skills(6.1)
	check(lv.peak_smoke.is_empty() and not lv._peak_in_smoke(target), "smoke expires after six seconds")
	await process_frame; await process_frame
	check(draw_state.count > prior_draws, "expiring the final cloud redraws and clears the retained visual")
	lv.blocking_rects.clear()
	var protected_guard: Dictionary = lv.guards[1]
	protected_guard.pos = target + Vector2(70,0); protected_guard.rig.position = protected_guard.pos
	lv.blocking_rects.append(Rect2(target + Vector2(30,-30),Vector2(12,60)))
	lv._peak_land("grenade",target)
	check(protected_guard.alive, "solid cover blocks grenade blast damage")
	lv.blocking_rects.clear()
	lv._peak_land("grenade",target)
	check(not protected_guard.alive, "the same exposed guard is hit without cover")
	lv.peak_control._choose("smoke")
	var logical_a: Vector2 = lv.get_global_transform_with_canvas() * lv.player_pos
	lv._unhandled_input(_mouse_button(logical_a,true)); lv._unhandled_input(_mouse_button(logical_a,false))
	check(lv.peak_armed == "smoke" and gs.peak_skill_count("smoke") == 2, "tap without dragging never throws")
	var invalid_at: Vector2 = lv.get_global_transform_with_canvas() * (lv.ORIGIN - Vector2(200,200))
	lv._unhandled_input(_mouse_button(logical_a,true)); lv._unhandled_input(_mouse_motion(invalid_at)); lv._unhandled_input(_mouse_button(invalid_at,false))
	check(lv.peak_armed == "smoke" and gs.peak_skill_count("smoke") == 2, "invalid floor target never consumes stock")
	lv._pause()
	check(lv.peak_armed.is_empty() and not lv.peak_aim_help.visible and gs.peak_skill_count("smoke") == 2, "pause cancels aiming without consuming a skill")
	lv.queue_free(); await process_frame
	print("PEAK SKILLS / SHOP / AD POLICY: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
