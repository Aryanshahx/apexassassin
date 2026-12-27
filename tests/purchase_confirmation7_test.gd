extends SceneTree
## Selected dynamic confirmation, purchase safety and requested visual changes.
## Uses synthetic saves only; this is not a device, APK, ad or audio test.
const Choice := preload("res://scripts/game/ten_character_selection.gd")
const CASH := preload("res://assets/ui/shop/shop_foreground_cash.png")
const DIAMOND := preload("res://assets/ui/shop/shop_foreground_diamond.png")
const GRENADE := preload("res://assets/ui/reference_selection4/grenade_reference.png")
const SMOKE := preload("res://assets/ui/reference_selection4/smoke_reference.png")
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
func close_notice(home: Control, node_name: String) -> void:
	var node = home.find_child(node_name, true, false)
	if node != null: node.emit_signal("confirmed")
	await wait_frames()
func check_dialog(dialog: ConfirmationDialog, expected_name: String, amount: int, currency: String, where: String) -> void:
	check(dialog != null, where + " opens a confirmation")
	if dialog == null: return
	var name_label := dialog.find_child("PurchaseItemName", true, false) as Label
	var amount_label := dialog.find_child("PurchaseAmount", true, false) as Label
	var currency_label := dialog.find_child("PurchaseCurrency", true, false) as Label
	var currency_icon := dialog.find_child("PurchaseCurrencyIcon", true, false) as TextureRect
	var confirm := dialog.find_child("ConfirmPurchase", true, false) as Button
	var cancel := dialog.find_child("CancelPurchase", true, false) as Button
	var heading := dialog.find_child("PurchaseHeading", true, false) as Label
	check(name_label != null and name_label.text == expected_name.to_upper(), where + " shows actual item name")
	check(amount_label != null and amount_label.text == str(amount), where + " shows actual price")
	check(currency_label != null and currency_label.text == currency.to_upper() and currency_icon != null and currency_icon.texture == (CASH if currency == "cash" else DIAMOND), where + " identifies actual currency and Shop artwork")
	check(heading != null and heading.text == "CONFIRM\nPURCHASE?" and dialog.find_child("PurchaseWarning", true, false) != null, where + " uses chosen warning/title concept")
	check(confirm != null and cancel != null and confirm.text == "BUY" and cancel.text == "CANCEL", where + " has explicit Buy and Cancel")
	if confirm != null and cancel != null:
		check(confirm.custom_minimum_size.y >= 96 and cancel.custom_minimum_size.y >= 96, where + " has tall touch actions")

