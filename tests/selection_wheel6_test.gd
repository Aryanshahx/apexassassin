extends SceneTree
## Reference wheel, compact currency art and modal purchase behavior. All
## currency and purchases here use disposable synthetic saves only.
const Choice := preload("res://scripts/game/ten_character_selection.gd")
const CASH := preload("res://assets/ui/shop/shop_foreground_cash.png")
const DIAMOND := preload("res://assets/ui/shop/shop_foreground_diamond.png")
var checks := 0
var failures := 0
func _init() -> void: call_deferred("_run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", message)
func _wait() -> void:
	await process_frame; await process_frame; await process_frame
func _run() -> void:
	# This isolated fixture exercises permanent purchases with free access off.
	Choice.expanded_roster = false
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing wheel6 test outside disposable user data"); quit(1); return
	var gs = root.get_node("GameState")
	gs.sound_enabled = false; gs.haptics_enabled = false; gs.locker_board = {}
	gs.cash = 10000; gs.gems = 1000; gs.last_wheel_day = "2000-01-01"; gs.last_wheel_result = {}
	gs.standard_unlocks = {"standard":true}; gs.superior_unlocks = {}; gs.weapon_unlocks = {"energy_sword":true}
	gs.save_game(); Choice.save_selection("standard", "energy_sword")
	# Square derivatives are cropped/resized from the exact Shop foreground
	# art. Legacy paths are intentionally shared by HUD, loot, wheel and rewards.
	check(FileAccess.get_sha256("res://assets/ui/shop/shop_foreground_cash.png") == "c4a049515206a99133ca33a94194e32661e5473ab3fa80fdd871a1a0b7c1442b", "original Shop cash art unchanged")
	check(FileAccess.get_sha256("res://assets/ui/shop/shop_foreground_diamond.png") == "1190bae36691d6e5b2c32d4c45f17f948ffbdfca9ab116f23306172079374e97", "original Shop diamond art unchanged")
	check(FileAccess.get_sha256("res://assets/ui/cash.png") == "a4002c2a44a0398b34337527d455b790cf42b95079cd81b74e82c45e7e328bcb", "legacy cash uses Shop-derived art")
	check(FileAccess.get_sha256("res://assets/ui/gem.png") == "62a471f17465ab11aeb75c58e64df945874593e2e0aafd597da0726c89321e90", "legacy diamond uses Shop-derived art")
	check(FileAccess.get_sha256("res://assets/ui/gem_drop.png") == "8642f25ac7039dc400a57988efd9170b3151cccbe82b6007c6e7374f829fba17", "in-level diamond drop uses Shop-derived art")
	var expected := [
		{"kind":"cash", "amount":50, "weight":22}, {"kind":"gems", "amount":10, "weight":18},
		{"kind":"cash", "amount":100, "weight":18}, {"kind":"gems", "amount":20, "weight":12},
		{"kind":"cash", "amount":150, "weight":12}, {"kind":"gems", "amount":30, "weight":8},
		{"kind":"cash", "amount":250, "weight":7}, {"kind":"gems", "amount":60, "weight":3},
	]
	check(gs.WHEEL_PRIZES == expected, "all eight prize amounts, order and weights remain unchanged")
	var wheel = load("res://scripts/ui/lucky_wheel.gd").new(); root.add_child(wheel); await _wait()
	check(wheel.find_child("WheelBlueSkullBackground", true, false) != null and wheel.find_child("WheelTitlePlaque", true, false) != null, "wheel uses full-screen skull pattern and glossy title")
	check(wheel.find_child("CloseWheelButton", true, false) != null and wheel.spin_btn.text == "SPIN" and wheel.note_lbl.text == "ONE FREE SPIN EVERY DAY", "red close, free spin and daily note exist")
	check(not wheel.spin_btn.disabled and wheel.pointer.visible and wheel.spin_audio.stream != null, "new spin and its original audio are available")
	for i in range(8):
		check(wheel._segment_under_pointer(wheel._segment_angle(i)) == i, "segment %d aligns exactly with its prize" % i)
	for area: Rect2 in [Rect2(12, 50, 296, 508), Rect2(0, 0, 720, 1280), Rect2(20, 70, 680, 1450), Rect2(10, 10, 880, 480)]:
		ScreenUtil.fit_container(wheel.safe_center, area); await _wait()
		var stage := wheel.find_child("WheelPortraitStage", true, false) as Control
		var title := wheel.find_child("WheelTitlePlaque", true, false) as Control
		var close := wheel.find_child("CloseWheelButton", true, false) as Control
		check(area.grow(1.1).encloses(stage.get_global_rect()), str(area) + " portrait wheel fits safe area")
		check(area.grow(1.1).encloses(title.get_global_rect()) and area.grow(1.1).encloses(close.get_global_rect()) and area.grow(1.1).encloses(wheel.spin_btn.get_global_rect()), str(area) + " interactive controls remain safe")
	wheel.queue_free(); await _wait()
	var home: Control = load("res://scenes/home/home.tscn").instantiate()
	root.add_child(home); current_scene = home; await _wait()
	home._open_assassins("standard"); await _wait()
	check(home.find_child("CharacterCollectionBackdrop", true, false) == null, "character grid has no translucent dark sheet")
	home._confirm_standard("shadow"); await _wait()
	var dialog = home.find_child("StandardPurchaseConfirmation", true, false)
	check(dialog != null and dialog.borderless and dialog.find_child("PurchaseLiveCharacter", true, false) != null, "standard confirmation is a styled card with live rig")
	check(dialog.find_child("PurchaseCurrencyIcon", true, false).texture == CASH and dialog.find_child("PurchaseAmount", true, false).text == "600", "standard confirmation shows exact cash and price")
	var confirm: Button = dialog.find_child("ConfirmPurchase", true, false)
	var cancel: Button = dialog.find_child("CancelPurchase", true, false)
	check(confirm.size.x >= 160 and cancel.size.x >= 160 and gs.cash == 10000, "touch-sized actions do not spend before confirmation")
	check(dialog.size.y <= 680 and dialog.size.x <= 620 and dialog.content_scale_factor > 0.0, "selected confirmation concept fits its intended modal size")
	confirm.pressed.emit(); confirm.pressed.emit(); await _wait()
	check(gs.cash == 9400 and gs.is_standard_unlocked("shadow") and Choice.read_selection().look == "shadow", "double activation makes one cash purchase and equips")
	home._open_assassins("superior"); await _wait()
	var superior_id := String(Choice.SUPERIOR_LOOKS[0])
	home._confirm_superior(superior_id); await _wait()
	dialog = home.find_child("SuperiorPurchaseConfirmation", true, false)
	check(dialog != null and dialog.find_child("PurchaseCurrencyIcon", true, false).texture == DIAMOND, "superior confirmation shows Shop diamond art")
	confirm = dialog.find_child("ConfirmPurchase", true, false)
	cancel = dialog.find_child("CancelPurchase", true, false)
	cancel.pressed.emit(); confirm.pressed.emit(); await _wait()
	check(gs.gems == 1000 and not gs.is_superior_unlocked(superior_id), "cancel and a late activation cannot spend diamonds")
	home._open_knives(); await _wait()
	home._confirm_weapon("knife"); await _wait()
	dialog = home.find_child("WeaponPurchaseConfirmation", true, false)
	check(dialog != null and dialog.find_child("PurchaseWeaponArtwork", true, false) != null, "weapon confirmation shows the selected weapon")
	check(dialog.find_child("PurchaseAmount", true, false).text == "500" and dialog.find_child("PurchaseCurrencyIcon", true, false).texture == CASH, "weapon confirmation displays actual cash cost")
	dialog.find_child("CancelPurchase", true, false).pressed.emit(); await _wait()
	check(gs.cash == 9400 and not gs.is_weapon_unlocked("knife"), "weapon cancellation does not spend")
	home.queue_free(); await _wait()
	print("WHEEL / CONFIRMATION 6: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
