extends SceneTree
## Refresh 14 UI / transaction tests. All user data must be disposable.
## Synthetic desktop touches are not an Android-device test.
const Choice := preload("res://scripts/game/ten_character_selection.gd")
const Rig := preload("res://scripts/game/ten_character_player.gd")
var checks := 0
var failures := 0

func _init() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: ", message)
func frames() -> void:
	await process_frame; await process_frame; await process_frame
func button(parent: Node, name: String) -> Button:
	return parent.find_child(name, true, false) as Button
func point(control: Control) -> Vector2:
	return root.get_stretch_transform() * control.get_global_rect().get_center()
func physical_size(control: Control) -> Vector2:
	var transform := root.get_stretch_transform() * control.get_global_transform()
	return Vector2(transform.basis_xform(Vector2(control.size.x, 0)).length(), transform.basis_xform(Vector2(0, control.size.y)).length())
func tap_at(at: Vector2) -> void:
	var event := InputEventScreenTouch.new(); event.index = 0; event.position = at; event.pressed = true
	Input.parse_input_event(event); await process_frame
	event = InputEventScreenTouch.new(); event.index = 0; event.position = at; event.pressed = false
	Input.parse_input_event(event); await frames()
func tap(control: Control) -> void:
	await tap_at(point(control))
func swipe_at(at: Vector2, delta: Vector2) -> void:
	var down := InputEventScreenTouch.new(); down.index = 0; down.position = at; down.pressed = true
	Input.parse_input_event(down); await process_frame
	for i in range(1, 7):
		var drag := InputEventScreenDrag.new(); drag.index = 0; drag.position = at + delta * float(i) / 6.0; drag.relative = delta / 6.0
		Input.parse_input_event(drag); await process_frame
	var up := InputEventScreenTouch.new(); up.index = 0; up.position = at + delta; up.pressed = false
	Input.parse_input_event(up); await frames()
func visible_art_size(icon: TextureRect) -> Vector2:
	var texture_size := icon.texture.get_size()
	var used := icon.texture.get_image().get_used_rect()
	var scale_factor := minf(icon.size.x / texture_size.x, icon.size.y / texture_size.y)
	return Vector2(used.size) * scale_factor
func clear_notice(home: Node, name: String) -> void:
	var notice := home.find_child(name, true, false) as AcceptDialog
	if notice != null:
		notice.confirmed.emit()
	await frames()

