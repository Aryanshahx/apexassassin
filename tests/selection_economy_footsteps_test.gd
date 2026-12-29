extends SceneTree
## Synthetic saves, generated touch events and the dummy desktop audio driver.
## Never run against a player's data or request a real ad.
const Choice := preload("res://scripts/game/ten_character_selection.gd")
const Fixture := preload("res://tests/v65_test_fixtures.gd")
var checks := 0
var failures := 0

func _init() -> void:
	call_deferred("_run")

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: ", message)

func write_json(path: String, data: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		failures += 1
		printerr("FAIL: unable to create disposable fixture ", path)
		return
	file.store_string(JSON.stringify(data)); file.close()

func point(control: Control) -> Vector2:
	return root.get_stretch_transform() * control.get_global_rect().get_center()

func swipe(at: Vector2, delta: Vector2) -> void:
	var down := InputEventScreenTouch.new()
	down.index = 0; down.position = at; down.pressed = true
	Input.parse_input_event(down); await process_frame
	for i in range(1, 7):
		var drag := InputEventScreenDrag.new()
		drag.index = 0; drag.position = at + delta * float(i) / 6.0; drag.relative = delta / 6.0
		Input.parse_input_event(drag); await process_frame
	var up := InputEventScreenTouch.new()
	up.index = 0; up.position = at + delta; up.pressed = false
	Input.parse_input_event(up); await process_frame; await process_frame

func tap(control: Control) -> void:
	var at := point(control)
	var down := InputEventScreenTouch.new()
	down.index = 0; down.position = at; down.pressed = true
	Input.parse_input_event(down); await process_frame
	var up := InputEventScreenTouch.new()
	up.index = 0; up.position = at; up.pressed = false
	Input.parse_input_event(up); await process_frame; await process_frame

func dismiss(node: Node) -> void:
	if is_instance_valid(node): node.emit_signal("confirmed")

func _run() -> void:
	# This isolated fixture exercises permanent purchases with free access off.
	Choice.expanded_roster = false
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing test outside declared disposable data root"); quit(1); return
	var gs = root.get_node("GameState")
	var sfx = root.get_node("Sfx")
	sfx.enabled = false; gs.sound_enabled = false; gs.haptics_enabled = false

	# A genuinely fresh account owns exactly the starter, not every old free weapon.
	check(not FileAccess.file_exists(gs.SAVE_PATH) and not FileAccess.file_exists(Choice.SAVE_PATH), "fresh disposable account has no prior saves")
	check(gs.is_weapon_unlocked(Choice.DEFAULT_WEAPON) and Choice.read_selection().weapon == Choice.DEFAULT_WEAPON, "starter is free and equipped")
	check(Choice.WEAPON_PRICES.size() == 25 and Choice.WEAPONS.size() == 25, "all twenty-five weapons have canonical prices")
	check(int(Choice.WEAPON_PRICES.energy_sword.amount) == 0 and str(Choice.WEAPON_PRICES.energy_sword.currency) == "free", "starter has no charge")
	check(not gs.is_weapon_unlocked("knife") and not Choice.save_selection("standard", "knife"), "a locked weapon cannot bypass ownership")
	check(not gs.is_weapon_unlocked("unknown") and not gs.buy_weapon("unknown", "cash", 1), "unknown IDs never map to a free purchase")
	var std := [0,600,900,1200,1800,2400,3300,4500,6000,8400]
	var sup := [120,120,180,180,240,240,300,300,360,360]
	for i in range(10):
		check(int(Choice.STANDARD_COSTS[Choice.LOOKS[i]]) == std[i], "Standard triple-price slot %d" % i)
		check(int(Choice.SUPERIOR_COSTS[Choice.SUPERIOR_LOOKS[i]]) == sup[i], "Superior triple-price slot %d" % i)

	# Validate each real catalogue entry against wrong currency, price and a
	# duplicate transaction; both wallets and ownership are saved atomically.
	gs.cash = 100000; gs.gems = 10000; gs.save_game()
	var ordinary := 0; var premium := 0
	for id in Choice.WEAPONS:
		if id == Choice.DEFAULT_WEAPON: continue
		var price: Dictionary = Choice.WEAPON_PRICES[id]
		var kind := str(price.currency); var amount := int(price.amount)
		if kind == "cash": ordinary += 1
		if kind == "diamonds": premium += 1
		check(kind in ["cash", "diamonds"] and amount > 0 and not gs.is_weapon_unlocked(id), id + " starts locked with a positive supported price")
		var before_cash: int = gs.cash; var before_gems: int = gs.gems
		check(not gs.buy_weapon(id, kind, amount + 1) and not gs.buy_weapon(id, "diamonds" if kind == "cash" else "cash", amount), id + " rejects forged prices and currencies")
		check(gs.cash == before_cash and gs.gems == before_gems, id + " invalid requests cost nothing")
		check(gs.buy_weapon(id, kind, amount), id + " can be purchased for its listed price")
		check(gs.cash == before_cash - (amount if kind == "cash" else 0) and gs.gems == before_gems - (amount if kind == "diamonds" else 0), id + " charges only its listed wallet once")
		check(not gs.buy_weapon(id, kind, amount) and gs.is_weapon_unlocked(id), id + " cannot be charged twice")
		check(Choice.save_selection("standard", id) and Choice.read_selection().weapon == id, id + " equips and persists after purchase")
	check(ordinary == 13 and premium == 11, "ordinary weapons use cash and premium weapons use diamonds")
	gs.weapon_unlocks["future_weapon"] = true; gs.save_game(); gs.weapon_unlocks = {}; gs.load_game()
	for id in Choice.WEAPONS: check(gs.is_weapon_unlocked(id), id + " ownership survives reload")
	check(bool(gs.weapon_unlocks.get("future_weapon", false)), "unknown future ownership is retained")

	# A prior schema-2 loadout was still free before this update. Keep only its
	# actual equipped weapon and the starter; leave all unrelated progress intact.
	var legacy := {"schema":4,"cash":4321,"gems":321,"current_level":18,"unlocked_level":25,
		"selected_assassin":"fiesta","unlocked_assassins":{"ronin":true,"fiesta":true,"future":true},
		"selected_knife":"frost","unlocked_knives":{"standard":true,"frost":true},
		"standard_unlocks":{"standard":true,"speed_10":true,"future_look":true},
		"superior_unlocks":{"crimson_blade":true,"future_superior":true},
		"upgrades":{"health":3,"speed":2,"damage":1},"keys_collected":1,"mission_claims":{"future_claim":true}}
	write_json(gs.SAVE_PATH, legacy)
	write_json(Choice.SAVE_PATH, {"schema":2,"look":"speed_10","weapon":"thor"})
	var prior_main := FileAccess.get_file_as_string(gs.SAVE_PATH)
	var prior_selection := FileAccess.get_file_as_string(Choice.SAVE_PATH)
	gs.load_game()
	check(gs.is_weapon_unlocked("energy_sword") and gs.is_weapon_unlocked("hammer") and not gs.is_weapon_unlocked("knife") and not gs.is_weapon_unlocked("shadow_blade"), "migration retains exactly starter and formerly equipped hammer")
	check(Choice.read_selection() == {"look":"speed_10","weapon":"hammer"}, "legacy alias and equipped appearance are preserved")
	check(gs.cash == 4321 and gs.gems == 321 and gs.current_level == 18 and gs.upgrades.health == 3 and gs.keys_collected == 1, "migration preserves wallets and campaign progress")
	check(gs.selected_assassin == "fiesta" and gs.selected_knife == "frost" and gs.is_standard_unlocked("speed_10") and gs.is_superior_unlocked("crimson_blade"), "legacy gameplay loadout and character ownership stay intact")
	check(bool(gs.standard_unlocks.get("future_look", false)) and bool(gs.superior_unlocks.get("future_superior", false)) and bool(gs.mission_claims.get("future_claim", false)), "unknown saved entitlements and claims survive")
	check(FileAccess.get_file_as_string(gs.SAVE_PATH) == prior_main and FileAccess.get_file_as_string(Choice.SAVE_PATH) == prior_selection, "reading migration alone does not rewrite saves")
	var obstruction := ProjectSettings.globalize_path(gs.SAVE_PATH + ".tmp")
	check(DirAccess.make_dir_absolute(obstruction) == OK, "migration failure fixture created")
	print("EXPECTING synthetic save error: migration must not overwrite the old selection")
	check(not Choice.save_selection("speed_10", "energy_sword") and FileAccess.get_file_as_string(Choice.SAVE_PATH) == prior_selection and FileAccess.get_file_as_string(gs.SAVE_PATH) == prior_main, "failed migration leaves the old selection and main save intact")
	check(DirAccess.remove_absolute(obstruction) == OK, "migration failure fixture removed")
	check(Choice.save_selection("speed_10", "energy_sword"), "switching to the free starter commits migration first")
	gs.load_game()
	check(gs.is_weapon_unlocked("hammer") and gs.is_weapon_unlocked("energy_sword") and not gs.is_weapon_unlocked("knife"), "old equipped entitlement survives after changing equipment and restart")
	check(Choice.read_selection().weapon == "energy_sword" and gs.cash == 4321 and gs.gems == 321, "switching equipment costs nothing")
	check(Choice.save_selection("speed_10", "thor") and Choice.read_selection().weapon == "hammer", "old equipped alias remains equippable")

	# An old selection-only player also retains that one weapon permanently.
	DirAccess.remove_absolute(gs.SAVE_PATH); DirAccess.remove_absolute(gs.OLD_SAVE_PATH)
	DirAccess.remove_absolute(Choice.LEGACY_SELECTION_PATH)
	write_json(Choice.SAVE_PATH, {"schema":1,"look":"health_20","weapon":"dracula"})
	gs.load_game()
	check(gs.is_weapon_unlocked("shadow_blade") and gs.is_weapon_unlocked("energy_sword") and not gs.is_weapon_unlocked("hammer"), "selection-only migration preserves its actual weapon")
	check(Choice.save_selection("health_20", "aurora"), "selection-only player can switch to starter")
	gs.load_game()
	check(gs.is_weapon_unlocked("shadow_blade") and Choice.read_selection().weapon == "energy_sword" and gs.is_standard_unlocked("health_20"), "selection-only ownership and existing looks persist after switch")

	# An old queued Superior board retains its original replacement value while a
	# newly generated board snapshots the tripled value and survives a reload.
	gs.superior_unlocks = {}; gs._make_locker_board(2501); gs.locker_board.eligible = true
	var new_target: String = str(gs.locker_board.character_id)
	var new_slot: int = int(gs.locker_board.character_slot)
	var new_value: int = int(Choice.SUPERIOR_COSTS[new_target])
	check(int(gs.locker_board.replacement_value) == new_value, "new board snapshots current character value")
	gs.superior_unlocks[new_target] = true; gs.gems = 10; gs.save_game(); gs.load_game()
	check(int(gs.locker_board.replacement_value) == new_value, "new board value survives reload")
	var new_prize: Dictionary = gs.open_locker(new_slot)
	check(str(new_prize.kind) == "diamonds" and int(new_prize.amount) == new_value and gs.gems == 10 + new_value, "new duplicate pays snapshotted tripled value")
	gs.superior_unlocks["green_ghillie"] = true; gs.gems = 10
	gs.locker_board = {"reward_version":2,"character_id":"green_ghillie","character_slot":4,"amounts":[5,6,7,8,9,10,11,12,13],"opened":[],"eligible":true}
	gs.save_game(); gs.load_game()
	var old_prize: Dictionary = gs.open_locker(4)
	check(int(old_prize.amount) == 80 and gs.gems == 90, "pre-update queued board retains its original replacement value")

	# Real controls: drag to browse, no arrow buttons, confirmation/cancellation,
	# insufficient funds, two currencies, and each kind of disk-write failure.
	gs.locker_board = {}; gs.standard_unlocks = {"standard":true}; gs.superior_unlocks = {}
	gs.weapon_unlocks = {"energy_sword":true}; gs.cash = 10000; gs.gems = 1000
	gs.current_level = 1; gs.pending_bonus_level = 0; gs.sound_enabled = false; gs.save_game()
	check(Choice.save_selection("standard", "energy_sword"), "UI fixture equips the starter")
	root.size = Vector2i(360, 640)
	var home = load("res://scenes/home/home.tscn").instantiate()
	root.add_child(home); current_scene = home
	await process_frame; await process_frame
	check(home.mission_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER, "mission scrollbar has no arrow controls")
	home._open_assassins("standard"); await process_frame; await process_frame; await process_frame
	check(home.find_child("CollectionScrollUp",true,false) == null and home.find_child("CollectionScrollDown",true,false) == null and home.collection_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER, "character screen has no scroll arrows")
	# Simulate a taller collection to exercise swipes even if all four cards fit.
	home.find_child("CharacterCollectionEndInset", true, false).custom_minimum_size.y = 1200
	await process_frame; await process_frame
	var card = home.find_child("LookCard_shadow",true,false).get_node("PortraitButton")
	var saved_before := Choice.read_selection(); var ui_cash: int = gs.cash
	await swipe(point(card), Vector2(0,-120))
	check(home.collection_scroll.scroll_vertical > 30 and Choice.read_selection() == saved_before and gs.cash == ui_cash and home.find_child("StandardPurchaseConfirmation",true,false) == null, "swiping a character scrolls without purchasing or equipping")
	home._open_assassins("superior"); await process_frame; await process_frame
	gs.gems = 10
	home._collection_suppress_until = 0
	home._on_look_pressed("crimson_blade"); await process_frame
	var notice = home.find_child("SuperiorPurchaseConfirmation",true,false)
	var short_buy = notice.find_child("ConfirmPurchase", true, false) if notice != null else null
	var short_explain = notice.find_child("PurchaseExplanation", true, false) if notice != null else null
	check(notice != null and short_buy != null and short_buy.disabled and short_explain.text.contains("Not enough") and gs.gems == 10 and not gs.is_superior_unlocked("crimson_blade"), "insufficient Superior diamonds are reported on the blue confirmation without spending")
	if notice != null: notice.emit_signal("canceled")
	await process_frame
	gs.gems = 1000
	home._open_knives(); await process_frame; await process_frame; await process_frame
	check(home.find_child("CollectionScrollUp",true,false) == null and home.find_child("CollectionScrollDown",true,false) == null and home.collection_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER, "weapon screen has no scroll arrows")
	var weapon_card = home.find_child("WeaponCard_knife",true,false).get_node("WeaponButton")
	await swipe(point(weapon_card), Vector2(0,-100))
	check(home.collection_scroll.scroll_vertical > 30 and gs.cash == ui_cash and Choice.read_selection() == saved_before and home.find_child("WeaponPurchaseConfirmation",true,false) == null, "swiping a weapon never buys or equips it")
	home._collection_suppress_until = 0
	var cash_button: Control = home.find_child("WeaponCard_knife",true,false).get_node("EquipWeapon")
	home.collection_scroll.ensure_control_visible(cash_button)
	await process_frame; await process_frame
	await tap(cash_button)
	var confirm = home.find_child("WeaponPurchaseConfirmation",true,false)
	check(confirm != null and gs.cash == 10000 and not gs.is_weapon_unlocked("knife"), "real cash-button touch first asks for confirmation")
	if confirm != null: confirm.emit_signal("canceled")
	await process_frame
	check(gs.cash == 10000 and not gs.is_weapon_unlocked("knife"), "cancel never spends or unlocks")
	home._on_new_weapon_pressed("knife"); await process_frame
	confirm = home.find_child("WeaponPurchaseConfirmation",true,false)
	if confirm != null: confirm.emit_signal("confirmed")
	await process_frame; await process_frame; await process_frame
	check(gs.cash == 9500 and gs.is_weapon_unlocked("knife") and Choice.read_selection().weapon == "knife", "confirmed cash purchase spends once and equips")
	home._on_new_weapon_pressed("knife"); await process_frame; await process_frame
	check(gs.cash == 9500 and Choice.read_selection().weapon == "knife", "equipping an owned weapon costs nothing")
	var premium_button: Control = home.find_child("WeaponCard_trident",true,false).get_node("EquipWeapon")
	home.collection_scroll.ensure_control_visible(premium_button)
	await process_frame; await process_frame
	await tap(premium_button)
	confirm = home.find_child("WeaponPurchaseConfirmation",true,false)
	check(confirm != null and gs.gems == 1000, "real premium-button touch asks for diamond confirmation")
	if confirm != null: confirm.emit_signal("confirmed")
	await process_frame; await process_frame; await process_frame
	check(gs.gems == 970 and gs.cash == 9500 and gs.is_weapon_unlocked("trident") and Choice.read_selection().weapon == "trident", "premium purchase spends exactly 30 diamonds and equips")
	gs.cash = 10; home._on_new_weapon_pressed("hammer"); await process_frame
	notice = home.find_child("WeaponPurchaseConfirmation",true,false)
	short_buy = notice.find_child("ConfirmPurchase", true, false) if notice != null else null
	short_explain = notice.find_child("PurchaseExplanation", true, false) if notice != null else null
	check(notice != null and short_buy != null and short_buy.disabled and short_explain.text.contains("Not enough") and gs.cash == 10 and not gs.is_weapon_unlocked("hammer"), "insufficient cash is explained on the blue weapon confirmation without spending")
	if notice != null: notice.emit_signal("canceled")
	await process_frame
	gs.cash = 9500; gs.save_game()
	var before_error := FileAccess.get_file_as_string(gs.SAVE_PATH)
	obstruction = ProjectSettings.globalize_path(gs.SAVE_PATH + ".tmp")
	check(DirAccess.make_dir_absolute(obstruction) == OK, "purchase failure fixture created")
	print("EXPECTING synthetic save error: weapon purchase rollback")
	home._on_new_weapon_pressed("karambit"); await process_frame
	confirm = home.find_child("WeaponPurchaseConfirmation",true,false)
	if confirm != null: confirm.emit_signal("confirmed")
	await process_frame; await process_frame
	notice = home.find_child("WeaponPurchaseSaveError",true,false)
	check(notice != null and gs.cash == 9500 and not gs.is_weapon_unlocked("karambit") and FileAccess.get_file_as_string(gs.SAVE_PATH) == before_error, "failed purchase is reported and rolls back wallet and ownership")
	dismiss(notice); await process_frame
	check(DirAccess.remove_absolute(obstruction) == OK, "purchase failure fixture removed")
	obstruction = ProjectSettings.globalize_path(Choice.TEMP_PATH)
	check(DirAccess.make_dir_absolute(obstruction) == OK, "selection failure fixture created")
	home._on_new_weapon_pressed("karambit"); await process_frame
	confirm = home.find_child("WeaponPurchaseConfirmation",true,false)
	if confirm != null: confirm.emit_signal("confirmed")
	await process_frame; await process_frame
	notice = home.find_child("WeaponEquipSaveError",true,false)
	check(notice != null and gs.cash == 8300 and gs.is_weapon_unlocked("karambit") and Choice.read_selection().weapon == "trident", "selection-write failure honestly retains the paid ownership and old equipment")
	dismiss(notice); await process_frame
	check(DirAccess.remove_absolute(obstruction) == OK, "selection failure fixture removed")
	gs.load_game()
	check(gs.is_weapon_unlocked("karambit") and gs.cash == 8300 and Choice.save_selection("standard","karambit"), "paid weapon survives restart and can be equipped later")
	home._open_shop(); await process_frame; await process_frame
	check(home.find_child("CollectionScrollUp",true,false) == null and home.find_child("CollectionScrollDown",true,false) == null and home.collection_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER, "shop also has no scroll-arrow buttons")
	for name in ["ShopKeysInfo","ShopCashInfo","ShopDiamondsInfo"]:
		var shop_card = home.find_child(name,true,false)
		var lights = shop_card.find_child("RotatingRewardLights",true,false)
		var artwork = shop_card.find_child("RewardArtwork",true,false)
		check(lights != null and artwork != null and lights.get_parent() == artwork.get_parent() and lights.get_index() < artwork.get_index(), name + " has light behind stationary art")
		check(lights.material is ShaderMaterial and lights.material.shader.code.contains("TIME") and absf(float(lights.material.get_shader_parameter("rotation_speed"))) > 0.0 and lights.mouse_filter == Control.MOUSE_FILTER_IGNORE, name + " rotates without intercepting input")
	home._open_level_select(); await process_frame; await process_frame
	check(home.collection_scroll != null and home.collection_scroll.name == "LevelSelectScroll" and home.collection_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER, "legacy level list also hides arrow buttons")
	check(home.collection_scroll.get_v_scroll_bar().max_value > home.collection_scroll.get_v_scroll_bar().page, "level list still has a scrollable range")
	var level_scroll: ScrollContainer = home.collection_scroll
	await swipe(point(level_scroll), Vector2(0,-100))
	check(level_scroll.scroll_vertical > 30 and current_scene == home, "level list still scrolls by touch without starting a level")
	home._close_overlay(); home.queue_free(); await process_frame

	# The user's exact MP3 plays in its own looping voice only while displacement
	# occurs, respects both existing sound switches, pause, overlays and focus.
	check(FileAccess.get_sha256("res://assets/audio/footsteps.mp3") == "eefa5cec44aa722bae6e57fb9728f35f4115e257cbb222a653161a902cad1769", "footsteps are byte-identical to the supplied recording")
	gs.current_level = 1; gs.pending_bonus_level = 0; gs.locker_board = {}
	gs.sound_enabled = true; sfx.enabled = true
	var lv = load("res://scenes/level/level.tscn").instantiate()
	root.add_child(lv); current_scene = lv; lv.set_physics_process(false)
	await process_frame; await process_frame
	var steps = lv.footsteps_player
	check(steps is AudioStreamPlayer and steps.stream is AudioStreamMP3 and steps.stream.resource_path == "res://assets/audio/footsteps.mp3" and steps.stream.loop and steps.stream.get_length() > 5.0, "dedicated footstep player loads and loops the real MP3")
	check(not steps.playing and not sfx.players.has(steps), "standing still is silent and does not occupy a pooled Sfx voice")
	var origin: Vector2 = Fixture.open_arena(lv)
	lv.player_pos = origin; lv.blocking_rects.clear(); lv.grass_rects.clear()
	lv.player_path = [origin + Vector2(300,0)]; lv._move_player(0.1)
	check(lv.player_pos.x > origin.x and steps.playing, "actual player displacement starts footsteps")
	lv.player_path.clear(); lv._move_player(0.1)
	check(not steps.playing, "stopping movement immediately stops footsteps")
	lv.player_path = [lv.player_pos + Vector2(300,0)]; gs.sound_enabled = false; lv._move_player(0.1)
	check(not steps.playing, "saved sound switch mutes movement")
	gs.sound_enabled = true; lv._move_player(0.1)
	check(steps.playing, "movement resumes sound after unmuting")
	sfx.enabled = false; lv._move_player(0.1)
	check(not steps.playing, "global Sfx switch also mutes movement")
	sfx.enabled = true; lv._move_player(0.1)
	check(steps.playing, "re-enabling Sfx restores movement sound")
	lv.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not steps.playing, "focus loss immediately stops sound")
	lv._move_player(0.1); check(not steps.playing, "background movement cannot play sound")
	lv.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN); lv._move_player(0.1)
	check(steps.playing, "focused movement may play sound again")
	lv.notification(Node.NOTIFICATION_APPLICATION_PAUSED); lv._move_player(0.1)
	check(not steps.playing, "suspended app stays silent")
	lv.notification(Node.NOTIFICATION_APPLICATION_RESUMED); lv._move_player(0.1)
	check(steps.playing, "resumed moving app can play sound")
	lv.hit_stop = 0.5; lv._physics_process(0.05)
	check(not steps.playing, "hit-stop silences footsteps")
	lv.hit_stop = 0; lv._move_player(0.1); check(steps.playing, "moving after hit-stop restarts footsteps")
	lv._pause(); check(not steps.playing and lv.overlay != null, "pause immediately stops footsteps")
	lv.overlay.queue_free(); lv.overlay = null; lv.end_center = null
	lv.player_path = [lv.player_pos + Vector2(200, 0)]
	lv._move_player(0.1); check(steps.playing, "moving after closing pause starts footsteps")
	lv.finished = true; lv._physics_process(0.1); check(not steps.playing, "finished level cannot keep playing footsteps")
	lv.queue_free(); await process_frame

	print("SELECTION / ECONOMY / FOOTSTEPS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
