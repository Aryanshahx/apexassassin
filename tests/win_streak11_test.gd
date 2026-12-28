extends SceneTree
## Milestone entitlements, atomic recovery, home, Shop, wallet and pause controls.
## These checks only use disposable synthetic saves and are not a phone/APK test.
const Choice := preload("res://scripts/game/ten_character_selection.gd")
var checks := 0
var failures := 0
func _init() -> void: call_deferred("_run")
func check(ok: bool, text: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", text)
func wait_frames() -> void:
	await process_frame; await process_frame; await process_frame
func point(control: Control) -> Vector2:
	return root.get_stretch_transform() * control.get_global_rect().get_center()
func tap(control: Control) -> void:
	var where := point(control)
	var down := InputEventScreenTouch.new(); down.index = 0; down.position = where; down.pressed = true
	Input.parse_input_event(down); await process_frame
	var up := InputEventScreenTouch.new(); up.index = 0; up.position = where; up.pressed = false
	Input.parse_input_event(up); await wait_frames()
func write_json(path: String, data: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null: check(false, "write synthetic fixture"); return
	file.store_string(JSON.stringify(data)); file.close()
func label(node: Node, name: String) -> Label:
	return node.find_child(name, true, false) as Label if node != null else null
func button(node: Node, name: String) -> Button:
	return node.find_child(name, true, false) as Button if node != null else null
func _run() -> void:
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing streak test outside disposable user data"); quit(1); return
	var gs = root.get_node("GameState")
	root.get_node("Sfx").enabled = false
	write_json(gs.SAVE_PATH, {"schema":4, "cash":1000, "gems":20, "keys_collected":0,
		"daily_reward_index":4, "last_daily_reward_day":"2030-02-03", "last_wheel_day":"2029-12-31",
		"upgrades":{"health":2,"damage":1,"speed":3}})
	gs.load_game(); gs.sound_enabled = false; gs.haptics_enabled = false
	check(gs.win_streak == 0 and gs.streak_pending == {"cash":0,"diamonds":0,"key":0}, "old save starts with no invented streak or pending prizes")
	check(gs.cash == 1000 and gs.gems == 20 and gs.daily_reward_index == 4 and gs.last_daily_reward_day == "2030-02-03", "old balances and daily fields survive migration")
	check(gs.upgrades == {"health":2,"damage":1,"speed":3} and gs.last_wheel_day == "2029-12-31", "old upgrades and wheel survive migration")
	check(not gs.has_method("claim_daily_reward"), "superseded daily payout is not offered")
	check(gs.save_game(), "migrated save writes")
	var saved: Dictionary = gs._read_json(gs.SAVE_PATH)
	check(int(saved.daily_reward_index) == 4 and String(saved.last_daily_reward_day) == "2030-02-03", "legacy daily fields are still serialized")

	# Fifteen real normal completions: milestones repeat at 3/5/7 and 10/12/14.
	for n in range(1, 16):
		gs.current_level = 1; gs.unlocked_level = 1
		var old_cash: int = gs.cash; var old_gems: int = gs.gems
		check(gs.complete_level(0, false, 1), "completion %d saved" % n)
		var c: int = 0 if n < 3 else floori(float(n - 3) / 7.0) + 1
		var d: int = 0 if n < 5 else floori(float(n - 5) / 7.0) + 1
		var k: int = 0 if n < 7 else floori(float(n - 7) / 7.0) + 1
		check(gs.win_streak == n and gs.streak_pending == {"cash":c,"diamonds":d,"key":k}, "completion %d records exactly the repeating milestone" % n)
		check(gs.cash == old_cash + 55 and gs.gems == old_gems and gs.keys_collected == 0, "completion %d queues rather than auto-paying" % n)
		gs.load_game()
		check(gs.win_streak == n and gs.streak_pending == {"cash":c,"diamonds":d,"key":k} and gs.daily_reward_index == 4, "completion %d and old daily fields survive reload" % n)
	check(gs.streak_cycle_win() == 1, "win 15 starts cycle three")
	check(gs.claim_streak_reward("not-a-reward").is_empty(), "unknown reward cannot be claimed")
	var cash_before: int = gs.cash
	check(int(gs.claim_streak_reward("cash").get("amount",0)) == 100 and gs.cash == cash_before + 100, "first earned cash pays 100")
	check(int(gs.claim_streak_reward("cash").get("amount",0)) == 100 and gs.cash == cash_before + 200, "second cycle cash stays separately claimable")
	check(gs.claim_streak_reward("cash").is_empty() and gs.cash == cash_before + 200, "duplicate cash claim cannot pay")
	var diamonds_before: int = gs.gems
	check(not gs.claim_streak_reward("diamonds").is_empty() and not gs.claim_streak_reward("diamonds").is_empty(), "both earned diamond prizes can be claimed")
	check(gs.gems == diamonds_before + 10 and gs.claim_streak_reward("diamonds").is_empty(), "diamonds pay five per earned milestone only")
	gs.keys_collected = 2; gs.locker_board = {}; gs.key_reserve = 0; gs.save_game()
	check(not gs.claim_streak_reward("key").is_empty() and gs.locker_ready() and gs.keys_collected == 0, "third key creates the normal eligible locker")
	var board: Dictionary = gs.locker_board.duplicate(true)
	check(not gs.claim_streak_reward("key").is_empty() and gs.key_reserve == 1 and gs.locker_board == board, "another key is safely reserved without rerolling the locker")
	gs.load_game()
	check(gs.key_reserve == 1 and gs.locker_board == board and not gs.has_pending_streak_rewards(), "all claims and the exact locker survive reload")
	gs.streak_pending.key = 1; gs.key_reserve = gs.KEY_RESERVE_LIMIT; gs.save_game()
	var full_file := FileAccess.get_file_as_string(gs.SAVE_PATH)
	check(gs.claim_streak_reward("key").is_empty() and int(gs.streak_pending.key) == 1 and FileAccess.get_file_as_string(gs.SAVE_PATH) == full_file, "full key storage leaves earned key pending and unchanged")
	gs.key_reserve -= 1
	check(not gs.claim_streak_reward("key").is_empty() and gs.key_reserve == gs.KEY_RESERVE_LIMIT, "pending key can be claimed when space returns")

	# Loss clears progress but does not erase already-earned, unclaimed prizes.
	gs.win_streak = 6; gs.streak_pending = {"cash":2,"diamonds":1,"key":1}; gs.save_game()
	check(gs.reset_win_streak_after_loss() and gs.win_streak == 0, "loss resets consecutive wins")
	gs.load_game()
	check(gs.win_streak == 0 and gs.streak_pending == {"cash":2,"diamonds":1,"key":1}, "earned claims survive loss and restart")
	cash_before = gs.cash
	check(not gs.claim_streak_reward("cash").is_empty() and gs.cash == cash_before + 100, "a pre-loss milestone is still claimable")

	# Save failure rolls back wallet, entitlement, locker, win and loss together.
	var tmp_path := ProjectSettings.globalize_path(gs.SAVE_PATH + ".tmp")
	for kind in ["cash", "diamonds", "key"]:
		gs.cash = 1000; gs.gems = 50; gs.key_reserve = 0; gs.locker_board = {}; gs.keys_collected = 2
		gs.streak_pending = {"cash":1,"diamonds":1,"key":1}; gs.win_streak = 7; gs.save_game()
		var before_file := FileAccess.get_file_as_string(gs.SAVE_PATH)
		check(DirAccess.make_dir_absolute(tmp_path) == OK, kind + " temp obstruction created")
		print("EXPECTING synthetic save error: streak claim rollback ", kind)
		var denied: Dictionary = gs.claim_streak_reward(kind)
		check(denied.is_empty() and gs.cash == 1000 and gs.gems == 50 and gs.keys_collected == 2 and gs.key_reserve == 0 and gs.locker_board.is_empty() and gs.streak_pending == {"cash":1,"diamonds":1,"key":1}, kind + " failed payout restores memory")
		check(FileAccess.get_file_as_string(gs.SAVE_PATH) == before_file, kind + " failed payout leaves disk unchanged")
		check(DirAccess.remove_absolute(tmp_path) == OK, kind + " obstruction removed")
		gs.load_game()
		check(gs.cash == 1000 and gs.gems == 50 and gs.keys_collected == 2 and gs.streak_pending == {"cash":1,"diamonds":1,"key":1}, kind + " failed payout stays unchanged after reload")
	gs.win_streak = 2; gs.streak_pending = {"cash":0,"diamonds":0,"key":0}; gs.current_level = 1; gs.unlocked_level = 1; gs.save_game()
	var before_win_file := FileAccess.get_file_as_string(gs.SAVE_PATH)
	var win_cash: int = gs.cash
	check(DirAccess.make_dir_absolute(tmp_path) == OK, "completion obstruction created")
	print("EXPECTING synthetic save error: level win rollback")
	check(not gs.complete_level(0, false, 1) and gs.win_streak == 2 and int(gs.streak_pending.cash) == 0 and gs.cash == win_cash, "failed third win restores streak, entitlement and level cash")
	check(FileAccess.get_file_as_string(gs.SAVE_PATH) == before_win_file, "failed win leaves saved bytes untouched")
	print("EXPECTING synthetic save error: loss rollback")
	check(not gs.reset_win_streak_after_loss() and gs.win_streak == 2, "failed loss reset restores the streak")
	check(DirAccess.remove_absolute(tmp_path) == OK and gs.reset_win_streak_after_loss() and gs.win_streak == 0, "loss succeeds after storage recovers")
	gs.cash = 9223372036854775807; gs.streak_pending.cash = 1
	check(gs.claim_streak_reward("cash").is_empty() and int(gs.streak_pending.cash) == 1, "wallet overflow cannot consume a prize")

	# Eligible bonus wins also advance; a repeated bonus cannot count twice.
	gs.cash = 1000; gs.gems = 10; gs.win_streak = 2; gs.streak_pending = {"cash":0,"diamonds":0,"key":0}
	gs.pending_bonus_level = 10; gs.active_bonus_level = 10; gs.completed_bonus_levels = {}; gs.locker_board = {}; gs.save_game()
	check(gs.complete_bonus_level(10, 0) and gs.win_streak == 3 and int(gs.streak_pending.cash) == 1, "genuine bonus victory counts toward the streak")
	check(not gs.complete_bonus_level(10, 0) and gs.win_streak == 3 and int(gs.streak_pending.cash) == 1, "duplicate bonus victory cannot add a second milestone")
	gs.load_game(); check(gs.win_streak == 3 and int(gs.streak_pending.cash) == 1, "bonus streak survives reload")
	gs.win_streak = 6; gs.streak_pending = {"cash":0,"diamonds":0,"key":0}
	gs.pending_bonus_level = 20; gs.active_bonus_level = 20; gs.completed_bonus_levels = {}; gs.save_game()
	check(DirAccess.make_dir_absolute(tmp_path) == OK, "bonus completion obstruction created")
	print("EXPECTING synthetic save error: bonus win rollback")
	check(not gs.complete_bonus_level(20,0) and gs.win_streak == 6 and int(gs.streak_pending.key) == 0 and gs.pending_bonus_level == 20, "failed bonus win rolls back its key milestone and bonus gate")
	check(DirAccess.remove_absolute(tmp_path) == OK, "bonus completion obstruction removed")
	gs.load_game(); check(gs.win_streak == 6 and gs.pending_bonus_level == 20, "failed bonus remains unchanged after reload")

	# Actual home and touch UI, plus live wallet header on all requested screens.
	gs.cash = 1000; gs.gems = 10; gs.current_level = 4; gs.unlocked_level = 4; gs.pending_bonus_level = 0
	gs.streak_pending = {"cash":1,"diamonds":1,"key":0}; gs.streak_node_pending = {}; gs.streak_30_pending = 0; gs.win_streak = 5; gs.locker_board = {}; gs.key_reserve = 0; gs.keys_collected = 0
	gs.standard_unlocks = {"standard":true}; gs.superior_unlocks = {}; gs.weapon_unlocks = {"energy_sword":true}
	gs.sound_enabled = false; gs.save_game(); Choice.save_selection("standard", "energy_sword")
	root.size = Vector2i(720,1280)
	var home: Control = load("res://scenes/home/home.tscn").instantiate()
	root.add_child(home); current_scene = home; await wait_frames()
	check(home.find_child("WinStreakButton",true,false) != null and home.streak_badge.visible and home.find_child("DailyRewardsButton",true,false) == null, "home replaces daily gift with streak and pending badge")
	check(home.hero_stage.size.x > home.card_art.size.y, "platform art is enlarged independently of the rig")
	for name in ["KnivesButton", "WheelButton", "ShopButton"]:
		var b := button(home, name)
		check(b != null and b.size == Vector2(148,132), name + " keeps compact touch target")
	for viewport in [Vector2i(320,568), Vector2i(360,640), Vector2i(720,1280), Vector2i(720,1600), Vector2i(900,500)]:
		root.size = viewport; await wait_frames()
		var stage := Rect2(home.hero_stage.position, home.hero_stage.size)
		var gift := Rect2(home.streak_button.position, home.streak_button.size)
		check(not stage.intersects(gift), str(viewport) + " enlarged stage avoids streak button")
		check(home.change_button.get_global_rect().grow(0.1).encloses(home.card_art.get_global_rect()), str(viewport) + " entire character remains tappable")
	root.size = Vector2i(720,1280); await wait_frames()
	await tap(home.streak_button)
	check(home.overlay != null and home.overlay.name == "WinStreakOverlay" and home.find_child("WinStreakRoad",true,false) != null and home.find_child("WinStreakMilestones",true,false) == null, "touch opens the numbered road without old claim cards")
	var claim := button(home,"StreakNode3")
	check(claim != null and gs.can_claim_streak_node(3), "earned win-3 cash claim is available")
	home.collection_scroll.ensure_control_visible(claim); await wait_frames()
	cash_before = gs.cash
	if claim != null: await tap(claim)
	check(gs.cash == cash_before + 100 and int(gs.streak_pending.cash) == 0 and gs.streak_node_count(3) == 0, "touch pays the numbered cash prize once")
	if claim != null: claim.pressed.emit(); claim.pressed.emit()
	check(gs.cash == cash_before + 100, "repeated UI signal cannot duplicate a spent entitlement")
	# Smaller phones still need a comfortably tappable numbered target.
	for viewport in [Vector2i(320,568), Vector2i(360,640)]:
		root.size = viewport; await wait_frames()
		var small_claim := button(home,"StreakNode3")
		check(small_claim != null and (root.get_stretch_transform() * small_claim.get_global_transform()).basis_xform(Vector2(0,small_claim.size.y)).length() >= 42.0, str(viewport) + " streak node retains minimum device touch height")
	root.size = Vector2i(720,1280); await wait_frames()
	home._close_overlay(); await wait_frames()
	for screen in ["SHOP", "CHARACTER", "KNIFE"]:
		match screen:
			"SHOP": home._open_shop()
			"CHARACTER": home._open_assassins()
			"KNIFE": home._open_knives()
		await wait_frames()
		if screen != "SHOP":
			check(home.overlay.find_child("LiveWalletHeader",true,false) == null, screen + " gallery omits the wallet header")
			home._close_overlay(); await wait_frames(); continue
		var cash_label := label(home.overlay,"CashHeaderValue")
		var gem_label := label(home.overlay,"DiamondsHeaderValue")
		check(cash_label != null and gem_label != null and cash_label.text == str(gs.cash) and gem_label.text == str(gs.gems), screen + " shows actual balances")
		gs.cash += 3; gs.gems += 2; await wait_frames()
		check(cash_label != null and gem_label != null and cash_label.text == str(gs.cash) and gem_label.text == str(gs.gems), screen + " header updates without reopening")
		if screen == "SHOP":
			var arts: Array[Node] = home.overlay.find_children("RewardArtStage","Control",true,false)
			check(arts.size() == 3, "Shop shows all three icon stages")
			for stage in arts:
				var lights := stage.get_node_or_null("RotatingRewardLights") as ColorRect
				var icon := stage.get_node_or_null("RewardArtwork") as TextureRect
				check(stage.get_node_or_null("RewardTileBackground") == null and lights != null and icon != null, "Shop icon has no opaque tile and retains independent rotating glow")
				if lights != null and icon != null:
					check((lights.material as ShaderMaterial).shader != null and icon.texture.get_image().get_pixel(0,0).a < 0.01, "Shop foreground is transparent with shader glow")
					if icon.texture.resource_path.ends_with("/v72/key.png"):
						var col: Color = (lights.material as ShaderMaterial).get_shader_parameter("light_color")
						check(col.r > col.b * 3.0 and col.g > col.b * 2.0, "key glow is gold, not blue")
			if arts.size() == 3:
				var icon: Control = arts[0].get_node("RewardArtwork")
				var y := icon.position.y
				await create_timer(0.4).timeout
				check(absf(icon.position.y - y) > 0.1, "Shop foreground gently floats")
		home._close_overlay(); await wait_frames()

	# Pause is a real stopped gameplay overlay with all three actions; controls
	# also stay inside simulated portrait and landscape safe rectangles.
	gs.start_level(4); await wait_frames()
	var lv = current_scene; lv.set_physics_process(false)
	lv._pause(); await wait_frames()
	check(lv.overlay != null and lv.overlay.name == "PauseScreen" and button(lv.overlay,"PauseResumeButton") != null and button(lv.overlay,"PauseRetryButton") != null and button(lv.overlay,"PauseHomeButton") != null, "pause shows the chosen blue three-action layout")
	for safe: Rect2 in [Rect2(0,0,720,1280), Rect2(20,60,680,1120), Rect2(0,0,320,568), Rect2(30,20,700,350)]:
		lv._layout_hud_for_rect(safe); await wait_frames()
		for name in ["PauseResumeButton","PauseRetryButton","PauseHomeButton"]:
			var b := button(lv.overlay,name)
			check(b != null and safe.grow(2.0).encloses(b.get_global_rect()), name + " fits safe area " + str(safe))
	lv._layout_hud(); await wait_frames()
	var resume := button(lv.overlay,"PauseResumeButton")
	if resume != null: await tap(resume)
	check(lv.overlay == null and not lv.finished, "real touch resumes without restarting or changing progression")
	lv._pause(); await wait_frames()
	var old_instance: int = lv.get_instance_id()
	var retry := button(lv.overlay,"PauseRetryButton")
	if retry != null: await tap(retry)
	check(current_scene != null and not is_instance_id_valid(old_instance) and int(current_scene.data.id) == 4, "real pause Retry reloads the same level")
	lv = current_scene; lv.set_physics_process(false); lv._pause(); await wait_frames()
	var go_home := button(lv.overlay,"PauseHomeButton")
	if go_home != null: await tap(go_home)
	check(current_scene != null and current_scene.scene_file_path == "res://scenes/home/home.tscn", "real pause Home returns to home")

	# In gameplay, a failed reset displays recovery instead of a false defeat.
	gs.win_streak = 5; gs.streak_pending = {"cash":1,"diamonds":1,"key":0}; gs.save_game(); gs.start_level(4); await wait_frames()
	lv = current_scene; lv.set_physics_process(false)
	check(DirAccess.make_dir_absolute(tmp_path) == OK, "gameplay loss obstruction created")
	print("EXPECTING synthetic save error: gameplay loss reset")
	lv._lose(); lv._show_loss_result(); await wait_frames()
	lv.overlay._make_interactive()
	check(gs.win_streak == 5 and lv.overlay.phase == "revive_ready", "an offered revive does not reset the streak")
	lv.overlay._request_final_defeat()
	check(gs.win_streak == 5 and lv.overlay.phase == "loss_save_retry", "failed final-loss reset shows retry instead of a false recorded defeat")
	check(DirAccess.remove_absolute(tmp_path) == OK, "gameplay loss obstruction removed")
	var retry_save: Button = lv.overlay.primary_action
	check(retry_save != null and retry_save.text == "RETRY SAVE", "loss recovery offers Retry Save")
	if retry_save != null: await tap(retry_save)
	await wait_frames()
	check(gs.win_streak == 0 and gs.streak_pending == {"cash":1,"diamonds":1,"key":0}, "retry records final loss without consuming pending claims")
	# A successful retry changes scenes. The level and its overlay are gone.
	check(not is_instance_valid(lv) and current_scene != null and current_scene.scene_file_path == "res://scenes/home/home.tscn", "saving the loss returns directly home")
	gs.load_game(); check(gs.win_streak == 0 and int(gs.streak_pending.cash) == 1, "recovered loss survives restart")
	print("WIN STREAK / SHOP / PAUSE 11: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