func run() -> void:
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing Refresh 14 test outside disposable user data"); quit(1); return
	root.size = Vector2i(720, 1280)
	var gs = root.get_node("GameState")
	gs.sound_enabled = false; gs.haptics_enabled = false
	gs.cash = 10000; gs.gems = 30; gs.current_level = 1; gs.unlocked_level = 1
	gs.pending_bonus_level = 0; gs.active_bonus_level = 0
	gs.keys_collected = 0; gs.key_reserve = 0; gs.locker_board = {}
	gs.peak_stock = {"grenade":7, "smoke":5}
	gs.peak_capacity_level = {"grenade":1, "smoke":1}; gs.peak_coverage_level = {"grenade":1, "smoke":1}
	gs.standard_unlocks = {"standard":true}; gs.superior_unlocks = {}; gs.weapon_unlocks = {"energy_sword":true}
	check(gs.save_game(), "synthetic UI fixture saves")
	var home = load("res://scenes/home/home.tscn").instantiate(); root.add_child(home); current_scene = home; await frames()
	home._open_knives(); await frames()
	for names in [["GrenadeSkillCard", "OpenGrenadeUpgrade", "BuyGrenade"], ["SmokeSkillCard", "OpenSmokeUpgrade", "BuySmoke"]]:
		var card := home.find_child(names[0], true, false) as Control
		var upgrade := button(home, names[1]); var refill := button(home, names[2])
		check(card != null and upgrade != null and refill != null, names[0] + " exposes an upgrade and refill")
		if card != null and upgrade != null and refill != null:
			check(card.get_global_rect().grow(1).encloses(upgrade.get_global_rect()) and card.get_global_rect().grow(1).encloses(refill.get_global_rect()), names[0] + " actions fit their card")
			check(refill.get_global_rect().position.x >= upgrade.get_global_rect().end.x and not refill.get_global_rect().intersects(upgrade.get_global_rect()), names[0] + " refill is separately tappable on the right")
	check(button(home, "GrenadeCarryUpgrade") == null and button(home, "SmokeAreaUpgrade") == null, "permanent upgrade actions appear only inside their modal")

	# Scrolling from an action must not open or buy; a deliberate subsequent tap works.
	var before: int = gs.cash
	await swipe_at(point(button(home, "OpenGrenadeUpgrade")), Vector2(0, -180))
	check(not is_instance_valid(home.peak_upgrade_modal) and gs.cash == before, "a swipe beginning on Upgrade neither opens nor spends")
	await create_timer(0.32).timeout
	home.collection_scroll.scroll_vertical = 0; await frames()
	await tap(button(home, "OpenGrenadeUpgrade"))
	check(is_instance_valid(home.peak_upgrade_modal) and button(home, "GrenadeCarryUpgrade") != null and button(home, "GrenadeAreaUpgrade") != null, "deliberate tap opens grenade upgrades")
	# Exact amounts are independently covered by refresh13_logic_test.
	var carry_price: int = gs.peak_upgrade_price("grenade", "capacity")
	check(button(home, "GrenadeCarryUpgrade").text == str(carry_price) and button(home, "GrenadeAreaUpgrade").text == str(gs.peak_upgrade_price("grenade", "coverage")), "first grenade prices match the active chapter")

	# Layout directly against insets and screen sizes. Touch targets are measured
	# in screen pixels at common portrait device dimensions, not design units.
	for safe: Rect2 in [Rect2(0,0,720,1280), Rect2(14,40,690,1180), Rect2(10,10,320,568), Rect2(8,9,900,480)]:
		home._layout_peak_upgrade(safe)
		var stage: Control = home.peak_upgrade_stage
		var bounds := Rect2(stage.position, stage.size * stage.scale)
		check(safe.grow(0.5).encloses(bounds), "upgrade modal fits safe rectangle " + str(safe))
	for size: Vector2i in [Vector2i(320,568), Vector2i(360,640), Vector2i(720,1280)]:
		root.size = size; await frames(); home._fit(); await frames()
		var safe := ScreenUtil.safe_rect(root)
		var stage: Control = home.peak_upgrade_stage
		check(safe.grow(0.5).encloses(Rect2(stage.position, stage.size * stage.scale)), str(size) + " modal remains inside actual safe area")
		for name in ["ClosePeakUpgrade", "GrenadeCarryUpgrade", "GrenadeAreaUpgrade"]:
			var px := physical_size(button(home, name))
			check(px.x >= 42.0 and px.y >= 42.0, str(size) + " " + name + " has a usable touch target: " + str(px))
	root.size = Vector2i(720,1280); await frames(); home._fit(); await frames()
	var scroll_before: int = home.collection_scroll.scroll_vertical
	var panel: Control = home.peak_upgrade_stage
	var inside: Vector2 = root.get_stretch_transform() * (panel.get_global_transform() * Vector2(180, 140))
	await swipe_at(inside, Vector2(0,-65))
	check(is_instance_valid(home.peak_upgrade_modal) and home.collection_scroll.scroll_vertical == scroll_before, "a swipe inside a modal does not scroll the gallery behind it")
	# Tap the background exactly over the underlying gallery close button.
	var under_close := point(button(home, "CloseSelection"))
	await tap_at(under_close)
	check(not is_instance_valid(home.peak_upgrade_modal) and is_instance_valid(home.overlay), "backdrop closes only the popup and cannot click through to the gallery")

	await tap(button(home, "OpenGrenadeUpgrade"))
	before = gs.cash; var stock: int = gs.peak_skill_count("grenade")
	await tap(button(home, "GrenadeCarryUpgrade"))
	check(gs.cash == before - carry_price and gs.peak_upgrade_level("grenade", "capacity") == 2 and gs.peak_skill_count("grenade") == stock, "first real upgrade tap saves exactly one transaction")
	var next_price: int = gs.peak_upgrade_price("grenade", "capacity")
	check(button(home, "GrenadeCarryUpgrade").text == str(next_price) and home.find_child("PeakUpgradeWallet", true, false).text.contains(str(gs.cash)), "reopened popup shows the next price and updated wallet")
	var old_button := button(home, "GrenadeCarryUpgrade")
	before = gs.cash; old_button.pressed.emit(); old_button.pressed.emit(); await frames()
	check(gs.cash == before - next_price and gs.peak_upgrade_level("grenade", "capacity") == 3, "duplicate old button signal cannot purchase twice")
	check(button(home, "GrenadeCarryUpgrade").disabled and button(home, "GrenadeCarryUpgrade").text == "MAX", "MAX is clearly disabled")
	gs.load_game()
	check(gs.peak_upgrade_level("grenade", "capacity") == 3 and gs.peak_skill_count("grenade") == stock, "upgraded level and reserve survive reload")
	# Android back is routed to the modal first; a second back closes the gallery.
	home.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); await frames()
	check(not is_instance_valid(home.peak_upgrade_modal) and is_instance_valid(home.overlay), "Android back dismisses only the popup first")
	home.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); await frames()
	check(not is_instance_valid(home.overlay), "second Android back dismisses the gallery")

	gs.cash = 0; gs.peak_capacity_level.smoke = 1; gs.peak_coverage_level.smoke = 1; gs.save_game()
	home._open_knives(); await frames(); await tap(button(home, "OpenSmokeUpgrade"))
	check(button(home, "SmokeCarryUpgrade").disabled and button(home, "SmokeAreaUpgrade").disabled and button(home, "SmokeCarryUpgrade").text == str(gs.peak_upgrade_price("smoke", "capacity")) and button(home, "SmokeAreaUpgrade").text == str(gs.peak_upgrade_price("smoke", "coverage")), "insufficient funds disable both priced smoke upgrades")
	await tap(button(home, "SmokeCarryUpgrade")); check(gs.cash == 0 and gs.peak_upgrade_level("smoke", "capacity") == 1, "disabled upgrade cannot spend or advance")
	home._close_overlay(); await frames()

	# Disk failures show an actionable message, do not change the old save,
	# and allow the same exact purchase to be retried after storage recovers.
	gs.cash = 6000; gs.peak_capacity_level.grenade = 1; gs.peak_coverage_level.grenade = 1; gs.save_game()
	home._open_knives(); await frames(); await tap(button(home, "OpenGrenadeUpgrade"))
	var obstruction := ProjectSettings.globalize_path(gs.SAVE_PATH + ".tmp")
	var saved := FileAccess.get_file_as_string(gs.SAVE_PATH)
	check(DirAccess.make_dir_absolute(obstruction) == OK, "upgrade-failure obstruction created")
	print("EXPECTING synthetic save error: Refresh 14 upgrade button")
	await tap(button(home, "GrenadeCarryUpgrade"))
	check(home.find_child("SkillUpgradeSaveError", true, false) != null and gs.cash == 6000 and gs.peak_upgrade_level("grenade", "capacity") == 1 and FileAccess.get_file_as_string(gs.SAVE_PATH) == saved, "failed upgrade stays in popup with a visible error and unchanged save")
	check(DirAccess.remove_absolute(obstruction) == OK, "upgrade-failure obstruction removed")
	await clear_notice(home, "SkillUpgradeSaveError")
	await tap(button(home, "GrenadeCarryUpgrade"))
	check(gs.cash == 6000 - carry_price and gs.peak_upgrade_level("grenade", "capacity") == 2, "same upgrade succeeds after the synthetic error clears")
	home._close_peak_upgrade(); await frames()
	before = gs.cash; stock = gs.peak_skill_count("smoke")
	await tap(button(home, "BuySmoke"))
	check(gs.cash == before - 75 and gs.peak_skill_count("smoke") == stock + 1, "right-side smoke refill still adds one for 75 cash")
	before = gs.cash; stock = gs.peak_skill_count("grenade")
	await tap(button(home, "BuyGrenade"))
	check(gs.cash == before - 100 and gs.peak_skill_count("grenade") == stock + 1, "right-side grenade refill still adds one for 100 cash")
	root.size = Vector2i(320,568); await frames()
	for name in ["OpenGrenadeUpgrade", "BuyGrenade", "OpenSmokeUpgrade", "BuySmoke"]:
		var px := physical_size(button(home, name))
		check(px.x >= 42.0 and px.y >= 42.0, "320-wide " + name + " has a usable touch target: " + str(px))
	root.size = Vector2i(720,1280); await frames()
	home._close_overlay(); await frames(); home._open_shop(); await frames()
	var key_card = home.find_child("ShopKeysInfo", true, false)
	var cash_card = home.find_child("ShopCashInfo", true, false)
	var gem_card = home.find_child("ShopDiamondsInfo", true, false)
	var key_icon := key_card.find_child("RewardArtwork", true, false) as TextureRect
	var cash_icon := cash_card.find_child("RewardArtwork", true, false) as TextureRect
	var gem_icon := gem_card.find_child("RewardArtwork", true, false) as TextureRect
	var key_size := visible_art_size(key_icon); var cash_size := visible_art_size(cash_icon); var gem_size := visible_art_size(gem_icon)
	check(key_icon.texture.resource_path == "res://assets/ui/v72/key.png" and key_card.find_child("RotatingRewardLights", true, false) != null, "Shop keeps canonical key and independent rays")
	check(key_size.y <= cash_size.y * 1.10 and key_size.y <= gem_size.y * 1.10 and key_size.x < cash_size.x and key_size.x < gem_size.x, "key visible art is balanced against cash and diamonds: " + str([key_size,cash_size,gem_size]))
	home._close_overlay(); await frames()

	# Use genuine touch events on a fixed synthetic board, including failure,
	# restart, choice of its saved character slot and failed/successful Continue.
	gs.cash = 5000; gs.gems = 30; gs.keys_collected = 0; gs.key_reserve = 0; gs.superior_unlocks = {}
	gs.locker_board = {"reward_version":2,"character_id":"crimson_blade","character_slot":4,"amounts":[5,6,7,8,9,10,11,12,13],"opened":[],"eligible":true}; gs.save_game()
	var Locker = load("res://scripts/ui/locker_rewards.gd")
	var ui = Locker.new(); root.add_child(ui); await frames()
	check(ui.buttons.size() == 9 and ui.buttons.all(func(b): return not b.disabled) and ui.used_key_overlays.all(func(k): return not k.visible), "new board has nine live choices and three unused keys")
	saved = FileAccess.get_file_as_string(gs.SAVE_PATH)
	check(DirAccess.make_dir_absolute(obstruction) == OK, "locker-failure obstruction created")
	print("EXPECTING synthetic save error: Refresh 14 locker reveal")
	await tap(ui.buttons[0])
	check(gs.gems == 30 and gs.locker_board.opened.is_empty() and not ui.buttons[0].disabled and ui.status.text.contains("Could not save") and FileAccess.get_file_as_string(gs.SAVE_PATH) == saved, "failed reveal does not give or display a reward and remains retryable")
	check(DirAccess.remove_absolute(obstruction) == OK, "locker-failure obstruction removed")
	await tap(ui.buttons[0]); check(gs.gems == 35 and gs.locker_board.opened.size() == 1 and ui.buttons[0].disabled and ui.used_key_overlays[0].visible, "first real locker touch saves five diamonds and uses one key")
	await tap(ui.buttons[0]); check(gs.gems == 35 and gs.locker_board.opened.size() == 1, "opened locker cannot pay twice")
	var saved_board: Dictionary = gs.locker_board.duplicate(true)
	ui.queue_free(); await frames(); gs.load_game()
	ui = Locker.new(); root.add_child(ui); await frames()
	check(gs.locker_board == saved_board and ui.buttons[0].disabled and not ui.done.visible and ui.remaining.text.begins_with("2 PICK"), "partial board resumes without changing its rewards")
	await tap(ui.buttons[4]); check(gs.is_superior_unlocked("crimson_blade") and gs.locker_board.opened.size() == 2, "saved character slot unlocks the actual featured Superior")
	await tap(ui.buttons[2]); check(gs.gems == 42 and gs.locker_board.opened.size() == 3 and ui.done.visible and ui.buttons.all(func(b): return b.disabled), "third choice saves its original reward and stops further picks")
	saved = FileAccess.get_file_as_string(gs.SAVE_PATH)
	check(DirAccess.make_dir_absolute(obstruction) == OK, "continue-failure obstruction created")
	print("EXPECTING synthetic save error: Refresh 14 locker continue")
	await tap(ui.done)
	check(gs.locker_pending() and gs.locker_board.opened.size() == 3 and ui.status.text.contains("Could not save") and FileAccess.get_file_as_string(gs.SAVE_PATH) == saved, "failed Continue leaves all prizes and the complete board intact")
	check(DirAccess.remove_absolute(obstruction) == OK, "continue-failure obstruction removed")
	await tap(ui.done); gs.load_game()
	check(not gs.locker_pending() and gs.gems == 42 and gs.is_superior_unlocked("crimson_blade"), "Continue succeeds on retry and all exact rewards persist")

	# Pre-update partial boards still show and grant their saved legacy Elite.
	gs.unlocked_assassins = {"ronin":true,"legacy_custom":true}
	gs.locker_board = {"character_slot":4,"amounts":[5,6,7,8,9,10,11,12,13],"opened":[{"index":0,"kind":"diamonds","amount":5}],"eligible":true}
	gs.save_game(); gs.load_game(); ui = Locker.new(); root.add_child(ui); await frames()
	check(ui.feature_name.text == "ELITE" and ui.buttons[0].disabled and ui.remaining.text.begins_with("2 PICK"), "saved legacy board resumes with original Elite and one paid choice")
	await tap(ui.buttons[4]); gs.load_game()
	check(gs.is_unlocked(gs.VAULT_CHARACTER) and bool(gs.unlocked_assassins.get("legacy_custom",false)) and gs.locker_board.opened.size() == 2, "legacy touch awards Elite and preserves unrelated unlocks")
	ui.queue_free(); await frames(); home.queue_free(); await frames()

	# Verify both feet follow the same opposing running phase for every Superior.
	for id in Choice.SUPERIOR_LOOKS:
		var actor = Rig.new(); root.add_child(actor); actor.setup(id, "player"); actor.set_process(false); actor.set_moving(true)
		actor.pose16.gait_blend = 1.0; actor.pose16.stride_phase = PI * 0.5; actor._process(0.0)
		var a_first: Vector2 = actor.leg_a.position; var b_first: Vector2 = actor.leg_b.position
		actor.pose16.stride_phase = PI * 1.5; actor._process(0.0)
		var a_opposite: Vector2 = actor.leg_a.position; var b_opposite: Vector2 = actor.leg_b.position
		check(a_first.x < a_opposite.x and b_first.x > b_opposite.x and is_equal_approx(a_opposite.x-a_first.x,b_first.x-b_opposite.x), id + " has an equal opposing alternating gait")
		check(actor.leg_a.visible and actor.leg_b.visible and actor.ankle_a.visible and actor.ankle_b.visible, id + " uses both costume-coordinated legs")
		actor.free()
	print("REFRESH 14 UI / LOCKER / GAIT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
