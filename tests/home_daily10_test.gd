extends SceneTree
## Independent daily calendar, atomic wallet/locker writes and redesigned home.
## Only disposable synthetic save data is used; this is not a phone/APK test.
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
	var down := InputEventScreenTouch.new()
	down.index = 0; down.position = where; down.pressed = true
	Input.parse_input_event(down); await process_frame
	var up := InputEventScreenTouch.new()
	up.index = 0; up.position = where; up.pressed = false
	Input.parse_input_event(up); await wait_frames()
func write_json(path: String, data: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		check(false, "write synthetic fixture")
		return
	file.store_string(JSON.stringify(data)); file.close()
func _run() -> void:
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing daily10 test outside disposable user data"); quit(1); return
	var gs = root.get_node("GameState")
	root.get_node("Sfx").enabled = false
	# A pre-feature save migrates without altering old money, wheel or upgrades.
	write_json(gs.SAVE_PATH, {"schema":4, "cash":1000, "gems":20, "keys_collected":0,
		"last_wheel_day":"2029-12-31", "upgrades":{"health":2,"damage":1,"speed":3}})
	gs.load_game(); gs.sound_enabled = false; gs.haptics_enabled = false
	check(gs.daily_reward_index == 0 and gs.last_daily_reward_day == "", "old saves begin at Day 1")
	check(gs.cash == 1000 and gs.gems == 20 and gs.last_wheel_day == "2029-12-31", "old wallet and wheel survive migration")
	check(gs.upgrades == {"health":2,"damage":1,"speed":3} and gs.max_health() == 1200.0, "old purchased stat effects survive migration")
	check(gs._valid_daily_day("2028-02-29") and not gs._valid_daily_day("2029-02-29") and not gs._valid_daily_day("2030-13-01") and not gs._valid_daily_day("+123-01-01"), "local date validation handles leap days and invalid dates")
	var dates := ["2030-01-01", "2030-01-05", "2030-01-06", "2030-02-01", "2030-02-02", "2030-02-03", "2030-02-04"]
	var kinds := ["cash", "diamonds", "cash", "key", "cash", "diamonds", "cash"]
	var amounts := [100, 5, 200, 1, 300, 10, 500]
	for i in range(7):
		var reward: Dictionary = gs.claim_daily_reward(dates[i])
		check(not reward.is_empty() and int(reward.day) == i + 1 and String(reward.kind) == kinds[i] and int(reward.amount) == amounts[i], "exact schedule and order at Day %d, including skipped dates" % (i + 1))
		var c: int = gs.cash; var g: int = gs.gems; var k: int = gs.keys_collected
		check(gs.daily_reward_index == (i + 1) % 7 and gs.last_daily_reward_day == dates[i], "Day %d advances exactly one step" % (i + 1))
		check(gs.claim_daily_reward(dates[i]).is_empty() and gs.cash == c and gs.gems == g and gs.keys_collected == k, "Day %d cannot be claimed twice" % (i + 1))
		var stored: Dictionary = gs._read_json(gs.SAVE_PATH)
		check(int(stored.daily_reward_index) == (i + 1) % 7 and String(stored.last_daily_reward_day) == dates[i] and int(stored.cash) == c and int(stored.gems) == g and int(stored.keys_collected) == k, "Day %d balance and gate are in the same saved object" % (i + 1))
		gs.load_game()
		check(gs.daily_reward_index == (i + 1) % 7 and gs.last_daily_reward_day == dates[i] and gs.cash == c and gs.gems == g and gs.keys_collected == k, "Day %d survives restart" % (i + 1))
		check(gs.last_wheel_day == "2029-12-31", "Day %d does not consume the wheel" % (i + 1))
	check(gs.cash == 2100 and gs.gems == 35 and gs.keys_collected == 1, "seven-day totals are 1100 cash, 15 diamonds and one key")
	check(gs.claim_daily_reward("2030-02-03").is_empty() and gs.claim_daily_reward("2030-02-04").is_empty(), "clock rollback and same-day repeats do not regrant")
	check(not gs.can_claim_daily_reward("2030-02-30") and gs.claim_daily_reward("invalid").is_empty(), "invalid calendar dates cannot claim")
	var repeated: Dictionary = gs.claim_daily_reward("2030-02-05")
	check(int(repeated.get("day", 0)) == 1 and gs.cash == 2200 and gs.daily_reward_index == 1, "cycle repeats from Day 1")

	# Day 4 can complete a locker, or be safely held in the existing reserve.
	gs.daily_reward_index = 3; gs.last_daily_reward_day = "2031-01-01"
	gs.keys_collected = 2; gs.key_reserve = 0; gs.locker_board = {}; gs.save_game()
	var completed: Dictionary = gs.claim_daily_reward("2031-01-02")
	check(int(completed.get("day", 0)) == 4 and gs.keys_collected == 0 and gs.locker_ready() and gs.key_reserve == 0, "third daily key creates an eligible locker")
	var board: Dictionary = gs.locker_board.duplicate(true)
	var stored_board: Dictionary = gs._read_json(gs.SAVE_PATH)
	check(gs._validated_locker_board(stored_board.locker_board) == board and stored_board.last_daily_reward_day == "2031-01-02" and int(stored_board.daily_reward_index) == 4, "new locker and claim gate commit together")
	gs.load_game()
	check(gs.locker_board == board and gs.claim_daily_reward("2031-01-02").is_empty(), "new locker and once-only claim survive restart")
	gs.daily_reward_index = 3; gs.last_daily_reward_day = "2032-01-01"; gs.key_reserve = 8; gs.save_game()
	board = gs.locker_board.duplicate(true)
	completed = gs.claim_daily_reward("2032-01-02")
	check(int(completed.get("day", 0)) == 4 and gs.locker_board == board and gs.key_reserve == 9, "pending locker routes daily key into reserve")
	gs.load_game()
	check(gs.key_reserve == 9 and gs.locker_board == board and gs.last_daily_reward_day == "2032-01-02", "reserve and gate persist together")
	gs.daily_reward_index = 3; gs.last_daily_reward_day = "2033-01-01"; gs.key_reserve = gs.KEY_RESERVE_LIMIT; gs.save_game()
	var capped_file := FileAccess.get_file_as_string(gs.SAVE_PATH)
	check(gs.claim_daily_reward("2033-01-02").is_empty() and gs.key_reserve == gs.KEY_RESERVE_LIMIT and gs.daily_reward_index == 3 and gs.last_daily_reward_day == "2033-01-01" and FileAccess.get_file_as_string(gs.SAVE_PATH) == capped_file, "full reserve never loses or marks a daily key claimed")
	gs.key_reserve -= 1
	check(not gs.claim_daily_reward("2033-01-02").is_empty() and gs.key_reserve == gs.KEY_RESERVE_LIMIT, "key can be claimed after reserve space is available")

	# A failed single save must roll back wallet, day, step, count, reserve and
	# even a newly generated board. The previous on-disk bytes remain untouched.
	var tmp_path := ProjectSettings.globalize_path(gs.SAVE_PATH + ".tmp")
	for step in [0, 1, 3, 30]:
		gs.cash = 1000; gs.gems = 50; gs.key_reserve = 0
		gs.locker_board = {}; gs.keys_collected = 2; gs.daily_reward_index = 3 if step == 30 else step
		if step == 30:
			gs._make_locker_board(4); gs.locker_board.eligible = true; gs.keys_collected = 0; gs.key_reserve = 5
		gs.last_daily_reward_day = "2034-01-01"
		check(gs.save_game(), "failure fixture %d saved" % step)
		var before_file := FileAccess.get_file_as_string(gs.SAVE_PATH)
		var before_board: Dictionary = gs.locker_board.duplicate(true)
		var before_count: int = gs.keys_collected; var before_reserve: int = gs.key_reserve; var before_step: int = gs.daily_reward_index
		check(DirAccess.make_dir_absolute(tmp_path) == OK, "failure fixture %d obstructs temp file" % step)
		print("EXPECTING synthetic save error: daily reward rollback ", step)
		var result: Dictionary = gs.claim_daily_reward("2034-01-02")
		check(result.is_empty() and gs.cash == 1000 and gs.gems == 50 and gs.keys_collected == before_count and gs.key_reserve == before_reserve and gs.locker_board == before_board and gs.daily_reward_index == before_step and gs.last_daily_reward_day == "2034-01-01", "failure fixture %d restores all in-memory fields" % step)
		check(FileAccess.get_file_as_string(gs.SAVE_PATH) == before_file, "failure fixture %d leaves disk unchanged" % step)
		check(DirAccess.remove_absolute(tmp_path) == OK, "failure fixture %d removed" % step)
		gs.load_game()
		check(gs.cash == 1000 and gs.gems == 50 and gs.keys_collected == before_count and gs.key_reserve == before_reserve and gs.locker_board == before_board and gs.daily_reward_index == before_step and gs.last_daily_reward_day == "2034-01-01", "failure fixture %d remains unchanged after reload" % step)
	gs.locker_board = {}; gs.keys_collected = 0; gs.key_reserve = 0
	gs.cash = 9223372036854775807; gs.daily_reward_index = 0; gs.last_daily_reward_day = "2035-01-01"
	check(gs.claim_daily_reward("2035-01-02").is_empty() and gs.cash == 9223372036854775807 and gs.daily_reward_index == 0, "wallet overflow cannot advance the claim")

	# Exercise the real home controls and both purchase and refill flows.
	gs.cash = 1000; gs.gems = 10; gs.current_level = 4; gs.pending_bonus_level = 0
	gs.daily_reward_index = 0; gs.last_daily_reward_day = ""; gs.last_wheel_day = "2000-01-01"
	gs.standard_unlocks = {"standard":true}; gs.superior_unlocks = {}; gs.weapon_unlocks = {"energy_sword":true}
	gs.sound_enabled = false; gs.save_game(); Choice.save_selection("standard", "energy_sword")
	root.size = Vector2i(720, 1280)
	var home: Control = load("res://scenes/home/home.tscn").instantiate()
	root.add_child(home); current_scene = home; await wait_frames()
	check(home.find_child("SelectedHomeConcept",true,false).texture.resource_path.ends_with("blue_skull_background.png"), "home uses the supplied blue reference direction")
	check(home.hero_stage.texture.resource_path.ends_with("character_platform.png") and home.card_art.get_child_count() > 0, "gold platform and animated selected character are separate")
	var start := home.find_child("StartGameButton",true,false) as Button
	check(start != null and start.size == Vector2(496,140) and (start.get_theme_stylebox("normal") as StyleBoxFlat).bg_color == Color("ffbf35"), "old Start Game style and touch area stay intact")
	check(home.find_child("CurrentLevelLabel",true,false).text == "LEVEL 4", "old Start Game button retains live level")
	check(home.find_child("DailyRewardsButton",true,false) != null and home.daily_badge.visible, "independent gift and available badge appear on home")
	for name in ["KnivesButton", "WheelButton", "ShopButton"]:
		var b := home.find_child(name,true,false) as Button
		check(b != null and b.size == Vector2(148,132), name + " remains compact and tappable")
	for viewport in [Vector2i(320,568), Vector2i(360,640), Vector2i(720,1280), Vector2i(720,1600), Vector2i(900,500)]:
		root.size = viewport; await wait_frames()
		var stage := Rect2(home.hero_stage.position, home.hero_stage.size)
		var gift := Rect2(home.daily_button.position, home.daily_button.size)
		check(not stage.intersects(gift), str(viewport) + " stage never covers Daily Rewards")
		check(home.change_button.get_global_rect().grow(0.1).encloses(home.card_art.get_global_rect()), str(viewport) + " the full animated preview remains tappable")
		check(Rect2(Vector2.ZERO,Vector2(720,home.design_h)).encloses(gift), str(viewport) + " Daily Rewards is in the safe home design")
		check(home.mission_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER, str(viewport) + " missions remain scrollable without arrows")
		if viewport == Vector2i(720,1600):
			await tap(home.daily_button)
			check(home.overlay != null and home.overlay.name == "DailyRewardsOverlay", "Daily Rewards stays tappable above the character touch frame on tall screens")
			home._close_overlay(); await wait_frames()
	root.size = Vector2i(720,1280); await wait_frames()
	await tap(home.daily_button)
	check(home.overlay != null and home.overlay.name == "DailyRewardsOverlay" and home.find_child("DailyRewardsGrid",true,false).get_child_count() == 7, "real touch opens the separate seven-day screen")
	var claim := home.find_child("DailyClaimButton",true,false) as Button
	check(claim != null and not claim.disabled and claim.text == "CLAIM DAY 1", "fresh Day 1 is claimable")
	var before_ui_cash: int = gs.cash
	if claim != null: await tap(claim)
	check(gs.cash == before_ui_cash + 100 and gs.daily_reward_index == 1 and not gs.last_daily_reward_day.is_empty(), "real touch claims Day 1 once")
	check(claim.disabled and home.find_child("DailyDayState",true,false).text == "CLAIMED" and not home.daily_badge.visible, "claim visibly marks Day 1 and disables another claim")
	if claim != null: claim.pressed.emit(); claim.pressed.emit()
	check(gs.cash == before_ui_cash + 100 and gs.daily_reward_index == 1 and gs.can_spin_wheel(), "duplicate signals cannot repay or use the separate wheel")
	gs.load_game(); home._close_overlay(); await wait_frames(); home._open_daily_rewards(); await wait_frames()
	check(home.find_child("DailyClaimButton",true,false).disabled and gs.cash == before_ui_cash + 100, "reopening and reloading preserve the day gate")
	home._close_overlay(); await wait_frames()
	gs.daily_reward_index = 1; gs.last_daily_reward_day = "9999-01-01"
	home._open_daily_rewards(); await wait_frames()
	check(home.find_child("DailyClaimButton",true,false).disabled and home.find_child("DailyClaimButton",true,false).text == "CHECK DEVICE DATE" and home.find_child("DailyRewardsStatus",true,false).text.contains("earlier"), "a backwards device clock is explained instead of silently regranting")
	home._close_overlay(); await wait_frames()
	gs.daily_reward_index = 3; gs.last_daily_reward_day = "2000-01-01"; gs._make_locker_board(77); gs.locker_board.eligible = true; gs.key_reserve = gs.KEY_RESERVE_LIMIT
	home._open_daily_rewards(); await wait_frames()
	check(home.find_child("DailyClaimButton",true,false).disabled and home.find_child("DailyRewardsStatus",true,false).text.contains("reserve is full") and gs.daily_reward_index == 3, "a full key reserve is clearly explained without consuming Day 4")
	gs.locker_board = {}; gs.key_reserve = 0
	home._close_overlay(); await wait_frames()
	gs.daily_reward_index = 3; gs.last_daily_reward_day = "2000-01-01"; gs.keys_collected = 2; gs.save_game()
	home._open_daily_rewards(); await wait_frames(); home._claim_daily_reward(); await wait_frames()
	check(gs.locker_ready() and home.active_locker == null and home.overlay.name == "DailyRewardsOverlay", "earned locker waits until the daily reward screen closes")
	home._close_overlay(); await wait_frames()
	check(is_instance_valid(home.active_locker), "earned locker appears after closing Daily Rewards")
	if is_instance_valid(home.active_locker): home.active_locker.queue_free(); home.active_locker = null
	gs.locker_board = {}; gs.keys_collected = 0; gs.key_reserve = 0; gs.daily_reward_index = 0; gs.last_daily_reward_day = ""; gs.save_game()
	gs.cash = 10; home._open_assassins("standard"); await wait_frames(); home._confirm_standard("shadow"); await wait_frames()
	var dialog = home.find_child("StandardPurchaseConfirmation",true,false)
	var buy = dialog.find_child("ConfirmPurchase",true,false) if dialog != null else null
	var explain = dialog.find_child("PurchaseExplanation",true,false) if dialog != null else null
	check(dialog != null and dialog.get_meta("purchase_design") == "blue-item-confirmation-10" and buy != null and buy.disabled and explain.text.contains("Not enough cash"), "short balance still shows the approved blue character design")
	if dialog != null: dialog.emit_signal("canceled")
	await wait_frames(); gs.gems = 1; home._open_assassins("superior"); await wait_frames(); home._confirm_superior("crimson_blade"); await wait_frames()
	dialog = home.find_child("SuperiorPurchaseConfirmation",true,false)
	buy = dialog.find_child("ConfirmPurchase",true,false) if dialog != null else null
	explain = dialog.find_child("PurchaseExplanation",true,false) if dialog != null else null
	check(dialog != null and buy != null and buy.disabled and explain.text.contains("Not enough diamonds"), "short balance still shows the approved blue superior design")
	if dialog != null: dialog.emit_signal("canceled")
	await wait_frames(); home._open_knives(); await wait_frames(); home._confirm_weapon("knife"); await wait_frames()
	dialog = home.find_child("WeaponPurchaseConfirmation",true,false)
	buy = dialog.find_child("ConfirmPurchase",true,false) if dialog != null else null
	check(dialog != null and buy != null and buy.disabled and dialog.find_child("PurchaseWeaponArtwork",true,false).texture == Choice.weapon_icon("knife"), "short balance still shows the selected weapon in the blue design")
	if dialog != null: dialog.emit_signal("canceled")
	await wait_frames(); gs.cash = 1000; var previous_smoke: int = gs.peak_skill_count("smoke")
	home._buy_peak_skill("smoke"); await wait_frames()
	check(gs.cash == 925 and gs.peak_skill_count("smoke") == previous_smoke + 1 and home.find_child("SkillPurchaseConfirmation",true,false) == null, "Peak Skill refills remain immediate")
	home.queue_free(); await wait_frames()
	print("HOME / DAILY REWARDS 10: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
