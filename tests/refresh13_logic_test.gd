extends SceneTree
## Synthetic accounts only. This covers save migration, upgrades, carry limits,
## coverage and atomic numbered streak claims; it never uses a player's save.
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
func write_json(path: String, value: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null: check(false, "write synthetic fixture"); return
	file.store_string(JSON.stringify(value)); file.close()
func total_keys(gs) -> int:
	return gs.keys_collected + gs.key_reserve + (3 if gs.locker_pending() else 0)

func run() -> void:
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing test outside disposable user data"); quit(1); return
	var gs = root.get_node("GameState")
	gs.sound_enabled = false; gs.haptics_enabled = false
	check(gs.peak_upgrade_level("grenade","capacity") == 1 and gs.peak_upgrade_level("smoke","capacity") == 1, "new account starts with one carry slot per skill")
	check(gs.peak_upgrade_level("grenade","coverage") == 1 and gs.peak_upgrade_level("smoke","coverage") == 1, "new account starts at base coverage")
	var old := {"schema":4,"cash":7654,"gems":81,"current_level":21,"unlocked_level":29,
		"keys_collected":2,"key_reserve":5,"win_streak":31,"peak_stock":{"grenade":12,"smoke":7},
		"streak_pending":{"cash":3,"diamonds":2,"key":4},"upgrades":{"health":2},"sound_enabled":false,"haptics_enabled":false}
	write_json(gs.SAVE_PATH, old); gs.load_game()
	check(gs.cash == 7654 and gs.gems == 81 and gs.current_level == 21 and gs.unlocked_level == 29 and gs.upgrades.health == 2, "old level, wallet and stat upgrades survive")
	check(gs.peak_skill_count("grenade") == 12 and gs.peak_skill_count("smoke") == 7, "all previously purchased skill stock survives")
	check(gs.peak_upgrade_level("grenade","capacity") == 1 and gs.peak_upgrade_level("smoke","capacity") == 1, "old saves start at the new single-slot carry level without losing reserve")
	check(gs.peak_upgrade_level("grenade","coverage") == 1 and gs.peak_upgrade_level("smoke","coverage") == 1, "old saves start with original coverage")
	check(gs.streak_pending == {"cash":3,"diamonds":2,"key":4} and gs.streak_30_pending == 1, "old pending rewards survive and an active 30-plus streak gets one bonus")
	for pair in [["cash",3],["diamonds",2],["key",4]]:
		var total := 0
		for node in gs._streak_nodes_for_kind(String(pair[0])): total += gs.streak_node_count(int(node))
		check(total == int(pair[1]), "legacy " + String(pair[0]) + " claims map to numbered nodes without loss")
	check(gs.save_game(), "migrated save commits")
	gs.load_game()
	check(gs.streak_30_pending == 1 and gs.peak_stock == {"grenade":12,"smoke":7}, "migration is stable across reload")
	old.win_streak = 29; write_json(gs.SAVE_PATH, old); gs.load_game()
	check(gs.streak_30_pending == 0, "a pre-30 legacy streak does not invent the nine-key reward")

	# Published prices, caps, invalid choices, no stock loss and save recovery.
	gs.cash = 30000; gs.peak_stock = {"grenade":12,"smoke":7}
	gs.peak_capacity_level = {"grenade":1,"smoke":1}; gs.peak_coverage_level = {"grenade":1,"smoke":1}
	check(gs.save_game(), "fresh upgrade fixture saved")
	var prices := {"grenade":{"capacity":[1800,3600],"coverage":[2700,5400]},"smoke":{"capacity":[1350,2700],"coverage":[2025,4050]}}
	for kind in ["grenade","smoke"]:
		for upgrade in ["capacity","coverage"]:
			for step in range(2):
				var price: int = prices[kind][upgrade][step]
				var before: int = gs.cash; var stock: int = gs.peak_skill_count(kind)
				check(gs.peak_upgrade_price(kind,upgrade) == price and gs.peak_upgrade_level(kind,upgrade) == step+1, kind+"/"+upgrade+" published step "+str(step+1))
				check(gs.buy_peak_upgrade(kind,upgrade) and gs.cash == before-price and gs.peak_skill_count(kind) == stock, kind+"/"+upgrade+" buys once without altering stock")
				gs.load_game()
				check(gs.peak_upgrade_level(kind,upgrade) == step+2 and gs.cash == before-price and gs.peak_skill_count(kind) == stock, kind+"/"+upgrade+" survives reload")
			check(gs.peak_upgrade_price(kind,upgrade) == 0 and not gs.buy_peak_upgrade(kind,upgrade), kind+"/"+upgrade+" stops at level three")
	check(not gs.buy_peak_upgrade("unknown","capacity") and not gs.buy_peak_upgrade("grenade","bogus"), "invalid upgrades cannot spend cash")
	check(is_equal_approx(gs.peak_coverage_multiplier("grenade"),1.5) and is_equal_approx(gs.peak_coverage_multiplier("smoke"),1.5), "maximum coverage uses 150 percent radius")
	gs.peak_capacity_level.grenade = 1; gs.cash = 199; gs.save_game()
	check(not gs.buy_peak_upgrade("grenade","capacity") and gs.cash == 199 and gs.peak_upgrade_level("grenade","capacity") == 1, "insufficient cash changes nothing")
	gs.cash = 2000; gs.save_game()
	var obstruction := ProjectSettings.globalize_path(gs.SAVE_PATH + ".tmp")
	var prior_file := FileAccess.get_file_as_string(gs.SAVE_PATH)
	check(DirAccess.make_dir_absolute(obstruction) == OK, "upgrade failure fixture created")
	print("EXPECTING synthetic save error: skill upgrade rollback")
	check(not gs.buy_peak_upgrade("grenade","capacity") and gs.cash == 2000 and gs.peak_upgrade_level("grenade","capacity") == 1 and gs.peak_skill_count("grenade") == 12, "failed upgrade restores money, level and stock")
	check(FileAccess.get_file_as_string(gs.SAVE_PATH) == prior_file, "failed upgrade leaves saved bytes unchanged")
	check(DirAccess.remove_absolute(obstruction) == OK, "upgrade failure fixture removed")
	gs.load_game(); check(gs.cash == 2000 and gs.peak_upgrade_level("grenade","capacity") == 1, "failed upgrade stays rolled back after reload")

	# A real level equips only the carry limit; reserve is not consumed or lost.
	gs.current_level=1; gs.unlocked_level=1; gs.pending_bonus_level=0; gs.active_bonus_level=0
	gs.locker_board={}; gs.keys_collected=0; gs.key_reserve=0; gs.win_streak=0; gs.streak_pending={"cash":0,"diamonds":0,"key":0}; gs.streak_node_pending={}; gs.streak_30_pending=0
	gs.peak_stock={"grenade":7,"smoke":8};gs.peak_capacity_level={"grenade":1,"smoke":1};gs.peak_coverage_level={"grenade":1,"smoke":1};gs.save_game()
	var lv = load("res://scenes/level/level.tscn").instantiate();root.add_child(lv);current_scene=lv;lv.set_physics_process(false);await frames()
	check(lv.peak_carried_count("grenade") == 1 and lv.peak_carried_count("smoke") == 1, "attempt equips only one of each")
	gs.peak_coverage_level.smoke = 2
	lv._use_peak_skill("smoke")
	check(gs.peak_skill_count("smoke") == 7 and lv.peak_carried_count("smoke") == 0 and lv.peak_flights.size() == 1, "first use throws one smoke and consumes one saved item")
	lv._use_peak_skill("smoke")
	check(gs.peak_skill_count("smoke") == 7 and lv.peak_flights.size() == 1 and lv.peak_aim_help.text.contains("Carry limit"), "reserve cannot be used past this attempt's limit")
	lv.peak_control.refresh()
	check(lv.peak_control.smoke_button.get_node("ChoiceLabel").text == "SMOKE x0", "HUD displays the carried count, not the reserve")
	gs.peak_coverage_level.smoke = 3
	lv._update_peak_skills(0.60)
	check(lv.peak_smoke.size() == 1 and is_equal_approx(float(lv.peak_smoke[0].radius), 106.25), "a projectile keeps its release-time radius through landing")
	gs.load_game(); check(gs.peak_skill_count("smoke") == 7, "unused smoke reserve remains saved")
	lv.queue_free();await frames()
	gs.peak_capacity_level={"grenade":3,"smoke":2};gs.peak_coverage_level={"grenade":1,"smoke":1};gs.save_game()
	lv=load("res://scenes/level/level.tscn").instantiate();root.add_child(lv);current_scene=lv;lv.set_physics_process(false);await frames()
	check(lv.peak_carried_count("grenade") == 3 and lv.peak_carried_count("smoke") == 2, "next attempt automatically equips upgraded capacity")
	check(lv.guards.size() >= 2, "real test level contains guards")
	var old_grenades: int = gs.peak_skill_count("grenade")
	for i in range(3):
		lv._use_peak_skill("grenade")
		check(lv.peak_flights.size() == i+1 and gs.peak_skill_count("grenade") == old_grenades-i-1, "grenade use %d launches exactly one projectile" % (i+1))
	lv._use_peak_skill("grenade")
	check(lv.peak_flights.size() == 3 and gs.peak_skill_count("grenade") == old_grenades-3 and lv.peak_carried_count("grenade") == 0, "fourth grenade is blocked and excess stock stays reserved")
	lv.peak_flights.clear()
	var center: Vector2 = lv.player_pos
	for level in [1,2,3]:
		gs.peak_coverage_level.smoke=level; lv.peak_smoke.clear(); lv._peak_land("smoke",center)
		var radius: float = 85.0 * [1.0,1.25,1.5][level-1]
		check(is_equal_approx(float(lv.peak_smoke[0].radius),radius), "smoke level %d records its visual/rule radius" % level)
		check(lv._peak_in_smoke(center+Vector2(radius-0.1,0)) and not lv._peak_in_smoke(center+Vector2(radius+0.1,0)), "smoke level %d concealment uses that exact radius" % level)
		check(lv._peak_smoke_blocks(center+Vector2(-200,0),center+Vector2(200,0)) and not lv._peak_smoke_blocks(center+Vector2(-200,radius+1),center+Vector2(200,radius+1)), "smoke level %d sight blocking matches radius" % level)
	lv.peak_smoke.clear();lv.blocking_rects.clear()
	for i in range(lv.guards.size()):
		lv.guards[i].pos = center + Vector2(600+100*i,0); lv.guards[i].rig.position=lv.guards[i].pos
	var guard: Dictionary = lv.guards[0];guard.pos=center+Vector2(120,0);guard.rig.position=guard.pos
	gs.peak_coverage_level.grenade=1;lv._peak_land("grenade",center)
	check(bool(guard.alive) and is_equal_approx(float(lv.peak_explosions.back().radius),100.0), "base grenade does not damage beyond 100")
	gs.peak_coverage_level.grenade=2;lv._peak_land("grenade",center)
	check(not bool(guard.alive) and is_equal_approx(float(lv.peak_explosions.back().radius),125.0), "upgraded grenade damages inside its matching 125 radius")
	var protected_guard: Dictionary=lv.guards[1];protected_guard.pos=center+Vector2(70,0);protected_guard.rig.position=protected_guard.pos
	lv.blocking_rects.append(Rect2(center+Vector2(30,-30),Vector2(12,60)))
	gs.peak_coverage_level.grenade=3;lv._peak_land("grenade",center)
	check(bool(protected_guard.alive) and is_equal_approx(float(lv.peak_explosions.back().radius),150.0), "maximum blast still respects solid cover")
	lv.queue_free();await frames()

	# 30 real wins, the repeat schedule and a single separate nine-key bonus.
	gs.cash=1000;gs.gems=20;gs.current_level=1;gs.unlocked_level=1;gs.pending_bonus_level=0;gs.active_bonus_level=0
	gs.locker_board={};gs.keys_collected=0;gs.key_reserve=0;gs.win_streak=0;gs.streak_pending={"cash":0,"diamonds":0,"key":0};gs.streak_node_pending={};gs.streak_30_pending=0;gs.save_game()
	for win in range(1,31):
		gs.current_level=1
		check(gs.complete_level(0,false,1) and gs.win_streak==win, "real completion %d commits its streak" % win)
		check(gs.streak_30_pending == (1 if win==30 else 0), "nine-key entitlement only arrives at win %d" % win)
	check(gs.streak_pending == {"cash":4,"diamonds":4,"key":4}, "old 3/5/7 repeating rewards are unchanged through win 30")
	for win in [3,5,7,10,12,14,17,19,21,24,26,28,30]: check(gs.streak_node_count(win)==1, "win %d has its own pending claim" % win)
	check(gs.save_game(), "30-win fixture saved");gs.load_game()
	check(gs.streak_30_pending==1 and gs.streak_node_count(30)==1, "30-win entitlement survives restart")
	check(gs.reset_win_streak_after_loss(), "loss reset commits");gs.load_game()
	check(gs.win_streak==0 and gs.streak_node_count(30)==1 and gs.streak_node_count(3)==1, "all numbered claims remain after loss")
	var before_cash: int=gs.cash
	check(int(gs.claim_streak_node(3).get("amount",0))==100 and gs.cash==before_cash+100 and gs.streak_node_count(3)==0, "tapping win 3 pays its existing cash prize once")
	check(gs.claim_streak_node(3).is_empty() and gs.streak_node_count(10)==1, "spent node cannot consume a different node's pending reward")
	check(int(gs.claim_streak_node(10).get("amount",0))==100 and gs.cash==before_cash+200, "next numbered cash node remains individually claimable")
	gs.win_streak=30;gs._record_streak_win_without_save()
	check(gs.win_streak==31 and gs.streak_node_count(3)==1, "win 31 repeats the established 3-win milestone on node 3")
	gs.save_game();gs.load_game();check(gs.streak_node_count(3)==1, "repeated numbered entitlement survives reload")

	for count in [0,1,2]:
		gs.locker_board={};gs.keys_collected=count;gs.key_reserve=0;gs.streak_30_pending=1;gs.save_game()
		var before_keys: int=total_keys(gs)
		var reward: Dictionary=gs.claim_streak_node(30)
		check(int(reward.get("amount",0))==9 and total_keys(gs)==before_keys+9, "nine keys route without loss with %d existing keys" % count)
		check(gs.locker_ready() and gs.streak_30_pending==0 and gs.claim_streak_node(30).is_empty(), "nine-key claim is atomic and non-repeatable for %d existing keys" % count)
		gs.load_game();check(total_keys(gs)==before_keys+9 and gs.streak_30_pending==0, "all nine keys survive restart for %d existing keys" % count)
	gs.keys_collected=0;gs.key_reserve=0;gs._make_locker_board(1234);gs.locker_board.eligible=true;gs.streak_30_pending=1;gs.save_game()
	var existing_board: Dictionary=gs.locker_board.duplicate(true);var before_keys: int=total_keys(gs)
	check(int(gs.claim_streak_node(30).get("amount",0))==9 and gs.locker_board==existing_board and total_keys(gs)==before_keys+9, "nine keys enter reserve without rerolling an existing board")
	gs.key_reserve=gs.KEY_RESERVE_LIMIT-8;gs.streak_30_pending=1;gs.save_game();prior_file=FileAccess.get_file_as_string(gs.SAVE_PATH)
	check(not gs.can_claim_streak_node(30) and gs.claim_streak_node(30).is_empty() and gs.streak_30_pending==1 and FileAccess.get_file_as_string(gs.SAVE_PATH)==prior_file, "near-full reserve never partially consumes nine keys")
	gs.key_reserve-=1
	check(int(gs.claim_streak_node(30).get("amount",0))==9 and gs.key_reserve==gs.KEY_RESERVE_LIMIT and gs.streak_30_pending==0, "full nine-key claim succeeds when enough room exists")
	gs.locker_board={};gs.keys_collected=2;gs.key_reserve=0;gs.streak_30_pending=1;gs.save_game();prior_file=FileAccess.get_file_as_string(gs.SAVE_PATH)
	check(DirAccess.make_dir_absolute(obstruction)==OK, "nine-key failure fixture created")
	print("EXPECTING synthetic save error: nine-key claim rollback")
	check(gs.claim_streak_node(30).is_empty() and gs.keys_collected==2 and gs.key_reserve==0 and gs.locker_board.is_empty() and gs.streak_30_pending==1, "failed nine-key save rolls back board, reserve and entitlement")
	check(FileAccess.get_file_as_string(gs.SAVE_PATH)==prior_file, "failed nine-key save leaves disk unchanged")
	check(DirAccess.remove_absolute(obstruction)==OK, "nine-key failure fixture removed")
	gs.load_game();check(gs.keys_collected==2 and gs.streak_30_pending==1, "failed nine-key claim survives to retry")
	check(int(gs.claim_streak_node(30).get("amount",0))==9, "nine-key claim can be retried after storage recovers")
	gs.load_game();check(gs.streak_30_pending==0 and gs.claim_streak_node(30).is_empty(), "saved nine-key claim cannot duplicate after restart")
	# Each new 30-streak can earn another separately claimable bonus.
	gs.win_streak=29;gs.streak_30_pending=0;gs._record_streak_win_without_save();gs.save_game()
	check(gs.streak_30_pending==1 and gs.reset_win_streak_after_loss(), "first independent 30 streak remains saved across loss")
	gs.win_streak=29;gs._record_streak_win_without_save();gs.save_game();gs.load_game()
	check(gs.streak_30_pending==2, "two independent 30-win runs queue two bonuses without replacing either")
	print("REFRESH 13 SAVE / SKILLS / STREAK LOGIC: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