func _run() -> void:
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing purchase7 test outside disposable user data"); quit(1); return
	var gs = root.get_node("GameState")
	gs.sound_enabled = false; gs.haptics_enabled = false; gs.locker_board = {}
	gs.cash = 100000; gs.gems = 1000; gs.peak_stock = {"grenade":3, "smoke":3}
	gs.upgrades = {"health":0, "damage":0, "speed":0}
	gs.standard_unlocks = {"standard":true}; gs.superior_unlocks = {}; gs.weapon_unlocks = {"energy_sword":true}
	gs.last_wheel_day = "2000-01-01"; gs.last_wheel_result = {}
	gs.save_game(); Choice.save_selection("standard", "energy_sword")
	check(FileAccess.get_sha256("res://scripts/ui/purchase_confirmation.gd") == "ae79183be008b5d1525c7d009d35a8f3ff3480dc55b91c2ee4b54ea2a038409c", "chosen purchase confirmation stays byte-for-byte unchanged")
	var visual_source := FileAccess.get_file_as_string("res://scripts/game/peak_skill_visuals.gd")
	var smoke_start := visual_source.find("func _draw_smoke(")
	var flight_start := visual_source.find("func _draw_flight(")
	var blast_start := visual_source.find("func _draw_blast(")
	var smoke_source := visual_source.substr(smoke_start, flight_start - smoke_start)
	var flight_source := visual_source.substr(flight_start, blast_start - flight_start)
	check(smoke_start >= 0 and flight_start > smoke_start and smoke_source.contains("draw_circle") and not smoke_source.contains("draw_texture_rect(SMOKE"), "landed smoke keeps its animated cloud without a canister icon")
	check(flight_source.contains("draw_texture_rect(SMOKE") and flight_source.contains("draw_texture_rect(GRENADE"), "smoke canister remains visible in flight and grenade artwork remains")
	root.size = Vector2i(720, 1280)
	var home: Control = load("res://scenes/home/home.tscn").instantiate()
	root.add_child(home); current_scene = home; await wait_frames()
	home._open_assassins("standard"); await wait_frames()
	var character_title = home.find_child("GlossySelectionTitle", true, false)
	var tab = home.find_child("StandardCategoryButton", true, false)
	var other_tab = home.find_child("SuperiorCategoryButton", true, false)
	var gap = home.find_child("CharacterCollectionGap", true, false)
	check(character_title.texture.resource_path.ends_with("title_character_full.png"), "original Choose Character title stays unchanged")
	check(tab.custom_minimum_size.y >= 82 and other_tab.custom_minimum_size.y >= 82 and gap.custom_minimum_size.y == 30, "both category tabs are taller and marked gap remains")

	# Verify every current catalogue item and price, without spending.
	for id in Choice.LOOKS:
		if id == "standard": continue
		home._confirm_standard(id); await wait_frames()
		var d = home.find_child("StandardPurchaseConfirmation", true, false) as ConfirmationDialog
		check_dialog(d, Choice.LOOK_NAMES[id], int(Choice.STANDARD_COSTS[id]), "cash", "standard/" + id)
		if d != null:
			check(d.find_child("PurchaseLiveCharacter", true, false) != null, "standard/" + id + " keeps the animated character")
			d.emit_signal("canceled")
		await wait_frames()
	check(gs.cash == 100000 and gs.gems == 1000 and not gs.is_standard_unlocked("shadow"), "canceling all Standard previews never spends or unlocks")
	home._open_assassins("superior"); await wait_frames()
	for id in Choice.SUPERIOR_LOOKS:
		home._confirm_superior(id); await wait_frames()
		var d = home.find_child("SuperiorPurchaseConfirmation", true, false) as ConfirmationDialog
		check_dialog(d, Choice.LOOK_NAMES[id], int(Choice.SUPERIOR_COSTS[id]), "diamonds", "superior/" + id)
		if d != null:
			check(d.find_child("PurchaseLiveCharacter", true, false) != null, "superior/" + id + " keeps the animated character")
			d.emit_signal("canceled")
		await wait_frames()
	check(gs.cash == 100000 and gs.gems == 1000 and gs.superior_unlocks.is_empty(), "canceling all Superior previews never spends or unlocks")
	home._open_knives(); await wait_frames()
	var weapon_title = home.find_child("GlossySelectionTitle", true, false)
	check(weapon_title.texture.resource_path.ends_with("title_weapon_character_style.png"), "weapon heading matches character header style")
	for id in Choice.WEAPONS:
		if id == "energy_sword": continue
		var price: Dictionary = Choice.WEAPON_PRICES[id]
		home._confirm_weapon(id); await wait_frames()
		var d = home.find_child("WeaponPurchaseConfirmation", true, false) as ConfirmationDialog
		check_dialog(d, Choice.WEAPON_NAMES[id], int(price.amount), String(price.currency), "weapon/" + id)
		if d != null:
			var art := d.find_child("PurchaseWeaponArtwork", true, false) as TextureRect
			check(art != null and art.texture == Choice.weapon_icon(id), "weapon/" + id + " shows selected weapon art")
			d.emit_signal("canceled")
		await wait_frames()
	check(gs.cash == 100000 and gs.gems == 1000 and not gs.is_weapon_unlocked("knife"), "canceling all weapon previews never spends or unlocks")

	# Screen-size fitting, including a resize while the confirmation stays open.
	for screen in [Vector2i(320,568), Vector2i(360,640), Vector2i(720,1280), Vector2i(720,1600), Vector2i(900,500)]:
		root.size = screen; await wait_frames()
		home._buy_peak_skill("smoke"); await wait_frames()
		var d = home.find_child("SkillPurchaseConfirmation", true, false) as ConfirmationDialog
		check(d != null, str(screen) + " opens smoke confirmation")
		if d != null:
			var safe := ScreenUtil.safe_rect(root)
			check(safe.grow(2).encloses(Rect2(Vector2(d.position), Vector2(d.size))), str(screen) + " confirmation fits visible safe rectangle")
			var icon := d.find_child("PurchaseItemArtwork", true, false) as TextureRect
			check(icon != null and icon.texture == SMOKE, str(screen) + " displays actual smoke art")
			var confirm := d.find_child("ConfirmPurchase", true, false) as Control
			var cancel := d.find_child("CancelPurchase", true, false) as Control
			var inside := Rect2(Vector2.ZERO, Vector2(d.size) / d.content_scale_factor).grow(2)
			check(inside.encloses(confirm.get_global_rect()) and inside.encloses(cancel.get_global_rect()), str(screen) + " both actions fit in the modal")
			d.emit_signal("canceled")
		await wait_frames()
	root.size = Vector2i(720,1280); await wait_frames()
	home._buy_peak_skill("smoke"); await wait_frames()
	var d = home.find_child("SkillPurchaseConfirmation", true, false) as ConfirmationDialog
	root.size = Vector2i(320,568); await wait_frames()
	if d != null:
		var safe := ScreenUtil.safe_rect(root)
		check(safe.grow(2).encloses(Rect2(Vector2(d.position), Vector2(d.size))), "an open confirmation refits after orientation/size change")
		d.emit_signal("canceled")
	await wait_frames(); root.size = Vector2i(720,1280); await wait_frames()

	# Real controls, cancellation, late signals, global modal lock, and single
	# charging apply to permanent purchases and consumables alike.
	home._open_assassins("standard"); await wait_frames()
	home._confirm_standard("shadow"); await wait_frames()
	d = home.find_child("StandardPurchaseConfirmation", true, false)
	home._confirm_superior("crimson_blade"); await wait_frames()
	check(home.find_child("SuperiorPurchaseConfirmation", true, false) == null, "a second confirmation cannot stack over the first")
	if d != null:
		d.emit_signal("confirmed"); d.emit_signal("confirmed")
	await wait_frames()
	check(gs.cash == 99400 and gs.is_standard_unlocked("shadow") and Choice.read_selection().look == "shadow", "double confirmation buys and equips one Standard character once")
	home._open_assassins("superior"); await wait_frames()
	home._confirm_superior("crimson_blade"); await wait_frames()
	d = home.find_child("SuperiorPurchaseConfirmation", true, false)
	if d != null:
		d.emit_signal("canceled"); d.emit_signal("confirmed")
	await wait_frames()
	check(gs.gems == 1000 and not gs.is_superior_unlocked("crimson_blade"), "cancel followed by late confirm cannot buy Superior")
	home._confirm_superior("crimson_blade"); await wait_frames()
	d = home.find_child("SuperiorPurchaseConfirmation", true, false)
	if d != null: d.emit_signal("confirmed"); d.emit_signal("confirmed")
	await wait_frames()
	check(gs.gems == 880 and gs.is_superior_unlocked("crimson_blade"), "Superior confirmation charges 120 diamonds once")
	home._open_knives(); await wait_frames()
	home._confirm_weapon("knife"); await wait_frames()
	d = home.find_child("WeaponPurchaseConfirmation", true, false)
	if d != null: d.emit_signal("confirmed"); d.emit_signal("confirmed")
	await wait_frames()
	check(gs.cash == 98900 and gs.is_weapon_unlocked("knife"), "cash weapon double confirmation charges once")
	home._confirm_weapon("trident"); await wait_frames()
	d = home.find_child("WeaponPurchaseConfirmation", true, false)
	if d != null: d.emit_signal("confirmed"); d.emit_signal("confirmed")
	await wait_frames()
	check(gs.gems == 850 and gs.is_weapon_unlocked("trident"), "diamond weapon double confirmation charges once")
	var before_cash: int = gs.cash
	var before_grenades: int = gs.peak_skill_count("grenade")
	home.find_child("BuyGrenade", true, false).pressed.emit(); await wait_frames()
	d = home.find_child("SkillPurchaseConfirmation", true, false)
	check_dialog(d, "Hand Grenade", 100, "cash", "grenade refill")
	if d != null:
		var art := d.find_child("PurchaseItemArtwork", true, false) as TextureRect
		check(art != null and art.texture == GRENADE and gs.cash == before_cash and gs.peak_skill_count("grenade") == before_grenades, "grenade button opens exact art/price without spending")
		d.emit_signal("confirmed"); d.emit_signal("confirmed")
	await wait_frames()
	check(gs.cash == before_cash - 100 and gs.peak_skill_count("grenade") == before_grenades + 1, "grenade double confirm buys one refill")
	before_cash = gs.cash
	var before_smoke: int = gs.peak_skill_count("smoke")
	home.find_child("BuySmoke", true, false).pressed.emit(); await wait_frames()
	d = home.find_child("SkillPurchaseConfirmation", true, false)
	check_dialog(d, "Smoke", 75, "cash", "smoke refill")
	if d != null: d.emit_signal("canceled"); d.emit_signal("confirmed")
	await wait_frames()
	check(gs.cash == before_cash and gs.peak_skill_count("smoke") == before_smoke, "smoke cancel and late confirm do not spend")
	home._buy_peak_skill("smoke"); await wait_frames()
	d = home.find_child("SkillPurchaseConfirmation", true, false)
	if d != null: d.emit_signal("confirmed"); d.emit_signal("confirmed")
	await wait_frames()
	check(gs.cash == before_cash - 75 and gs.peak_skill_count("smoke") == before_smoke + 1, "smoke double confirm buys one refill")

	home._open_upgrades(); await wait_frames()
	before_cash = gs.cash
	home.find_child("UpgradeButton_health", true, false).pressed.emit(); await wait_frames()
	d = home.find_child("UpgradePurchaseConfirmation", true, false)
	check_dialog(d, "Health (+100)", 100, "cash", "health upgrade")
	check(gs.cash == before_cash and int(gs.upgrades.health) == 0, "upgrade button does not spend before approval")
	if d != null: d.emit_signal("confirmed"); d.emit_signal("confirmed")
	await wait_frames()
	check(gs.cash == before_cash - 100 and int(gs.upgrades.health) == 1, "upgrade double confirmation charges once")
	gs.load_game()
	check(gs.cash == before_cash - 100 and int(gs.upgrades.health) == 1, "upgrade and cash persist together")
	home._confirm_upgrade("damage"); await wait_frames()
	d = home.find_child("UpgradePurchaseConfirmation", true, false)
	check_dialog(d, "Damage (+1)", 100, "cash", "damage upgrade")
	before_cash = gs.cash; gs.upgrades.damage = 1
	if d != null: d.emit_signal("confirmed")
	await wait_frames()
	check(gs.cash == before_cash and int(gs.upgrades.damage) == 1 and home.find_child("UpgradePriceChanged", true, false) != null, "changed upgrade quote is rejected without charging a higher price")
	await close_notice(home, "UpgradePriceChanged")
	home._confirm_upgrade("speed"); await wait_frames()
	d = home.find_child("UpgradePurchaseConfirmation", true, false)
	check_dialog(d, "Speed (+14)", 100, "cash", "speed upgrade")
	if d != null:
		d.hide(); d.emit_signal("confirmed")
	await wait_frames()
	check(gs.cash == before_cash and int(gs.upgrades.speed) == 0, "platform hide cancels and disarms late confirmation")
	home._open_assassins("standard"); await wait_frames()
	home._confirm_standard("speed_10"); await wait_frames()
	d = home.find_child("StandardPurchaseConfirmation", true, false)
	if d != null:
		home.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		d.emit_signal("confirmed")
	await wait_frames()
	check(not gs.is_standard_unlocked("speed_10") and gs.cash == before_cash and home.overlay != null, "Android Back cancels purchase without closing the collection or charging")
	home._open_knives(); await wait_frames()
	home._buy_peak_skill("smoke"); await wait_frames()
	d = home.find_child("SkillPurchaseConfirmation", true, false)
	gs.cash = 0
	if d != null: d.emit_signal("confirmed")
	await wait_frames()
	check(gs.cash == 0 and gs.peak_skill_count("smoke") == before_smoke + 1 and home.find_child("SkillInsufficientFunds", true, false) != null, "wallet is rechecked at confirmation and insufficient funds are explained")
	await close_notice(home, "SkillInsufficientFunds")
	gs.cash = 1000
	gs.peak_stock.smoke = gs.PEAK_SKILL_STOCK_LIMIT
	home._buy_peak_skill("smoke"); await wait_frames()
	check(home.find_child("SkillPurchaseConfirmation", true, false) == null and home.find_child("SkillStockFull", true, false) != null and gs.cash == 1000, "full stock cannot be purchased")
	await close_notice(home, "SkillStockFull")
	gs.peak_stock.smoke = 4

	# Atomic save failure: legacy operations and upgrades restore every affected
	# wallet, ownership entry, level and selection, not just the displayed price.
	gs.cash = 2000; gs.gems = 1000; gs.upgrades = {"health":0, "damage":0, "speed":0}
	gs.unlocked_assassins = {"ronin":true, "nova":false}; gs.selected_assassin = "ronin"
	gs.unlocked_knives = {"standard":true, "apex":false}; gs.selected_knife = "standard"
	check(gs.save_game(), "synthetic pre-failure save succeeds")
	var tmp_path := ProjectSettings.globalize_path("user://apex_save_v3.json.tmp")
	DirAccess.make_dir_absolute(tmp_path)
	check(not gs.buy_upgrade("health") and gs.cash == 2000 and int(gs.upgrades.health) == 0, "failed upgrade save rolls back cash and level")
	check(not gs.unlock_character("nova") and gs.gems == 1000 and gs.selected_assassin == "ronin" and gs.unlocked_assassins.has("nova") and not gs.unlocked_assassins.nova, "failed legacy character save rolls back gems, ownership and selection")
	check(not gs.buy_knife("apex") and gs.gems == 1000 and gs.selected_knife == "standard" and gs.unlocked_knives.has("apex") and not gs.unlocked_knives.apex, "failed legacy knife save rolls back gems, ownership and selection")
	DirAccess.remove_absolute(tmp_path)

	# The archived selector is not offered by current Home, but its old direct
	# unlock path is guarded too if some other scene reuses it in the future.
	home._close_overlay(); await wait_frames()
	var legacy = load("res://scripts/ui/assassin_selector.gd").new()
	root.add_child(legacy); await wait_frames()
	legacy.preview_id = "nova"; legacy.preview_loadout = "nova"
	legacy._confirm(); await wait_frames()
	d = legacy.find_child("LegacyCharacterPurchaseConfirmation", true, false)
	check_dialog(d, gs.display_character_name("nova"), 40, "diamonds", "legacy selector")
	if d != null: d.emit_signal("canceled"); d.emit_signal("confirmed")
	await wait_frames()
	check(gs.gems == 1000 and not gs.is_unlocked("nova"), "legacy selector cancel cannot spend")
	legacy._confirm(); await wait_frames()
	d = legacy.find_child("LegacyCharacterPurchaseConfirmation", true, false)
	if d != null: d.emit_signal("confirmed"); d.emit_signal("confirmed")
	await wait_frames()
	check(gs.gems == 960 and gs.is_unlocked("nova") and gs.selected_assassin == "nova", "legacy selector confirmation unlocks once")
	legacy.queue_free(); await wait_frames()

	gs.last_wheel_day = "2000-01-01"; gs.last_wheel_result = {}; gs.save_game()
	var wheel = load("res://scripts/ui/lucky_wheel.gd").new()
	root.add_child(wheel); await wait_frames()
	var plaque = wheel.find_child("WheelTitlePlaque", true, false)
	check(plaque is TextureRect and plaque.texture.resource_path.ends_with("title_wheel_character_style.png"), "wheel heading matches character header style")
	check(wheel.spin_btn.text == "SPIN" and not wheel.spin_btn.disabled, "fresh daily button says SPIN and is enabled")
	wheel._spin()
	var result: Dictionary = gs.today_wheel_result().duplicate(true)
	var wheel_cash: int = gs.cash; var wheel_gems: int = gs.gems
	check(wheel.spinning and not result.is_empty() and wheel.spin_btn.text == "SPIN" and wheel.spin_btn.disabled, "wheel saves its real prize before animation and still says SPIN")
	wheel._spin()
	check(gs.cash == wheel_cash and gs.gems == wheel_gems, "a second same-day spin cannot pay again")
	wheel._landed()
	check(wheel.spin_btn.text == "SPIN" and wheel.spin_btn.disabled and wheel.note_lbl.text.to_lower().contains("tomorrow"), "landed wheel still says SPIN and explains daily limit")
	wheel.queue_free(); await wait_frames()
	wheel = load("res://scripts/ui/lucky_wheel.gd").new(); root.add_child(wheel); await wait_frames()
	check(wheel.spin_btn.text == "SPIN" and wheel.spin_btn.disabled and wheel._segment_under_pointer(wheel.angle) == int(result.index), "reopened wheel says SPIN and restores saved prize")
	check(gs.cash == wheel_cash and gs.gems == wheel_gems, "reopening cannot pay again")
	gs.last_wheel_result = {}
	wheel._refresh_state()
	check(wheel.spin_btn.text == "SPIN" and wheel.spin_btn.disabled and not wheel.pointer.visible and wheel.note_lbl.text.to_lower().contains("tomorrow"), "older used-spin save retains SPIN and explains unavailable old result")
	wheel.queue_free(); home.queue_free(); await wait_frames()
	print("PURCHASE / WHEEL / SMOKE 7: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
