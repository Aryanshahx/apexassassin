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

func _touch_cancel(at: Vector2, index: int) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index; event.position = at; event.pressed = false; event.canceled = true
	Input.parse_input_event(event)
	await process_frame

func _mouse_event(event: InputEvent) -> void:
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
	check(gs.finish_locker_board() and gs.locker_pending() and gs.key_reserve == 0 and gs.locker_ready(), "three banked ad keys create the next board ready after the current locker")
	gs.locker_board = {}; gs.keys_collected = 0; gs.key_reserve = 0; gs.key_levels_claimed = {}
	gs.current_level = 1; gs.pending_bonus_level = 0; gs.cash = 1000
	gs.key_ad_day = ""; gs.key_ad_views = 0; gs.save_game()

	# Exercise the real conversion helper without an Android device. These are
	# synthetic values, not evidence of a live UMP callback or ad request.
	# Godot's Android Java bridge can expose Java boolean as an integer 0/1.
	var permission_cases: Array[Dictionary] = [
		{"label":"bool false", "value":false, "exception":false, "allowed":false, "diagnostic":"returned false"},
		{"label":"bool true", "value":true, "exception":false, "allowed":true, "diagnostic":""},
		{"label":"integer zero", "value":0, "exception":false, "allowed":false, "diagnostic":"returned false"},
		{"label":"integer one", "value":1, "exception":false, "allowed":true, "diagnostic":""},
		{"label":"negative integer", "value":-1, "exception":false, "allowed":false, "diagnostic":"unexpected int"},
		{"label":"integer two", "value":2, "exception":false, "allowed":false, "diagnostic":"unexpected int"},
		{"label":"integer 255", "value":255, "exception":false, "allowed":false, "diagnostic":"unexpected int"},
		{"label":"null", "value":null, "exception":false, "allowed":false, "diagnostic":"unexpected"},
		{"label":"float one", "value":1.0, "exception":false, "allowed":false, "diagnostic":"unexpected"},
		{"label":"string one", "value":"1", "exception":false, "allowed":false, "diagnostic":"unexpected"},
		{"label":"string true", "value":"true", "exception":false, "allowed":false, "diagnostic":"unexpected"},
		{"label":"array", "value":[1], "exception":false, "allowed":false, "diagnostic":"unexpected"},
		{"label":"dictionary", "value":{"allowed":true}, "exception":false, "allowed":false, "diagnostic":"unexpected"},
		{"label":"exception with boolean true", "value":true, "exception":true, "allowed":false, "diagnostic":"Java exception"},
		{"label":"exception with integer one", "value":1, "exception":true, "allowed":false, "diagnostic":"Java exception"},
		{"label":"exception with zero", "value":0, "exception":true, "allowed":false, "diagnostic":"Java exception"},
	]
	for spec in permission_cases:
		ads.privacy_bridge_diagnostic = "stale diagnostic"
		var permitted: bool = ads._interpret_ump_permission(spec.value, spec.exception)
		check(permitted == spec.allowed, "UMP conversion: " + spec.label)
		if spec.allowed:
			check(ads.privacy_bridge_diagnostic.is_empty(), "allowed UMP conversion clears old diagnostic: " + spec.label)
		else:
			check(ads.privacy_bridge_diagnostic.contains(spec.diagnostic), "denied UMP conversion explains: " + spec.label)

	# An update error remains blocked unless the *actual* UMP result is true.
	# FakeAds stands in for that result; these are not real Android ad requests.
	var fake = load("res://tests/fake_peak_ads.gd").new()
	fake._sdk_ready = true; fake._consent_busy = true; fake.allowed = false
	fake._consent_update_failed(FormError.new(2, "Synthetic network failure"))
	check(not fake._consent_busy and fake._consent_retry_needed and fake.load_calls == 0, "failed update with false UMP permission cannot request ads")
	check(fake.privacy_diagnostic_text().contains("code 2") and fake.privacy_diagnostic_text().contains("Synthetic network failure") and fake.privacy_diagnostic_text().contains("returned false"), "UMP code, message and failed check remain available")
	check(gs.key_ad_views_left() == 3, "privacy failure spends no ad view")
	fake.request_key_ad()
	check(fake.refresh_calls == 1 and fake.load_calls == 0, "retry refreshes privacy even when SDK was already initialized")
	fake.allowed = true
	fake._consent_update_failed(FormError.new(1, "Synthetic prior-state test"))
	check(fake.load_calls == 1 and fake.privacy_diagnostic_text().contains("code 1"), "fallback proceeds only when UMP explicitly allows and keeps diagnostic")
	fake._changed("Ready")
	check(fake.privacy_diagnostic_text().contains("prior-state test"), "later status updates do not erase diagnostic")
	fake.states.assign([true, false]); fake.load_calls = 0
	fake._consent_form_failed(FormError.new(3, "Synthetic form failure"))
	check(fake.load_calls == 0 and fake._consent_retry_needed, "permission is rechecked before fallback loads if state changes")
	fake._sdk_ready = false; fake._sdk_initializing = true; fake.allowed = true; fake.states.clear()
	var notifications := {"count":0}
	fake.changed.connect(func(): notifications.count += 1)
	fake._consent_update_failed(FormError.new(4, "Synthetic in-flight error"))
	check(notifications.count > 0 and fake.privacy_diagnostic_text().contains("code 4"), "diagnostic reaches the UI even while SDK initialization is busy")

	# Synthetic end-to-end privacy fallback using the actual conversion helper.
	fake.use_bridge_result = true; fake._sdk_ready = true; fake._sdk_initializing = false
	fake.load_calls = 0; fake.bridge_value = 0; fake.bridge_exception = false
	fake._consent_update_failed(FormError.new(3, "Synthetic missing message"))
	check(fake.load_calls == 0 and fake.privacy_bridge_diagnostic.contains("returned false"), "integer zero cannot load an ad after a privacy error")
	fake.bridge_value = 1; fake.bridge_exception = true
	fake._consent_update_failed(FormError.new(3, "Synthetic missing message"))
	check(fake.load_calls == 0 and fake.privacy_bridge_diagnostic.contains("Java exception"), "Java exception overrides even a true-looking integer")
	fake.bridge_exception = false
	fake._consent_update_failed(FormError.new(3, "Synthetic prior state"))
	check(fake.load_calls == 1 and fake.privacy_diagnostic.contains("prior state"), "integer one permits Google's prior-state path and retains error detail")
	check(gs.key_ad_views_left() == 3, "bridge checks never spend the daily ad allowance")
	fake.free()
	check(not ads._ump_can_request_ads(), "actual non-Android bridge fails closed")
	ads.privacy_bridge_diagnostic = ""
	ads.privacy_diagnostic = "UMP test diagnostic visible in shop"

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
	home._open_shop(); await process_frame
	check(home.find_child("KeyAdStatus",true,false).text.contains("UMP test diagnostic visible in shop"), "privacy diagnostics are visible in the shop")
	ads.privacy_diagnostic = ""
	home._close_overlay(); await process_frame
	home._open_knives(); await process_frame
	check(home.find_child("PeakSkillsHeading",true,false) != null, "Peak Skills appears in Knives")
	var grid = home.find_child("TwentyWeaponGrid",true,false)
	check(grid != null and grid.get_child_count() == 25, "all 25 weapon choices remain in Knives")
	check(home.find_child("BuyGrenade",true,false) != null and home.find_child("BuySmoke",true,false) != null, "both replacement controls are present")
	var stock_before: int = gs.peak_skill_count("grenade")
	home.find_child("BuyGrenade",true,false).pressed.emit(); await process_frame
	var skill_confirmation = home.find_child("SkillPurchaseConfirmation", true, false)
	check(skill_confirmation == null and gs.peak_skill_count("grenade") == stock_before + 1 and gs.cash == 900, "Knives button buys one grenade without a confirmation")
	await process_frame
	check(gs.peak_skill_count("grenade") == stock_before + 1 and gs.cash == 900, "the immediate grenade purchase remains exactly one")
	home._open_settings(); await process_frame
	check(home.find_child("BuildIdentity",true,false) == null, "Settings has no build text")
	var settings_buttons := []
	for button in home.overlay.find_children("*","Button",true,false): settings_buttons.append((button as Button).text)
	check(not settings_buttons.has("Select Level") and home.find_child("PrivacyPolicyButton",true,false) != null, "level select removed; privacy policy remains")
	home.queue_free(); await process_frame

	# Exercise an actual level and real input routing in a half-size viewport.
	gs.cash = 1000; gs.current_level = 1; gs.locker_board = {}; gs.peak_stock = {"grenade":3,"smoke":3}; gs.peak_capacity_level = {"grenade":3,"smoke":3}; gs.save_game()
	var sfx = root.get_node("Sfx")
	check(FileAccess.get_sha256("res://assets/audio/peak_grenade.mp3") == "b889bb70dd23775a129e5ed8b6fb104c4674b781f58ea89594aac4d7416aad79", "grenade recording is byte-identical to Drive original")
	check(FileAccess.get_sha256("res://assets/audio/peak_smoke.mp3") == "e1ddd59ef5e07bb4839de931fd3b9a8ea9fa535d7a93a39f1fddc595f2a93c11", "smoke recording is byte-identical to Drive original")
	check(sfx.streams.get("peak_grenade") is AudioStreamMP3 and sfx.streams.get("peak_smoke") is AudioStreamMP3, "both supplied recordings import as MP3 streams")
	var lv = load("res://scenes/level/level.tscn").instantiate()
	root.add_child(lv); current_scene = lv; lv.set_physics_process(false)
	await process_frame; await process_frame
	check(is_instance_valid(lv.peak_control) and is_instance_valid(lv.peak_visual), "level creates skill control and world visual layer")
	check(lv.peak_visual.z_index > lv.map_grass.z_index, "skill effects render over map and grass")
	var main_style = lv.peak_control.main_button.get_theme_stylebox("normal")
	check(main_style is StyleBoxEmpty and lv.peak_control.main_logo.texture.resource_path.ends_with("peak_burst.png"), "Peak Skills uses its own button silhouette without an extra backplate")
	check(not lv.peak_control._inside_circle(lv.peak_control.main_button,lv.peak_control.main_button.position), "outside corner of square is not a circular hit target")
	check(lv.peak_control.grenade_button.get_node("ChoiceIcon").size == Vector2(56,56) and lv.peak_control.smoke_button.get_node("ChoiceIcon").size == Vector2(56,56), "choice icons fit inside their circular controls")
	for safe: Rect2 in [Rect2(0,0,720,1280),Rect2(14,40,690,1180),Rect2(8,9,900,500),Rect2(0,0,160,240)]:
		lv._layout_hud_for_rect(safe)
		var actual := Rect2(lv.peak_control.position,lv.peak_control.size*lv.peak_control.scale)
		check(safe.grow(0.5).encloses(actual), "Peak Skills control stays inside safe rect %s" % safe)
	lv._layout_hud()
	check(lv.guards.size() >= 2, "test level contains at least two enemies")
	for i in range(lv.guards.size()):
		lv.guards[i].pos = lv.player_pos + Vector2(700 + 45 * i, 0)
		lv.guards[i].rig.position = lv.guards[i].pos
	var distant: Dictionary = lv.guards[0]
	var nearest: Dictionary = lv.guards[1]
	distant.pos = lv.player_pos + Vector2(180,0); distant.rig.position = distant.pos
	nearest.pos = lv.player_pos + Vector2(70,0); nearest.rig.position = nearest.pos
	var target: Vector2 = nearest.pos
	lv.blocking_rects.clear()
	lv.blocking_rects.append(Rect2(lv.player_pos + Vector2(30,-20),Vector2(10,40)))
	check(lv._nearest_peak_enemy() == 1, "nearest living enemy is selected even when cover is between player and enemy")
	nearest.alive = false
	check(lv._nearest_peak_enemy() == 0, "dead enemies are excluded from nearest selection")
	nearest.alive = true

	var main_at := _screen_center(lv.peak_control.main_button)
	var grenade_at := _screen_center(lv.peak_control.grenade_button)
	var smoke_at := _screen_center(lv.peak_control.smoke_button)
	await _touch(main_at,true); await _touch(main_at,false)
	check(not lv.peak_control.menu_open and gs.peak_skill_count("grenade") == 3 and lv.peak_flights.is_empty(), "tap and release on centre cancels without spending")
	# It is one continuous gesture: there is no intermediate armed/map-aim phase.
	gs.sound_enabled = true
	for p in sfx.players: p.stop()
	await _touch(main_at,true)
	check(lv.peak_control.menu_open and not lv.dragging and lv.player_path.is_empty(), "holding round button opens choices without steering")
	check(lv.peak_control.grenade_button.get_node("ChoiceLabel").text == "GRENADE x3" and lv.peak_control.smoke_button.get_node("ChoiceLabel").text == "SMOKE x3", "round choices show readable inventory counts")
	await _touch_drag(grenade_at)
	check(lv.peak_control.selected == "grenade" and gs.peak_skill_count("grenade") == 3 and lv.peak_flights.is_empty(), "slide highlights grenade without using it before release")
	await _touch(grenade_at,false)
	check(not lv.peak_control.menu_open and gs.peak_skill_count("grenade") == 2 and lv.peak_flights.size() == 1, "same hold releases exactly one grenade immediately")
	check(Vector2(lv.peak_flights[0].to).is_equal_approx(target), "grenade automatically travels toward nearest enemy's release-time position")
	lv.blocking_rects.clear()
	lv._update_peak_skills(0.43)
	check(nearest.alive and lv.peak_flights.size() == 1 and lv.peak_explosions.is_empty(), "slower grenade remains in flight beyond the former 0.42 seconds")
	lv._update_peak_skills(0.48)
	check(not nearest.alive and lv.kills == 1 and lv.peak_flights.is_empty(), "grenade lands after 0.90 seconds and eliminates exposed enemy through normal kill flow")
	check(lv.peak_explosions.size() == 1, "grenade produces a timed detailed blast visual")
	var grenade_played := false
	for p in sfx.players:
		if p.stream == sfx.streams.get("peak_grenade"): grenade_played = true
	check(grenade_played, "landing plays the supplied grenade stream")
	gs.load_game()
	check(gs.peak_skill_count("grenade") == 2, "grenade consumption survives a reload")

	var smoke_pos: Vector2 = lv.player_pos
	for p in sfx.players: p.stop()
	await _touch(main_at,true); await _touch_drag(smoke_at); await _touch(smoke_at,false)
	check(gs.peak_skill_count("smoke") == 2 and lv.peak_smoke.is_empty() and lv.peak_flights.size() == 1, "same hold throws one canister without a second aim")
	check(String(lv.peak_flights[0].kind) == "smoke" and Vector2(lv.peak_flights[0].to).is_equal_approx(smoke_pos), "smoke flight targets the release-time player position")
	lv._update_peak_skills(0.3)
	check(lv.peak_smoke.is_empty() and lv.peak_flights.size() == 1 and not lv._peak_in_smoke(smoke_pos), "canister visibly flies before smoke starts")
	lv._update_peak_skills(0.26)
	check(lv.peak_flights.is_empty() and lv.peak_smoke.size() == 1, "canister lands exactly once and creates one cloud")
	check(Vector2(lv.peak_smoke[0].pos).is_equal_approx(smoke_pos) and lv._peak_in_smoke(smoke_pos), "smoke appears at player's release position, not at choice button")
	var smoke_played := false
	for p in sfx.players:
		if p.stream == sfx.streams.get("peak_smoke"): smoke_played = true
	check(smoke_played, "deployment plays the supplied smoke stream")
	var draw_state := {"count":0}
	lv.peak_visual.draw.connect(func(): draw_state.count += 1)
	lv.peak_visual.queue_redraw()
	await process_frame; await process_frame
	var prior_draws: int = draw_state.count
	check(prior_draws > 0, "cloud and blast visual layer actually draws")
	check(lv._peak_smoke_blocks(smoke_pos + Vector2(-150,0),smoke_pos + Vector2(150,0)), "smoke blocks sight through the cloud")
	check(not lv._peak_smoke_blocks(smoke_pos + Vector2(-150,150),smoke_pos + Vector2(150,150)), "smoke does not block unrelated sight lines")
	lv.blocking_rects.clear(); lv.grass_rects.clear(); lv.player_pos = smoke_pos
	distant.pos = smoke_pos + Vector2(130,0); distant.rig.position = distant.pos
	distant.face = PI; distant.state = lv.GState.PATROL; distant.sees_player = false
	lv._update_guards(0.0)
	check(not distant.sees_player and not lv._fire(distant), "smoke blocks guard sight and firing at a distance")
	distant.pos = smoke_pos + Vector2(5,0); distant.rig.position = distant.pos
	lv._update_guards(0.0)
	check(not lv._fire(distant), "contact in smoke cannot fire during reaction")
	lv._update_guards(0.5)
	check(lv._guard_touches_player(distant) and distant.sees_player and lv._fire(distant), "body contact still exposes and permits firing inside smoke")
	lv._update_peak_skills(6.1)
	check(lv.peak_smoke.is_empty() and lv.peak_explosions.is_empty() and not lv._peak_in_smoke(smoke_pos), "cloud and blast expire with existing smoke duration")
	await process_frame; await process_frame
	check(draw_state.count > prior_draws, "expiring last effects redraws and clears retained visuals")
	var protected_guard: Dictionary = distant
	protected_guard.pos = smoke_pos + Vector2(70,0); protected_guard.rig.position = protected_guard.pos
	lv.blocking_rects.append(Rect2(smoke_pos + Vector2(30,-30),Vector2(12,60)))
	lv._peak_land("grenade",smoke_pos)
	check(protected_guard.alive, "solid cover still blocks blast damage")
	lv.blocking_rects.clear()
	lv._peak_land("grenade",smoke_pos)
	check(not protected_guard.alive, "same guard is hit without cover")

	# Empty stock, failed saves, no living enemies and cancellation never spend.
	var remaining_smoke: int = gs.peak_skill_count("smoke")
	gs.peak_stock.smoke = 0
	await _touch(main_at,true); await _touch_drag(smoke_at); await _touch(smoke_at,false)
	check(gs.peak_skill_count("smoke") == 0 and lv.peak_smoke.is_empty() and lv.peak_aim_help.text.contains("No smoke"), "empty smoke choice gives feedback and spends nothing")
	gs.peak_stock.smoke = remaining_smoke
	DirAccess.make_dir_absolute(tmp_path)
	await _touch(main_at,true); await _touch_drag(smoke_at); await _touch(smoke_at,false)
	check(gs.peak_skill_count("smoke") == remaining_smoke and lv.peak_smoke.is_empty() and lv.peak_aim_help.text.contains("Could not save"), "failed save rolls back smoke and creates no cloud")
	DirAccess.remove_absolute(tmp_path)
	var alive_flags := []
	for g in lv.guards:
		alive_flags.append(bool(g.alive)); g.alive = false
	var grenades_left: int = gs.peak_skill_count("grenade")
	await _touch(main_at,true); await _touch_drag(grenade_at); await _touch(grenade_at,false)
	check(gs.peak_skill_count("grenade") == grenades_left and lv.peak_flights.is_empty() and lv.peak_aim_help.text.contains("No enemy"), "no enemy means no grenade is spent")
	for i in range(lv.guards.size()): lv.guards[i].alive = alive_flags[i]

	await _touch(main_at,true,3); await _touch_drag(smoke_at,4); await _touch(smoke_at,false,4)
	check(lv.peak_control.menu_open and gs.peak_skill_count("smoke") == remaining_smoke, "another finger cannot choose or release the held skill")
	await _touch(main_at,false,3)
	check(not lv.peak_control.menu_open and gs.peak_skill_count("smoke") == remaining_smoke, "owner can cancel by releasing on centre")
	await _touch(main_at,true,5); await _touch_drag(smoke_at,5); await _touch_cancel(smoke_at,5)
	check(not lv.peak_control.menu_open and gs.peak_skill_count("smoke") == remaining_smoke, "OS-cancelled touch never uses selected smoke")
	await _touch(main_at,true,6); await _touch_drag(smoke_at,6)
	lv.peak_control.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await _touch(smoke_at,false,6)
	check(not lv.peak_control.menu_open and gs.peak_skill_count("smoke") == remaining_smoke, "backgrounding cancels the held gesture safely")

	# Desktop pointer uses the same press-slide-release path, without emulation duplicates.
	await _mouse_event(_mouse_button(main_at,true)); await _mouse_event(_mouse_motion(smoke_at)); await _mouse_event(_mouse_button(smoke_at,false))
	check(gs.peak_skill_count("smoke") == remaining_smoke - 1 and lv.peak_flights.size() == 1 and lv.peak_smoke.is_empty(), "mouse hold and slide throws smoke exactly once")
	lv._update_peak_skills(0.56)
	check(lv.peak_flights.is_empty() and lv.peak_smoke.size() == 1, "mouse-thrown canister creates its cloud on landing")
	gs.load_game()
	check(gs.peak_skill_count("smoke") == remaining_smoke - 1, "smoke stock persists across reload")
	await _touch(main_at,true,7); await _touch_drag(smoke_at,7)
	var before_pause: int = gs.peak_skill_count("smoke")
	lv._pause()
	await _touch(smoke_at,false,7)
	check(not lv.peak_control.menu_open and not lv.peak_aim_help.visible and gs.peak_skill_count("smoke") == before_pause, "pause cancels selection without consuming stock")
	gs.sound_enabled = false
	lv.queue_free(); await process_frame
	print("PEAK SKILLS / SHOP / AD POLICY: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
