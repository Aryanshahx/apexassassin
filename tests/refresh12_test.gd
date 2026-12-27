extends SceneTree
## Offline tests with synthetic callbacks and disposable saves. Never shows an
## actual ad, never modifies the player's data, and never uses the ad network.
const Choice := preload("res://scripts/game/ten_character_selection.gd")
const Meta := preload("res://scripts/game/ten_character_art_meta.gd")
const Rig := preload("res://scripts/game/ten_character_player.gd")
const Road := preload("res://scripts/ui/streak_road12.gd")
var checks := 0
var failures := 0
var gs
var ads
var home

func _init() -> void: call_deferred("_run")
func check(value: bool, text: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: ", text)
func frames() -> void:
	await process_frame; await process_frame; await process_frame
func ad_record(kind: String) -> Dictionary:
	return {"kind":kind,"earned":false,"failed":false,"closed":false,"ad":null}
func setup_ad(token: int, kind: String) -> void:
	ads._session = token
	ads._showing = true
	ads._settling = false
	ads._reward_seen = false
	ads._view_ticket = {}
	ads._reward_sessions[token] = ad_record(kind)
func wait_animation() -> void:
	await create_timer(1.70).timeout
	await frames()
func button(node: Node, name: String) -> Button:
	return node.find_child(name, true, false) as Button
func label(node: Node, name: String) -> Label:
	return node.find_child(name, true, false) as Label
func amount_fits(value: Label, expected: int) -> bool:
	if value == null or value.text != str(expected): return false
	var width := value.get_theme_font("font").get_string_size(value.text, HORIZONTAL_ALIGNMENT_LEFT, -1, value.get_theme_font_size("font_size")).x
	return width <= value.size.x - 1.0

func _run() -> void:
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing to run outside a declared disposable data root"); quit(1); return
	gs = root.get_node("GameState")
	ads = root.get_node("Ads")
	gs.sound_enabled = false; gs.haptics_enabled = false
	gs.cash = 12345; gs.gems = 67; gs.keys_collected = 0; gs.key_reserve = 0; gs.locker_board = {}
	gs.win_streak = 0; gs.streak_pending = {"cash":0,"diamonds":0,"key":0}
	gs.standard_unlocks = {"standard":true,"shadow":true}; gs.superior_unlocks = {"crimson_blade":true}
	gs.weapon_unlocks = {"energy_sword":true,"magic_staff":true,"shadow_blade":true}
	check(gs.save_game(), "synthetic initial account saved")
	check(Choice.save_selection("shadow","energy_sword"), "non-Standard selection can be saved")
	var selection_bytes := FileAccess.get_file_as_string(Choice.SAVE_PATH)
	var saved_bytes := FileAccess.get_file_as_string(gs.SAVE_PATH)

	# Exhaustive 0–30 display map, driven by the existing cycle definition.
	var road = Road.new()
	root.add_child(road)
	road.size = Vector2(640,1014)
	road.configure(0, gs.WIN_STREAK_MILESTONES, gs.WIN_STREAK_CYCLE)
	var seen := {}
	var expected_counts := {"cash":0,"diamonds":0,"key":0}
	for win in range(31):
		var pos: Vector2 = road.point_for(win)
		check(Rect2(Vector2.ZERO,road.size).has_point(pos) and not seen.has(pos), "distinct roadmap node fits: %d" % win)
		seen[pos] = true
		var expected := {}
		if win > 0:
			var phase := ((win - 1) % 7) + 1
			for item in gs.WIN_STREAK_MILESTONES:
				if int(item.wins) == phase: expected = item
		if win == 30: expected = {"wins":30,"kind":"key","amount":9}
		var displayed: Dictionary = road.reward_at(win)
		check(displayed == expected, "roadmap shows the actual reward at win %d" % win)
		if not displayed.is_empty(): expected_counts[String(displayed.kind)] += 1
	check(seen.size() == 31 and expected_counts == {"cash":4,"diamonds":4,"key":5}, "all 31 steps, 12 existing rewards and the nine-key prize are shown")
	check(int(road.reward_at(30).get("amount",0)) == 9, "30 wins earns nine keys")
	road.configure(42, gs.WIN_STREAK_MILESTONES, gs.WIN_STREAK_CYCLE)
	check(road.current_streak == 42 and road.reward_at(28).kind == "key", "road remains meaningful beyond 30 wins")
	road.free()
	check(FileAccess.get_file_as_string(gs.SAVE_PATH) == saved_bytes and FileAccess.get_file_as_string(Choice.SAVE_PATH) == selection_bytes, "viewing the road cannot alter progress or selection")
	var expected_pending := {"cash":0,"diamonds":0,"key":0}
	for win in range(1,31):
		gs._record_streak_win_without_save()
		match ((win - 1) % 7) + 1:
			3: expected_pending.cash += 1
			5: expected_pending.diamonds += 1
			7: expected_pending.key += 1
		check(gs.win_streak == win and gs.streak_pending == expected_pending, "existing prize bank at win %d" % win)
	check(gs.cash == 12345 and gs.gems == 67 and gs.keys_collected == 0, "road progress does not auto-pay prizes")
	check(gs.save_game(), "30-win state saved")
	gs.win_streak = 0; gs.streak_pending = {"cash":0,"diamonds":0,"key":0}; gs.load_game()
	check(gs.win_streak == 30 and gs.streak_pending == {"cash":4,"diamonds":4,"key":4}, "30-win state and all unclaimed prizes survive restart")
	check(gs.reset_win_streak_after_loss(), "loss reset saved")
	gs.load_game()
	check(gs.win_streak == 0 and gs.streak_pending == {"cash":4,"diamonds":4,"key":4}, "earned prizes survive a loss and restart")
	for kind in ["cash","diamonds","key"]:
		var prize: Dictionary = gs.claim_streak_reward(kind)
		check(not prize.is_empty() and int(gs.streak_pending[kind]) == 3, "separate claim bank pays one " + kind)
	check(gs.cash == 12445 and gs.gems == 72 and gs.keys_collected == 1, "existing cash, diamond and key claim amounts unchanged")
	check(Choice.read_selection() == {"look":"shadow","weapon":"energy_sword"} and gs.is_superior_unlocked("crimson_blade"), "road and claims preserve other selections and ownership")

	# Cosmetic weapon emission follows the same grip and is absent from the 18
	# other weapons; these draw nodes never change stats, inventory, or save.
	var rig := Rig.new(); root.add_child(rig); rig.setup("standard","player"); rig.set_process(false)
	var before_effect_save := FileAccess.get_file_as_string(gs.SAVE_PATH)
	var combat := [gs.player_speed(), gs.player_damage(), gs.attack_cooldown(), gs.max_health()]
	for id in Choice.WEAPONS:
		rig.set_knife(id)
		var grip: Array = Meta.WEAPON_GRIP[id]
		var point := Vector2(float(grip[0]),float(grip[1]))
		check((rig.weapon_art.position + point).is_equal_approx(rig.weapon_fist - rig.wrist_anchor), id + " keeps original handle attachment")
		if id in ["magic_staff","shadow_blade"]:
			check(is_instance_valid(rig.weapon_aura) and rig.weapon_aura.weapon_id == id and rig.weapon_aura.show_behind_parent and rig.weapon_aura.art_size == rig.weapon_art.texture.get_size(), id + " has a decorative attached glow")
			var initial_time: float = rig.weapon_aura.time
			await create_timer(0.08).timeout
			check(rig.weapon_aura.time > initial_time, id + " emission animates over time")
		else:
			check(not is_instance_valid(rig.weapon_aura), id + " does not acquire an unrelated effect")
	check([gs.player_speed(), gs.player_damage(), gs.attack_cooldown(), gs.max_health()] == combat and FileAccess.get_file_as_string(gs.SAVE_PATH) == before_effect_save, "weapon visuals do not change combat or save")
	rig.free()

	# Real menu controls and live balance headers, including Shop keys.
	gs.cash = 12345; gs.gems = 67; gs.keys_collected = 1; gs.key_reserve = 0; gs.locker_board = {}
	gs.win_streak = 5; gs.streak_pending = {"cash":1,"diamonds":1,"key":0}; gs.streak_node_pending = {}; gs.streak_30_pending = 0; gs.save_game()
	root.size = Vector2i(720,1280)
	home = load("res://scenes/home/home.tscn").instantiate()
	root.add_child(home); current_scene = home; await frames()
	check(home.find_child("WinStreakFlameArtwork",true,false) != null and home.find_child("WinStreakGiftArtwork",true,false) == null, "home uses a flame instead of the gift")
	check(Choice.read_selection().look == "shadow" and home.card_art.rig.current_look == "shadow", "restoring Standard does not replace another selected character")
	# Test the presentation separately from the inherited JSON save format:
	# no huge synthetic number is saved during the in-memory 64-bit boundary.
	for amount in [123456789012, 9223372036854775807]:
		gs.cash = amount; gs.gems = amount; home._refresh_values(); await frames()
		check(amount_fits(home.cash_label, amount) and amount_fits(home.gems_label, amount), "Home exact in-memory balance fits " + str(amount))
	gs.cash = 12345; gs.gems = 67; home._refresh_values(); await frames()
	home._open_win_streak(); await frames()
	check(home.overlay.find_child("WinStreakRoad",true,false) != null and home.overlay.find_child("StreakClaimBankTitle",true,false) == null, "numbered road replaces the old claim bank")
	check(button(home.overlay,"StreakNode3") != null and button(home.overlay,"StreakNode5") != null and gs.can_claim_streak_node(3) and gs.can_claim_streak_node(5), "pre-existing earned claims remain available directly on their nodes")
	home._close_overlay(); await frames()
	for screen in ["CHARACTER","KNIFE","SHOP"]:
		match screen:
			"CHARACTER": home._open_assassins()
			"KNIFE": home._open_knives()
			"SHOP": home._open_shop()
		await frames()
		var header: Control = home.overlay.find_child("LiveWalletHeader",true,false)
		if screen != "SHOP":
			check(header == null, screen + " gallery has no wallet header")
			home._close_overlay(); await frames(); continue
		check(header != null, screen + " has a live wallet header")
		for kind in ["Cash","Diamonds"]:
			var value := label(header,kind + "HeaderValue")
			var pill: Control = header.find_child(kind + "HeaderPill",true,false)
			var icon: Control = header.find_child(kind + "HeaderIcon",true,false)
			var plus := button(header,kind + "HeaderButton")
			check(value != null and value.text == str(gs.cash if kind == "Cash" else gs.gems), screen + " shows live " + kind)
			check(pill != null and icon != null and pill.get_global_rect().grow(0.1).encloses(icon.get_global_rect()) and plus != null and plus.size.y >= 90, screen + " " + kind + " icon and touch target fit")
		gs.cash += 11; gs.gems += 2; await frames()
		check(label(header,"CashHeaderValue").text == str(gs.cash) and label(header,"DiamondsHeaderValue").text == str(gs.gems), screen + " updates while open")
		var cash_before_large: int = gs.cash; var gems_before_large: int = gs.gems
		for amount in [123456789012, 9223372036854775807]:
			gs.cash = amount; gs.gems = amount; await frames()
			check(amount_fits(label(header,"CashHeaderValue"),amount) and amount_fits(label(header,"DiamondsHeaderValue"),amount), screen + " exact in-memory balance fits " + str(amount))
		gs.cash = cash_before_large; gs.gems = gems_before_large; await frames()
		if screen == "SHOP":
			var key_pill: Control = header.find_child("KeysHeaderPill",true,false)
			var key_icon: Control = header.find_child("KeysHeaderIcon",true,false)
			check(key_pill != null and key_icon != null and key_icon.size == Vector2(60,60) and key_pill.get_global_rect().grow(0.1).encloses(key_icon.get_global_rect()), "shop key art is not oversized")
			gs.keys_collected = 2; await frames()
			check(label(header,"KeysHeaderValue").text == "2", "shop key header updates live like Home")
		else:
			check(header.find_child("KeysHeaderPill",true,false) == null, screen + " shows the requested two balances")
			button(header,"CashHeaderButton").pressed.emit(); await frames()
			check(home.overlay.find_child("KeysHeaderValue",true,false) != null, screen + " plus opens Shop")
		home._close_overlay(); await frames()
	home._open_knives(); await frames()
	for id in ["magic_staff","shadow_blade"]:
		var card: Control = home.overlay.find_child("WeaponCard_" + id,true,false)
		var aura = card.find_child("WeaponCardAura",true,false)
		check(aura != null and aura.weapon_id == id and aura.art_size.x > 1.0 and aura.art_size.y > 1.0, id + " selection card uses attached animated artwork")
		var old_time: float = aura.time; await create_timer(0.08).timeout
		check(aura.time > old_time, id + " selection-card effect changes over time")
	home._close_overlay(); await frames()

	# No callback, failed show and an unearned dismissal never animate or pay.
	ads._saved_reward_collections.clear()
	var initial_cash: int = gs.cash
	setup_ad(900,"cash"); ads._on_dismissed(900); await frames()
	check(gs.cash == initial_cash and not ads.has_saved_reward_collection() and home.find_child("AdRewardCollectionLayer",true,false) == null, "dismissed unearned ad has no false collection")
	setup_ad(901,"cash"); ads._on_show_failed(901,null); await frames()
	ads._on_earned_reward(901,RewardedItem.new(1,"cash")); await frames()
	check(gs.cash == initial_cash and not ads.has_saved_reward_collection() and home.find_child("AdRewardCollectionLayer",true,false) == null, "failed ad and its rejected callback have no collection")

	# A genuine earned callback is saved before enqueue; the animation waits
	# for the fullscreen ad to close and is removed/acknowledged only afterward.
	home._open_shop(); await frames()
	setup_ad(902,"cash"); ads._on_earned_reward(902,RewardedItem.new(99999,"untrusted"))
	check(gs.cash == initial_cash + 500 and ads.has_saved_reward_collection() and int(ads.peek_saved_reward_collection().amount) == 500, "saved fixed cash amount queues one visual")
	await frames()
	check(home.find_child("CashCollectionEffect",true,false) == null, "collection never runs under a fullscreen ad")
	ads._on_earned_reward(902,RewardedItem.new(1,"cash")); ads._on_dismissed(902); await frames()
	var cash_effect: Control = home.find_child("CashCollectionEffect",true,false)
	check(cash_effect != null and cash_effect.find_children("FlyingCash*","TextureRect",true,false).size() == 6 and label(cash_effect,"CollectedCashAmount").text == "+500 CASH", "saved cash plays a six-icon collection animation")
	check(ads._saved_reward_collections.size() == 1 and gs.cash == initial_cash + 500, "duplicate callback cannot duplicate the event or payment")
	await wait_animation()
	check(not ads.has_saved_reward_collection() and home.find_child("AdRewardCollectionLayer",true,false) == null, "completed animation acknowledges only its own event")
	gs.load_game(); check(gs.cash == initial_cash + 500, "animated cash was already durable")

	# Late earned events survive the absence of a Home scene. On return they are
	# shown once, without a second credit. The visual queue is session-local.
	home.queue_free(); await frames(); home = null
	setup_ad(903,"diamonds"); ads._on_dismissed(903); ads._finish_session(903)
	var old_gems: int = gs.gems
	ads._on_earned_reward(903,RewardedItem.new(1,"wrong sdk label"))
	check(gs.gems == old_gems + 10 and ads.has_saved_reward_collection() and ads.peek_saved_reward_collection().kind == "diamonds", "late earned callback saves and queues while Home is absent")
	home = load("res://scenes/home/home.tscn").instantiate(); root.add_child(home); current_scene = home; await frames()
	check(home.find_child("DiamondCollectionEffect",true,false) != null, "next Home presents the late saved reward")
	await wait_animation()
	check(not ads.has_saved_reward_collection() and gs.gems == old_gems + 10, "late reward animation completes without a second grant")

	# Force a write error separately for all three rewards. Nothing animates on
	# the failed write; retry queues exactly one saved event of the right kind.
	gs.keys_collected = 0; gs.key_reserve = 0; gs.locker_board = {}; gs.save_game()
	var obstruction := ProjectSettings.globalize_path(gs.SAVE_PATH + ".tmp")
	for spec in [["cash",910],["diamonds",911],["key",912]]:
		var kind := String(spec[0]); var token := int(spec[1])
		var cash_before: int = gs.cash; var gems_before: int = gs.gems; var keys_before: int = gs.keys_collected
		check(DirAccess.make_dir_absolute(obstruction) == OK, kind + " synthetic write obstruction created")
		print("EXPECTING synthetic save error: ",kind," ad reward")
		setup_ad(token,kind); ads._on_earned_reward(token,RewardedItem.new(1,kind))
		ads._on_earned_reward(token,RewardedItem.new(1,kind)); ads._on_dismissed(token); await frames()
		check(ads.pending_credit and ads._pending_for(kind) == 1 and not ads.has_saved_reward_collection() and home.find_child("AdRewardCollectionLayer",true,false) == null, kind + " failed save neither grants nor animates")
		check(gs.cash == cash_before and gs.gems == gems_before and gs.keys_collected == keys_before, kind + " failed save rolls back")
		check(DirAccess.remove_absolute(obstruction) == OK, kind + " synthetic write obstruction removed")
		ads._retry_credit(); await frames()
		var name := "CashCollectionEffect" if kind == "cash" else ("DiamondCollectionEffect" if kind == "diamonds" else "KeyCollectionEffect")
		var effect: Control = home.find_child(name,true,false)
		check(not ads.pending_credit and ads._saved_reward_collections.size() == 1 and effect != null, kind + " retry queues and displays one saved effect")
		check(gs.cash == cash_before + (500 if kind == "cash" else 0) and gs.gems == gems_before + (10 if kind == "diamonds" else 0) and gs.keys_collected == keys_before + (1 if kind == "key" else 0), kind + " retry pays exactly the existing amount")
		ads._on_earned_reward(token,RewardedItem.new(1,kind))
		check(ads._saved_reward_collections.size() == 1, kind + " duplicate retry callback cannot add an effect")
		await wait_animation()
		check(not ads.has_saved_reward_collection(), kind + " animation completes and clears")

	# A third key still opens its saved board immediately, with feedback above
	# the board and no pointer interception. The visual is not a gameplay gate.
	gs.keys_collected = 2; gs.key_reserve = 0; gs.locker_board = {}; gs.save_game()
	setup_ad(920,"key"); ads._on_earned_reward(920,RewardedItem.new(1,"key")); await frames()
	check(gs.locker_ready() and not is_instance_valid(home.active_locker) and home.find_child("KeyCollectionEffect",true,false) == null, "third key is saved but does not cover fullscreen ad")
	ads._on_dismissed(920); await frames()
	var visual_layer: Control = home.find_child("AdRewardCollectionLayer",true,false)
	check(is_instance_valid(home.active_locker) and visual_layer != null and visual_layer.mouse_filter == Control.MOUSE_FILTER_IGNORE, "saved key opens locker and shows non-blocking collection")
	await wait_animation()
	check(not ads.has_saved_reward_collection() and gs.locker_ready(), "visual completion cannot consume or reroll the saved locker")

	# Pause keeps the established actions while using the new cohesive assets.
	home.queue_free(); await frames(); home = null
	gs.locker_board = {}; gs.keys_collected = 0; gs.current_level = 4; gs.unlocked_level = 4; gs.save_game()
	gs.start_level(4); await frames()
	var lv = current_scene; lv.set_physics_process(false); lv._pause(); await frames()
	for name in ["PauseResumeButton","PauseRetryButton","PauseHomeButton"]:
		var b := button(lv.overlay,String(name))
		var style: StyleBoxFlat = b.get_theme_stylebox("normal") as StyleBoxFlat
		check(b != null and b.size.y >= 90 and style != null and b.icon == null and b.pressed.get_connections().size() > 0, String(name) + " has a clean flat face and its real action")
	print("STREAK / AD / HEADERS / WEAPON REFRESH 12: %d checks, %d failures (offline synthetic callbacks)" % [checks,failures])
	quit(1 if failures else 0)
