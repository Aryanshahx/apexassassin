extends SceneTree
## Real game/menus with isolated synthetic saves; no live ads or device claims.
const Choice := preload("res://scripts/game/ten_character_selection.gd")
var checks := 0
var failures := 0
func _init() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", message)
func frames(n: int = 3) -> void:
	for i in range(n): await process_frame
func labels(root_node: Node) -> String:
	var result := ""
	for label: Label in root_node.find_children("*", "Label", true, false): result += " " + label.text
	return result

func run() -> void:
	Choice.free_roster = true # Explicit free-preview fixture.
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing integration test outside disposable synthetic data"); quit(1); return
	root.size = Vector2i(720, 1280)
	var gs = root.get_node("GameState")
	gs.sound_enabled = false; gs.haptics_enabled = false
	gs.cash = 5000; gs.gems = 50; gs.current_level = 1; gs.unlocked_level = 1
	gs.locker_board = {}; gs.locker_deferred16 = false; gs.keys_collected = 0; gs.key_reserve = 0
	gs.standard_unlocks = {"standard":true}; gs.weapon_unlocks = {"energy_sword":true}
	gs.peak_stock = {"grenade":3,"smoke":3}; gs.peak_capacity_level = {"grenade":1,"smoke":1}; gs.peak_coverage_level = {"grenade":1,"smoke":1}
	check(gs.save_game() and Choice.save_selection("piper", "energy_sword"), "synthetic Piper loadout saved")
	gs.start_level(1); await frames()
	var lv = current_scene
	lv.set_physics_process(false)
	lv.player_rig.set_process(false)
	check(lv.gates.is_empty() and lv.player_pos.is_equal_approx(lv._cell_center(lv.data.spawn[0],lv.data.spawn[1])) and not lv.arrival_fx.enabled,"level one uses the saved spawn without an entrance gate")
	var manual := preload("res://scripts/game/map_gate.gd").new()
	manual.install(lv,lv.player_pos,Vector2.DOWN,2)
	check(manual.blocks(lv.player_pos-Vector2.DOWN*20,lv.player_pos) and manual.tap(lv.player_pos),"tap opens a closed manual gate")
	manual.tick(lv,0.4)
	check(not manual.blocks(lv.player_pos-Vector2.DOWN*20,lv.player_pos),"open gate allows crossing")
	manual.queue_free()
	check(lv.player_rig.current_look == "piper" and lv.player_rig.current_weapon == "energy_sword", "real level loads Piper and equipped weapon")
	var origin: Vector2 = load("res://tests/v65_test_fixtures.gd").open_arena(lv)
	lv.player_pos = origin
	lv.player_face = 0.0
	lv.player_path = PackedVector2Array([origin + Vector2(0, -70)])
	lv.attack_target16 = -1
	var angle_before: float = lv.player_face
	lv._move_player(1.0 / 60.0)
	check(absf(angle_difference(angle_before, lv.player_face)) <= deg_to_rad(18.001) and lv.player_pos.is_equal_approx(origin), "a sharp turn stays under 1080 degrees per second without side-walking")
	var advanced := false
	for i in range(20):
		var prior: Vector2 = lv.player_pos
		var prior_angle: float = lv.player_face
		lv._move_player(1.0 / 60.0)
		check(absf(angle_difference(prior_angle, lv.player_face)) <= deg_to_rad(18.001), "movement turn cap frame %d" % i)
		var displacement: Vector2 = lv.player_pos - prior
		if displacement.length_squared() > 0.0001:
			advanced = true
			check(absf(angle_difference(displacement.angle(), lv.player_face)) < 0.001, "movement and facing are aligned frame %d" % i)
	check(advanced, "the player starts moving after completing the turn")
	var g: Dictionary = lv.guards[0]
	lv.guards.clear(); lv.guards.append(g)
	lv.total = 99; lv.kills = 0; lv.finished = false
	lv.player_pos = origin; lv.player_face = 0.0; lv.player_path.clear()
	g.pos = origin + Vector2(40, 0); g.face = 0.0; g.state = lv.GState.ALERT; g.alive = true; g.hp = 9999; g.rig.visible = true
	lv.attack_cd = 0.0; lv._cancel_melee16()
	var cash_before: int = gs.cash
	lv.hunt_target = -1
	lv._auto_attack()
	check(lv.attack_target16 == -1 and g.alive, "proximity alone never starts melee")
	lv.hunt_target = 0; lv._auto_attack()
	check(not g.alive and lv.kills == 1 and gs.cash > cash_before and lv.player_rig.state == "attack", "instant kill and loot while the swing plays")
	check(is_equal_approx(lv.player_rig.attack_speed16, 2.60), "gameplay strike speed")
	lv.player_rig._process(0.0575)
	check(lv.player_rig.pose16.slash.visible, "slash still plays")
	var cash_after: int = gs.cash
	lv._auto_attack()
	check(lv.kills == 1 and gs.cash == cash_after, "one strike cannot credit twice")
	for speed in [1.0,2.0]:
		g.alive = true; g.hp = 9999; g.rig.visible = true
		lv.player_face = PI; lv.hunt_target = 0; lv.player_rig.set_attack_speed(speed)
		lv._auto_attack()
		check(not g.alive and lv.player_face == PI, "no waiting for turn or attack animation")
	lv.player_rig.set_attack_speed(2.60)
	g.alive = true; g.hp = 9999; g.rig.visible = true; lv.player_face = 0.0; lv.hunt_target = 0
	lv.blocking_rects.append(Rect2(origin + Vector2(18,-10), Vector2(4,20)))
	cash_before = gs.cash; lv._auto_attack()
	check(g.alive and lv.attack_target16 < 0 and gs.cash == cash_before, "cover prevents a hit without credit")
	lv.blocking_rects.clear()
	# A facing guard dies immediately, with the animation independent of damage.
	g.face = PI; g.state = lv.GState.ALERT; g.pos = origin + Vector2(40, 0)
	lv.player_face = 0.0; lv.attack_cd = 0.0; lv.hunt_target = 0; lv._auto_attack()
	lv.invuln = 0.0; lv.player_hp = 100.0
	check(lv._damage_player(1.0) and lv.player_hp == 99.0 and not g.alive and lv.kills == 4, "front strike lands before the next damage tick")
	lv._advance_melee16(0.16)
	check(not g.alive and lv.kills == 4 and lv.strike_flash > 0.0 and not lv.strike_silent, "front impact kills the alert guard exactly once")
	g.alive = true; g.hp = 9999; g.rig.visible = true; g.face = 0.0
	lv.attack_cd = 0.0; lv.hunt_target = 0; lv._auto_attack()
	lv.invuln = 0.0; lv.player_hp = 1.0
	var same_rig: Node2D = lv.player_rig
	check(lv._damage_player(2.0) and lv.finished and lv.attack_target16 < 0 and lv.player_rig.dead and lv.player_path.is_empty(), "death stops controls and enters the existing defeat flow")
	lv._resume_from_revive15(lv.attempt_id15, false)
	check(not lv.finished and lv.player_rig == same_rig and not lv.player_rig.dead and lv.revive_shield_left15 == 3.0, "revive restores the same attempt and three-second shield")
	lv.queue_free(); current_scene = null; await frames()

	gs.locker_board = {}; gs.locker_deferred16 = false
	var home: Control = load("res://scenes/home/home.tscn").instantiate()
	root.add_child(home); current_scene = home; await frames()
	home._open_knives(); await frames()
	var weapon_action := home.find_child("EquipWeapon", true, false) as Button
	for kind in ["grenade", "smoke"]:
		var card := home.find_child("GrenadeSkillCard" if kind == "grenade" else "SmokeSkillCard", true, false) as Control
		var upgrade := card.find_child("OpenGrenadeUpgrade" if kind == "grenade" else "OpenSmokeUpgrade", true, false) as Button
		var refill := card.find_child("BuyGrenade" if kind == "grenade" else "BuySmoke", true, false) as Button
		var face := refill.find_child("ThinButtonFace", true, false) as Control
		check(upgrade != null and refill != null and face != null and approximately(face.size.y, weapon_action.size.y), kind + " uses the same thin visual height as weapon buttons")
		check(refill.size.y >= 96.0 and upgrade.size.y >= 96.0 and card.find_child("RefillHint", true, false) == null, kind + " keeps a large touch area without the refill label")
	check(not labels(home.overlay).contains("REFILL +1"), "no REFILL +1 caption appears below the skill controls")
	cash_before = gs.cash; var stock: int = gs.peak_skill_count("grenade")
	home._buy_peak_skill("grenade"); await frames()
	check(gs.cash == cash_before - 100 and gs.peak_skill_count("grenade") == stock + 1, "grenade refill still saves one for 100 cash")
	cash_before = gs.cash; stock = gs.peak_skill_count("smoke")
	home._buy_peak_skill("smoke"); await frames()
	check(gs.cash == cash_before - 75 and gs.peak_skill_count("smoke") == stock + 1, "smoke refill still saves one for 75 cash")
	home._open_assassins(); await frames()
	check(Choice.free_roster and not gs.buy_standard("shadow", 600), "free access blocks paid character transactions")
	for id in Choice.ACTIVE_STANDARDS:
		var card := home.find_child("LookCard_" + id, true, false)
		var preview = card.find_child("RunningCharacterWithEquippedWeapon", true, false)
		var action := card.find_child("EquipLook", true, false) as Button
		check(preview != null and not preview.preview_idle and preview.rig.moving and preview.rig.current_weapon == "energy_sword" and action.text in ["Equip", "Equipped"], id + " card has the animated walking, equipped weapon and free action")
	var old_cash: int = gs.cash
	home._on_look_pressed("tidal_ronin"); await frames()
	check(Choice.read_selection().look == "tidal_ronin" and gs.cash == old_cash, "equipping a free character changes no wallet")
	var selected_card := home.find_child("LookCard_tidal_ronin", true, false)
	var chosen_preview = selected_card.find_child("RunningCharacterWithEquippedWeapon", true, false)
	check(chosen_preview._bounce != null, "a small bounce starts on the newly selected walking preview")
	var wallet_before := [gs.cash, gs.gems]
	var owned_before: Dictionary = gs.superior_unlocks.duplicate(true)
	home._open_assassins("superior"); await frames()
	check(home.find_child("SuperiorCharacterGrid", true, false).get_child_count() == 22 and Choice.playable("warrior_monk") == Choice.FEATURED, "22 champions replace archived selections")
	for champion in Choice.CHAMPIONS:
		var tile := home.find_child("LookCard_" + champion, true, false) as Control
		var walker = tile.find_child("RunningCharacterWithEquippedWeapon", true, false)
		check(tile.custom_minimum_size.y == 232 and walker.collection_card and is_equal_approx(walker.display_zoom, 1.38) and walker.rig.moving, champion + " uses full-size walking preview")
	home._on_look_pressed(Choice.FEATURED); await frames()
	check(Choice.read_selection().look == Choice.FEATURED and [gs.cash, gs.gems] == wallet_before and gs.superior_unlocks == owned_before, "free Superior selection preserves wallets and permanent unlocks")
	home._close_overlay(); await frames()

	# Fixed board values stand in for an already saved board; no reroll is allowed.
	gs.gems = 50; gs.superior_unlocks = {}; gs.locker_deferred16 = false
	gs.locker_board = {"reward_version":2,"character_id":"frost_tech","character_slot":4,"amounts":[5,6,7,8,9,10,11,12,13],"opened":[],"eligible":true}
	check(gs.save_game(), "fixed synthetic locker board saved")
	home._show_pending_locker(); await frames()
	var ui = home.active_locker
	var expected_name := String(Choice.LOOK_LABELS["frost_tech"]).to_upper()
	check(ui != null and ui.buttons.size() == 9, "saved locker shows nine buttons")
	check(ui != null and ui.feature_name.text == expected_name, "saved locker features " + expected_name)
	check(ui != null and ui.feature_art.has_node("PrizeRunner/RunningEquippedCharacter") and ui.feature_art.texture == Choice.portrait("frost_tech"), "saved locker shows the selected Superior portrait")
	check(ui != null and ui.feature_bonus.text == "+35% HEALTH", "saved locker shows the boosted 35 percent health bonus")
	check(not labels(ui).contains("THREE KEYS") and not labels(ui).contains("NINE LOCKERS") and ui.find_child("LockerSubtitle",true,false) == null, "excluded reference caption is absent")
	check(ui.diamonds_saved.text.begins_with("0 ") and ui.remaining.text.begins_with("3 "), "reference amounts are not hard-coded")
	for safe in [Rect2(0,0,720,1280), Rect2(15,55,680,1110), Rect2(0,0,320,568), Rect2(10,10,700,360)]:
		ui._layout_in_safe_rect(safe)
		check(safe.grow(0.1).encloses(Rect2(ui.stage.position, ui.stage.size * ui.stage.scale)), "locker stays inside safe area " + str(safe))
	ui._fit()
	ui._pick(0); await frames()
	check(gs.gems == 55 and gs.locker_board.opened.size() == 1 and ui.diamonds_saved.text.begins_with("5 ") and ui.remaining.text.begins_with("2 "), "first actual reward and remaining picks update from saved data")
	var saved_board: Dictionary = gs.locker_board.duplicate(true)
	var save_bytes := FileAccess.get_file_as_string(gs.SAVE_PATH)
	ui._close_board(); await frames()
	check(gs.locker_deferred16 and home.active_locker == null and gs.locker_board == saved_board and FileAccess.get_file_as_string(gs.SAVE_PATH) == save_bytes, "close postpones the exact board without modifying the save")
	home._show_pending_locker(); await frames()
	check(home.active_locker == null, "postponed locker does not immediately cover Home again")
	home._reopen_locker_from_keys16(); await frames()
	ui = home.active_locker
	check(ui != null and ui.buttons[0].disabled and gs.locker_board == saved_board, "Home keys reopen the same partially used board")
	ui._pick(4); ui._pick(2); await frames()
	check(gs.is_superior_unlocked("frost_tech") and gs.gems == 62 and gs.locker_board.opened.size() == 3 and ui.done.visible, "remaining saved character and diamond rewards pay once")
	ui._pick(2)
	check(gs.gems == 62 and gs.locker_board.opened.size() == 3, "fourth or duplicate pick cannot pay")
	ui._finish(); await frames(); gs.load_game()
	check(not gs.locker_pending() and gs.gems == 62 and gs.is_superior_unlocked("frost_tech"), "completed board and exact rewards survive reload")
	home.queue_free(); current_scene = null; await frames()

	# A locker closed during gameplay stays deferred, but must not trap the
	# next victory on a screen whose locker is deliberately suppressed.
	gs.locker_deferred16 = false
	gs.locker_board = {"reward_version":2,"character_id":"crimson_blade","character_slot":4,"amounts":[5,6,7,8,9,10,11,12,13],"opened":[],"eligible":true}
	check(gs.save_game(), "gameplay locker board saved")
	gs.start_level(1); await frames(5)
	lv = current_scene; lv.set_physics_process(false)
	lv._show_locker(); await frames()
	ui = lv.locker_ui
	check(ui != null, "saved locker can open during gameplay")
	ui._pick(0); saved_board = gs.locker_board.duplicate(true)
	ui._close_board(); await frames()
	check(gs.locker_deferred16 and lv.locker_ui == null and gs.locker_board == saved_board and current_scene == lv, "closing a gameplay locker preserves it and returns to the level")
	lv._victory_finished15(); await frames(5)
	check(current_scene != null and current_scene.scene_file_path == "res://scenes/home/home.tscn" and gs.locker_board == saved_board, "a later victory returns Home instead of getting stuck behind a deferred locker")
	home = current_scene
	check(home.active_locker == null, "deferred board does not automatically reopen on the Home transition")
	var restarted = load("res://scripts/game/game_state.gd").new()
	restarted.load_game()
	check(not restarted.locker_deferred16 and restarted.locker_board == saved_board and restarted.gems == gs.gems, "a fresh state instance reloads the unchanged board without persisting the session-only defer flag")
	restarted.free()
	home._reopen_locker_from_keys16(); await frames()
	ui = home.active_locker
	check(ui != null and ui.buttons[0].disabled and gs.locker_board == saved_board, "Home keys resume the same board after the victory transition")
	ui._pick(1); ui._pick(2); ui._finish(); await frames()
	check(not gs.locker_pending(), "resumed gameplay board finishes through the normal three-key rule")

	# If it was opened by the victory transition itself, close also returns
	# Home rather than orphaning the outcome screen or discarding the board.
	gs.locker_board = {"reward_version":2,"character_id":"gold_knight","character_slot":4,"amounts":[2,3,4,5,6,7,8,9,10],"opened":[],"eligible":true}
	gs.locker_deferred16 = false; check(gs.save_game(), "outcome locker board saved")
	gs.start_level(1); await frames(5)
	lv = current_scene; lv.set_physics_process(false); lv._outcome_locker_pending15 = true
	lv._show_locker(); await frames(); ui = lv.locker_ui
	check(ui != null, "outcome can present the saved locker")
	saved_board = gs.locker_board.duplicate(true)
	ui._close_board(); await frames(5)
	check(current_scene != null and current_scene.scene_file_path == "res://scenes/home/home.tscn" and gs.locker_deferred16 and gs.locker_board == saved_board, "closing an outcome locker returns Home while preserving every unspent pick")
	home = current_scene
	home._open_shop()
	await frames()
	var toggle = home.overlay.find_child("SpecialOffers",true,false)
	check(toggle == null and home.overlay.find_child("SpecialList",true,false).is_visible_in_tree(), "offers appear directly in shop")
	await frames()
	var lights = home.overlay.find_children("RotatingGlow","ColorRect",true,false)
	check(lights.size() == 4 and lights.all(func(light): return light.material is ShaderMaterial and light.mouse_filter == Control.MOUSE_FILTER_IGNORE), "all four offer previews have nonblocking animated backlights")
	var ads = root.get_node("Ads")
	var token := 900
	var initial_cash: int = gs.cash
	ads._reward_sessions[token] = {"kind":"cash","context":{"special":"jackal"},"earned":false,"failed":true,"closed":true}
	ads._on_earned_reward(token,null)
	check(gs.special_views.is_empty(), "failed ads grant nothing")
	ads._reward_sessions.erase(token)
	for id in Choice.Special.ITEMS:
		var button = home.overlay.find_child("Unlock_" + id,true,false)
		check(button != null and button.is_visible_in_tree(), id + " offer is displayed")
		for step in range(1,6):
			token += 1
			ads._reward_sessions[token] = {"kind":"cash","context":{"special":id},"earned":false,"failed":false,"closed":true}
			ads._on_earned_reward(token,null)
			ads._on_earned_reward(token,null)
			gs.load_game()
			check(gs.special_views[id] == step and gs.cash == initial_cash, id + " saved once per ad with no cash")
			ads._reward_sessions.erase(token)
			if step < 5:
				check(not Choice.Special.owned(id), id + " stays locked until five")
		check(button.text == "EQUIP", id + " available after fifth ad")
		button.pressed.emit()
		check(id in Choice.read_selection().values(), id + " equipped")
		check(button.disabled and button.text == "EQUIPPED", id + " selected")
	for pair in [["jackal","orbit_disc"],["nautilus","stingray"]]:
		check(Choice.save_selection(pair[0],pair[1]),"save unlocked pair")
		gs.start_level(1)
		await frames(5)
		lv = current_scene
		lv.set_physics_process(false)
		check(lv.player_rig.current_look == pair[0] and lv.player_rig.current_weapon == pair[1], "special loadout in gameplay")
		lv.player_rig.play_anim("attack",true)
		lv.player_rig._process(0.05)
		check(lv.player_rig.weapon_art.texture == Choice.Special.art(pair[1]), "equipped art during strike")
		var arena: Vector2 = load("res://tests/v65_test_fixtures.gd").open_arena(lv)
		lv.player_pos = arena
		lv.guards[0].pos = arena + Vector2.RIGHT * (gs.attack_range()*1.35 if pair[1]=="stingray" else 32.0)
		lv.guards[1].pos = lv.guards[0].pos + Vector2.DOWN*28
		lv.player_path.clear()
		lv.hunt_target = 0
		lv._auto_attack()
		check(not lv.guards[0].alive and lv.guards[1].alive == (pair[1]=="stingray"),"special reach or cleave")
	gs.start_level(2)
	await frames(5)
	lv = current_scene
	lv.arrival_fx.tick(lv,2.0,true)
	check(not lv.arrival_fx.beam.is_finite() and lv.arrival_fx.shots.is_empty(),"level two has no strikes")
	gs.start_level(31)
	await frames(5)
	check(not current_scene.arrival_fx.enabled, "level 31 is still safe from airstrikes")
	gs.start_level(32)
	await frames(5)
	lv = current_scene
	lv.set_physics_process(false)
	check(lv.player_rig.current_look == "nautilus" and lv.player_rig.current_weapon == "stingray", "special loadout in gameplay")
	check(lv.arrival_fx.enabled, "level 32 introduces airstrikes")
	var blast: Vector2 = lv.guards[0].pos
	lv.guards[1].pos = blast + Vector2(20,0)
	lv.guards[2].pos = blast + Vector2(200,0)
	lv.arrival_fx.shots.append({"point":blast,"time":-0.01,"second":false})
	lv.arrival_fx.tick(lv,0.02,false)
	var hits: int = lv.kills
	lv.strike_enemies(blast,50)
	check(not lv.guards[0].alive and not lv.guards[1].alive and lv.guards[2].alive and hits == lv.kills, "blast kills once inside radius only")
	current_scene.queue_free(); current_scene = null; await frames()
	gs.pending_bonus_level = 10
	gs.start_level(10)
	await frames(5)
	lv = current_scene
	check(lv.is_bonus_level and lv.hud.has_node("BonusIntro") and not lv.arrival_fx.enabled, "bonus intro appears without a scanner")
	current_scene.queue_free(); current_scene = null; await frames()
	print("REFRESH 16 UI / COMBAT: ", checks, " checks; ", failures, " failures")
	quit(1 if failures else 0)

func approximately(a: float, b: float) -> bool:
	return absf(a - b) < 0.01
