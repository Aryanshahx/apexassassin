extends SceneTree
## Synthetic saves and callbacks only: never a live Android ad or UMP result.
## Every run is refused unless user data is inside the declared test sandbox.
var checks := 0
var failures := 0

func _init() -> void:
	call_deferred("_run")

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: ", message)

func ad_record(kind: String, closed: bool = false) -> Dictionary:
	return {"earned": false, "failed": false, "closed": closed, "ad": null, "kind": kind}

func prepare_wheel(gs: Node) -> void:
	gs.last_wheel_day = "2000-01-01"
	gs.last_wheel_result = {}
	gs.cash = 1000
	gs.gems = 200
	check(gs.save_game(), "wheel fixture saved")

func _run() -> void:
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing reward-update test outside its disposable user-data root")
		quit(1)
		return
	root.size = Vector2i(720, 1280)
	var gs = root.get_node("GameState")
	var ads = root.get_node("Ads")
	var Wheel = load("res://scripts/ui/lucky_wheel.gd")
	gs.sound_enabled = false
	gs.haptics_enabled = false
	gs.peak_stock = {"grenade": 7, "smoke": 4}
	gs.upgrades = {"health": 2, "damage": 1, "speed": 3}
	gs.current_level = 11
	gs.unlocked_level = 11
	gs.locker_board = {}
	gs.keys_collected = 0
	gs.key_reserve = 0
	gs.pending_bonus_level = 0
	gs.completed_bonus_levels = {}

	# Every exact wheel result survives process-style reload and reopening.
	# Check the independently derived pointer index against the saved prize.
	for i in range(gs.WHEEL_PRIZES.size()):
		prepare_wheel(gs)
		var expected: Dictionary = gs.WHEEL_PRIZES[i]
		var committed: Dictionary = gs.claim_wheel(i)
		var cash_after: int = 1000 + (int(expected.amount) if expected.kind == "cash" else 0)
		var gems_after: int = 200 + (int(expected.amount) if expected.kind == "gems" else 0)
		check(committed == expected and gs.cash == cash_after and gs.gems == gems_after, "segment %d commits exactly its published reward" % i)
		check(gs.last_wheel_result.index == i and gs.last_wheel_result.amount == expected.amount and gs.last_wheel_result.kind == expected.kind, "segment %d records the exact result" % i)
		gs.cash = 0; gs.gems = 0; gs.last_wheel_result = {}
		gs.load_game()
		var wheel = Wheel.new()
		root.add_child(wheel)
		await process_frame
		var label := "+%d %s!" % [int(expected.amount), "DIAMONDS" if expected.kind == "gems" else "CASH"]
		check(wheel.pointer.visible and wheel._segment_under_pointer(wheel.angle) == i, "segment %d is restored under the pointer" % i)
		check(wheel.result_lbl.text == label and gs.cash == cash_after and gs.gems == gems_after, "segment %d display, saved wallet and result agree" % i)
		check(wheel.spin_btn.disabled and gs.claim_wheel(i).is_empty(), "segment %d remains locked against a second payout" % i)
		wheel._landed()
		check(gs.cash == cash_after and gs.gems == gems_after, "stray landing callback %d pays nothing" % i)
		wheel.queue_free()
		await process_frame

	# Saves produced by old versions have no segment. They keep their balance,
	# but no new pointer position is falsely presented as that earlier prize.
	gs.last_wheel_day = Time.get_date_string_from_system()
	gs.last_wheel_result = {}
	gs.cash = 1234; gs.gems = 456
	gs.save_game(); gs.load_game()
	var legacy = Wheel.new(); root.add_child(legacy); await process_frame
	check(not legacy.pointer.visible and legacy.result_lbl.text == "TODAY'S SPIN USED" and gs.cash == 1234 and gs.gems == 456, "legacy wheel does not invent a past result")
	legacy.queue_free(); await process_frame
	gs.last_wheel_result = {"day": gs.last_wheel_day, "index": 2, "kind": "gems", "amount": 999}
	gs.save_game(); gs.load_game()
	check(gs.last_wheel_result.is_empty() and gs.cash == 1234 and gs.gems == 456, "invalid previous result is ignored without touching the wallet")

	prepare_wheel(gs)
	var interrupted = Wheel.new(); root.add_child(interrupted); await process_frame
	interrupted.angle = 1.73
	interrupted._spin()
	var chosen: int = interrupted.win_index
	var locked_cash: int = gs.cash; var locked_gems: int = gs.gems
	check(interrupted.spinning and gs.last_wheel_result.index == chosen, "random spin records its chosen segment before animation")
	interrupted._close(); await process_frame
	gs.load_game()
	var restored = Wheel.new(); root.add_child(restored); await process_frame
	check(restored._segment_under_pointer(restored.angle) == chosen and restored.result_lbl.text == restored._prize_text(gs.last_wheel_result), "closing mid-spin restores the committed segment and text")
	check(gs.cash == locked_cash and gs.gems == locked_gems, "closing mid-spin never changes the committed balance")
	restored.queue_free(); await process_frame
	gs.last_wheel_day = "2000-01-01"; gs.last_wheel_result = {"day":"1999-01-01","index":1,"kind":"gems","amount":10}
	gs.cash = 1000; gs.gems = 200; gs.save_game()
	var saved_before := FileAccess.get_file_as_string(gs.SAVE_PATH)
	var obstruction := ProjectSettings.globalize_path(gs.SAVE_PATH + ".tmp")
	check(DirAccess.make_dir_absolute(obstruction) == OK, "wheel save obstruction created")
	print("EXPECTING synthetic save errors: wheel result rollback")
	var old_result: Dictionary = gs.last_wheel_result.duplicate(true)
	check(gs.claim_wheel(3).is_empty() and gs.cash == 1000 and gs.gems == 200 and gs.last_wheel_result == old_result, "failed wheel save rolls back result and wallet together")
	check(FileAccess.get_file_as_string(gs.SAVE_PATH) == saved_before, "failed wheel save leaves previous disk bytes intact")
	check(DirAccess.remove_absolute(obstruction) == OK, "wheel save obstruction removed")

	# Debug always uses Google's test unit; release unit selection is per reward.
	check(ads.rewarded_unit_for_build("key", true) == "ca-app-pub-3940256099942544/5224354917", "key debug uses test rewarded unit")
	check(ads.rewarded_unit_for_build("cash", true) == ads.TEST_KEY_UNIT and ads.rewarded_unit_for_build("diamonds", true) == ads.TEST_KEY_UNIT, "both currency debug ads use the test unit")
	check(ads.rewarded_unit_for_build("key", false) == "ca-app-pub-8874449394681109/7882402864", "release key unit preserved")
	check(ads.rewarded_unit_for_build("cash", false) == "ca-app-pub-8874449394681109/8492601945", "release cash unit exact")
	check(ads.rewarded_unit_for_build("diamonds", false) == "ca-app-pub-8874449394681109/9993385879", "release diamond unit exact")
	check(ads.rewarded_unit_for_build("other", false).is_empty(), "unknown ad kind cannot choose a unit")
	check(gs.REWARDED_CURRENCY_AMOUNTS == {"cash": 500, "diamonds": 10} and gs.KEY_AD_DAILY_LIMIT == 3, "cash/diamond amounts and old key limit are explicit")
	check(not ads._ump_can_request_ads(), "real non-Android privacy path still fails closed")

	gs.cash = 1000; gs.gems = 200; gs.keys_collected = 0; gs.key_reserve = 0; gs.locker_board = {}
	gs.key_ad_day = Time.get_date_string_from_system(); gs.key_ad_views = 3
	gs.save_game()
	ads._session = 100
	ads._reward_sessions = {100: ad_record("cash")}
	ads._on_earned_reward(100, RewardedItem.new(99999, "untrusted payload"))
	check(gs.cash == 1500 and gs.gems == 200, "cash callback grants the fixed 500, not SDK metadata")
	ads._on_earned_reward(100, RewardedItem.new(1, "cash"))
	check(gs.cash == 1500, "duplicate earned callback cannot pay cash twice")
	ads._session = 101; ads._reward_sessions[101] = ad_record("diamonds")
	ads._on_earned_reward(101, RewardedItem.new(900, "anything"))
	check(gs.cash == 1500 and gs.gems == 210, "diamond callback grants exactly 10")
	ads._on_earned_reward(101, RewardedItem.new(10, "diamonds"))
	check(gs.gems == 210, "duplicate earned callback cannot pay diamonds twice")
	ads._on_earned_reward(999999, RewardedItem.new(999, "cash"))
	ads._reward_sessions[102] = ad_record("invalid")
	ads._on_earned_reward(102, RewardedItem.new(1, "anything"))
	check(gs.cash == 1500 and gs.gems == 210, "unknown session or reward type pays nothing")

	# Closing alone pays nothing. A late earned callback still uses the ad's
	# own immutable reward kind even after a later session has started.
	ads._session = 103; ads._reward_sessions[103] = ad_record("cash")
	ads._showing = true; ads._reward_seen = false; ads._view_ticket = {}
	ads._on_dismissed(103)
	check(gs.cash == 1500 and gs.gems == 210, "closing a currency ad without reward pays nothing")
	ads._finish_session(103)
	ads._session = 104; ads._reward_sessions[104] = ad_record("diamonds")
	ads._on_earned_reward(103, RewardedItem.new(1, "diamond"))
	ads._on_earned_reward(104, RewardedItem.new(1, "cash"))
	check(gs.cash == 2000 and gs.gems == 220, "late cash and newer diamond rewards remain attached to their own ads")
	ads._on_earned_reward(103, RewardedItem.new(1, "cash"))
	check(gs.cash == 2000, "duplicate late callback still pays only once")

	# More than three currency rewards remain possible even when the key cap is
	# exhausted. These are synthetic callbacks, not real ad inventory.
	var before_cash: int = gs.cash; var before_gems: int = gs.gems
	for i in range(6):
		var cash_token := 200 + i * 2
		var gem_token := cash_token + 1
		ads._reward_sessions[cash_token] = ad_record("cash")
		ads._reward_sessions[gem_token] = ad_record("diamonds")
		ads._on_earned_reward(cash_token, RewardedItem.new(1, ""))
		ads._on_earned_reward(gem_token, RewardedItem.new(1, ""))
	check(gs.cash == before_cash + 6 * 500 and gs.gems == before_gems + 6 * 10 and gs.key_ad_views == 3, "currency ads have no three-view daily limit and do not touch key views")
	var durable_cash: int = gs.cash; var durable_gems: int = gs.gems
	gs.cash = 0; gs.gems = 0; gs.load_game()
	check(gs.cash == durable_cash and gs.gems == durable_gems and gs.peak_stock == {"grenade":7,"smoke":4} and gs.upgrades == {"health":2,"damage":1,"speed":3}, "earned currencies survive reload without changing skills or upgrades")

	# Failed saves roll back currency and leave one in-process retry, including
	# when the earned callback is duplicated while storage is unavailable.
	for spec in [["cash", 301], ["diamonds", 302]]:
		var kind := String(spec[0]); var token := int(spec[1])
		var prior_cash: int = gs.cash; var prior_gems: int = gs.gems
		check(DirAccess.make_dir_absolute(obstruction) == OK, kind + " save obstruction created")
		print("EXPECTING synthetic save errors: ", kind, " earned reward")
		ads._session = token; ads._reward_sessions[token] = ad_record(kind)
		ads._on_earned_reward(token, RewardedItem.new(1, kind))
		check(gs.cash == prior_cash and gs.gems == prior_gems and ads.pending_credit and ads._pending_for(kind) == 1, kind + " failed save rolls back and remains pending")
		ads._on_earned_reward(token, RewardedItem.new(1, kind))
		check(ads._pending_for(kind) == 1 and ads.can_press_reward_ad(kind) and not ads.can_press_reward_ad("key"), kind + " duplicate is not queued and matching retry stays available")
		check(DirAccess.remove_absolute(obstruction) == OK, kind + " save obstruction removed")
		ads._retry_credit()
		check(not ads.pending_credit and ads._pending_for(kind) == 0 and gs.cash == prior_cash + (500 if kind == "cash" else 0) and gs.gems == prior_gems + (10 if kind == "diamonds" else 0), kind + " retry commits exactly once")
		ads._on_earned_reward(token, RewardedItem.new(1, kind))
		check(gs.cash == prior_cash + (500 if kind == "cash" else 0) and gs.gems == prior_gems + (10 if kind == "diamonds" else 0), kind + " later duplicate remains blocked")

	var views_before: int = gs.key_ad_views
	var fail_cash: int = gs.cash
	ads._session = 401; ads._showing = true; ads._reward_seen = false; ads._view_ticket = {}
	ads._reward_sessions[401] = ad_record("cash")
	ads._on_show_failed(401, null)
	ads._on_earned_reward(401, RewardedItem.new(1, "cash"))
	check(gs.cash == fail_cash and gs.key_ad_views == views_before and bool(ads._reward_sessions[401].failed), "failed currency ad pays nothing and cannot refund a key view")

	# A native-free double checks loading, switching and permission denial.
	var fake = load("res://tests/fake_mission_reward_ads.gd").new()
	root.add_child(fake)
	fake._sdk_ready = true
	fake._loaded_ad = RewardedAd.new(1234); fake._loaded_kind = "key"
	check(not fake.can_press_reward_ad("key") and fake.can_press_reward_ad("cash") and fake.can_press_reward_ad("diamonds"), "exhausted key cap does not disable cash or diamond controls")
	fake.request_cash_ad()
	check(fake.requested_loads == ["cash"] and fake._loaded_ad == null and fake._session == 0, "switching from a key ad loads cash instead of showing the wrong unit")
	fake.allowed = false; fake._loaded_ad = RewardedAd.new(1235); fake._loaded_kind = "cash"
	fake.request_cash_ad()
	check(fake._session == 0 and fake._loaded_ad == null and fake._consent_retry_needed, "false UMP permission prevents a loaded currency ad from showing")
	fake.allowed = true; fake._consent_retry_needed = false
	fake._loaded_ad = RewardedAd.new(1236); fake._loaded_kind = "cash"
	var before_fake: int = gs.cash
	fake.request_cash_ad()
	check(fake._session == 1 and fake._showing and fake._reward_sessions[1].kind == "cash" and gs.cash == before_fake, "explicit Watch starts one cash session but does not pay on show")
	fake._on_earned_reward(1, RewardedItem.new(7, "fake"))
	check(gs.cash == before_fake + 500, "that exact synthetic cash session pays on earned callback only")
	fake._showing = false; fake._active_ad = null
	fake.queue_free(); await process_frame

	# The real Shop exposes three separate opt-in controls and non-intercepting
	# shine overlays. Android is unavailable in this test, so all remain disabled.
	gs.locker_board = {}; gs.pending_bonus_level = 0; gs.active_bonus_level = 0
	change_scene_to_file("res://scenes/home/home.tscn")
	await process_frame; await process_frame; await process_frame
	var home = current_scene
	home._open_shop(); await process_frame; await process_frame
	for name in ["WatchKeyAdButton", "WatchCashAdButton", "WatchDiamondAdButton"]:
		var button := home.find_child(name, true, false) as Button
		check(button != null and button.disabled, name + " exists and fails closed on desktop")
		if button != null:
			var shine := button.get_node_or_null("WatchAdShine") as Control
			check(shine != null and shine.mouse_filter == Control.MOUSE_FILTER_IGNORE, name + " glow cannot intercept input")
	check(home.find_child("ShopCashInfo", true, false) != null and home.find_child("ShopDiamondsInfo", true, false) != null, "cash and diamond rewards have separate visible cards")
	var shop_panel := home.overlay_safe.get_child(0) as PanelContainer
	var shop_style := shop_panel.get_theme_stylebox("panel") as StyleBoxFlat if shop_panel != null else null
	check(shop_style != null and shop_style.bg_color.is_equal_approx(Color("203836")), "only Shop uses the intended tactical panel palette")
	check(home.find_child("TwentyWeaponGrid", true, false) == null, "reward shop does not replace independent Knives")
	home._close_overlay(); await process_frame
	gs.cash += 1; ads.changed.emit(); await process_frame
	check(home.cash_label.text == str(gs.cash), "late ad notification refreshes home balance after Shop closes")

	# Third key earned from an ad while a bonus is queued waits for a genuine
	# win, including save-failure/retry and preservation of its preselected board.
	gs.current_level = 11; gs.unlocked_level = 11; gs.pending_bonus_level = 10
	gs.active_bonus_level = 0; gs.completed_bonus_levels = {}
	gs.keys_collected = 2; gs.key_reserve = 0; gs.locker_board = {}; gs.key_levels_claimed = {}
	gs.cash = 1000; gs.gems = 20; gs.save_game()
	check(gs.credit_rewarded_key() and gs.locker_pending() and not gs.locker_ready(), "third ad key queues a board without interrupting home")
	check(gs.credit_rewarded_key() and gs.key_reserve == 1, "an extra earned ad key is banked behind the board")
	var board: Dictionary = gs.locker_board.duplicate(true)
	gs.start_level(11)
	await process_frame; await process_frame; await process_frame
	var lv = current_scene
	lv.set_physics_process(false)
	check(lv.is_bonus_level and lv.locker_ui == null and not gs.locker_ready(), "queued bonus starts while the board is still win-gated")
	check(DirAccess.make_dir_absolute(obstruction) == OK, "bonus completion obstruction created")
	print("EXPECTING synthetic save errors: bonus and locker gate")
	lv.kills = lv.total
	lv._win(); await process_frame
	check(lv.completion_retry_pending and not gs.locker_ready() and gs.locker_board == board and gs.pending_bonus_level == 10, "failed bonus save keeps the exact board gated and reward unclaimed")
	check(DirAccess.remove_absolute(obstruction) == OK, "bonus completion obstruction removed")
	lv._retry_completion_save()
	await process_frame; await process_frame; await process_frame
	check(gs.locker_ready() and lv.locker_ui != null and lv.overlay != null and lv.overlay.name == "VictoryScreen", "successful bonus win automatically opens the saved board above victory")
	if lv.locker_ui != null:
		check(lv.locker_ui.z_index > 100, "locker stays above the win cash-flight animation")
	check(gs.locker_board.amounts == board.amounts and gs.locker_board.character_slot == board.character_slot and gs.locker_board.character_id == board.character_id, "bonus win does not reroll or discard the board")
	if lv.locker_ui != null:
		var locker = lv.locker_ui
		locker._pick(0); locker._pick(1); locker._pick(2)
		check(gs.locker_board.opened.size() == 3, "three locker picks save normally")
		locker._finish(); await process_frame; await process_frame
		check(not gs.locker_pending() and gs.keys_collected == 1 and gs.key_reserve == 0 and lv.overlay.name == "VictoryScreen", "locker completion returns to victory and preserves the extra key")
		gs.load_game()
		check(gs.keys_collected == 1 and not gs.locker_pending(), "extra key survives reload")

	# All world feedback lives in a cover-free envelope. Crowded cases use a
	# separate opaque HUD chip and draw no money/diamond artwork over props.
	lv.effects.clear(); lv.loot_particles.clear(); lv.blocking_rects.clear()
	lv.position = Vector2.ZERO; lv.base_position = Vector2.ZERO; lv.scale = Vector2.ONE; lv.cam_scale = 1.0; lv._wallet_scale = 1.0
	lv.player_pos = Vector2(4000, 4000)
	var point := Vector2(360, 600)
	var envelope: Rect2 = lv._loot_region(50, 1)
	var open: Dictionary = lv._find_loot_anchor(point, envelope)
	check(not open.is_empty() and lv._loot_area_clear(open.bounds), "an open visible floor location is used for loot")
	lv._spawn_loot_effect(point, 50, 1)
	check(lv.loot_particles.size() == 4 and lv.effects.size() == 2 and not bool(lv.loot_particles[0].hud_only), "cash and diamond effects remain visible on open floor")
	for frame in range(12):
		lv._update_loot_particles(0.06)
		for part: Dictionary in lv.loot_particles:
			var half: float = (lv.GEM_LOOT_SIZE if part.kind == "diamond" else lv.CASH_LOOT_SIZE) * 0.5
			var icon_rect := Rect2(Vector2(part.pos) - Vector2(half, half + 3.0), Vector2(half * 2.0, half * 2.0 + 6.0))
			check(Rect2(part.bounds).encloses(icon_rect) and lv._loot_area_clear(part.bounds), "moving loot icon stays entirely within a cover-free envelope")
	lv.effects.clear(); lv.loot_particles.clear()
	lv.blocking_rects.append(Rect2(-500, -500, 3000, 3000))
	lv._spawn_loot_effect(point, 20, 1)
	check(lv.loot_fallback != null and lv.loot_fallback.visible and lv.loot_fallback.get_theme_stylebox("panel").bg_color.a == 1.0, "crowded scene uses a visible opaque HUD reward chip")
	check(bool(lv.loot_particles[0].hud_only) and bool(lv.effects[0].hud_only) and bool(lv.effects[1].hud_only), "fallback suppresses world currency drawing instead of overlapping props")
	lv.blocking_rects.clear()

	# The Peak button is now a logo, while the circular one-hold gesture and
	# small grenade-only camera shake preserve gameplay and the smoke recording.
	check(lv.peak_control.main_button.text.is_empty() and lv.peak_control.main_logo.texture != null and lv.peak_control.main_logo.size == Vector2(78,78), "circular Peak Skills button uses a fitted logo without text")
	check(lv.peak_control.main_button.get_theme_stylebox("normal").corner_radius_top_left >= 59, "Peak control remains visibly circular")
	lv.shake = 0.0
	for guard in lv.guards: guard.alive = false
	var rng_state: int = lv.rng.state
	var player_before: Vector2 = lv.player_pos
	lv._peak_land("smoke", Vector2(5000,5000))
	check(lv.shake == 0.0, "smoke does not produce grenade camera shake")
	lv._peak_land("grenade", Vector2(5000,5000))
	check(is_equal_approx(lv.shake, 5.0) and lv.rng.state == rng_state, "grenade starts a small shake without advancing gameplay RNG")
	lv._apply_shake(0.01)
	check(lv.position.distance_to(lv.base_position) <= sqrt(2.0) * 5.0 and lv.player_pos == player_before and lv.rng.state == rng_state, "camera kick is bounded and never moves gameplay coordinates")
	for i in range(40): lv._apply_shake(0.01)
	check(lv.shake == 0.0 and lv.position.is_equal_approx(lv.base_position), "camera smoothly settles back to its base")
	check(FileAccess.get_sha256("res://assets/audio/peak_grenade.mp3") == "b889bb70dd23775a129e5ed8b6fb104c4674b781f58ea89594aac4d7416aad79", "new grenade recording matches Drive bytes")
	check(FileAccess.get_sha256("res://assets/audio/peak_smoke.mp3") == "e1ddd59ef5e07bb4839de931fd3b9a8ea9fa535d7a93a39f1fddc595f2a93c11", "smoke recording stays unchanged")
	var workflow := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join(".github/workflows/android.yml"))
	check(workflow.contains("'b889bb70dd23775a129e5ed8b6fb104c4674b781f58ea89594aac4d7416aad79' 'assets/audio/peak_grenade.mp3'"), "manual Android build workflow accepts the replacement grenade recording")

	print("MISSION REWARDS UPDATE: ", checks, " checks, ", failures, " failures")
	quit(1 if failures else 0)
