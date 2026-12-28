extends SceneTree
## Synthetic saves, mocked SDK callbacks and actual scenes. No live ads.
var fake_script: Script
var checks := 0
var failures := 0
var finished_signals := 0
var revive_signals := 0
var home_signals := 0
var gs: Node
var screen_script: Script

func _init() -> void: call_deferred("run")
func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", what)
func frames(count: int = 3) -> void:
	for i in range(count): await process_frame
func tap(control: Control) -> void:
	var at: Vector2 = root.get_stretch_transform() * control.get_global_rect().get_center()
	var down := InputEventScreenTouch.new(); down.index = 0; down.pressed = true; down.position = at
	Input.parse_input_event(down); await process_frame
	var up := InputEventScreenTouch.new(); up.index = 0; up.pressed = false; up.position = at
	Input.parse_input_event(up); await frames(3)

func clean(node: Node) -> void:
	if is_instance_valid(node): node.queue_free()
	await frames(2)
func fresh(level: int = 7, cash: int = 500, gems: int = 20) -> void:
	gs.pending_victory15 = {}; gs.victory_receipts15 = {}; gs.victory_serial15 = 0
	gs.attempt_serial15 = 0; gs.last_revive_attempt15 = 0; gs.revive_escrow15 = {}
	gs.sound_enabled = false; gs.haptics_enabled = false
	gs.cash = cash; gs.gems = gems; gs.current_level = level; gs.unlocked_level = level
	gs.total_kills = 5; gs.flawless_count = 0; gs.best_stars = {}; gs.win_streak = 0
	gs.streak_pending = {"cash":0, "diamonds":0, "key":0}; gs.streak_node_pending = {}; gs.streak_30_pending = 0
	gs.keys_collected = 0; gs.key_reserve = 0; gs.key_levels_claimed = {}; gs.locker_board = {}
	gs.pending_bonus_level = 0; gs.active_bonus_level = 0; gs.completed_bonus_levels = {}
	gs.save_game()
func stage(level: int, bonus: bool = false, count: int = 6) -> Dictionary:
	return gs.stage_victory15(level, bonus, count, count, true, 3, gs.displayed_key_count(), 0)
func make_fake() -> Node:
	var fake: Node = fake_script.new()
	root.add_child(fake)
	return fake
func win_screen(pending: Dictionary, fake: Node) -> Control:
	var ui: Control = screen_script.new()
	ui.setup_victory(pending, fake)
	ui.victory_finished.connect(func(): finished_signals += 1)
	root.add_child(ui)
	ui.set_process(false)
	check(ui.cash_value.text == str(gs.cash) and ui.diamond_value.text == str(gs.gems) and ui.key_value.text == str(gs.displayed_key_count()), "live Home wallet totals on results")
	ui._make_interactive()
	return ui
func loss_screen(attempt: int, fake: Node, allowed: bool = true) -> Control:
	var ui: Control = screen_script.new()
	ui.setup_failure({"attempt":attempt, "level":7, "kills":4, "total":6}, allowed, fake)
	ui.revive_requested.connect(func(_attempt, _paid): revive_signals += 1)
	home_signals = 0
	ui.home_requested.connect(func(): home_signals += 1)
	root.add_child(ui)
	ui.set_process(false)
	check(ui.cash_value.text == str(gs.cash) and ui.diamond_value.text == str(gs.gems) and ui.key_value.text == str(gs.displayed_key_count()), "live Home wallet totals on results")
	ui._make_interactive()
	return ui

func run() -> void:
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing outcome test outside disposable user-data root")
		quit(1); return
	root.size = Vector2i(720,1280)
	gs = root.get_node("GameState")
	screen_script = load("res://scripts/ui/outcome_screen15.gd")
	fake_script = load("res://tests/fake_outcome_ads15.gd")
	check(screen_script != null, "new screen compiles")
	var ads = root.get_node("Ads")
	check(ads.rewarded_unit_for_build("victory", false) == "ca-app-pub-8874449394681109/9901277726", "victory unit is exact")
	check(ads.rewarded_unit_for_build("revive", false) == "ca-app-pub-8874449394681109/2513742299", "revive unit is exact")
	check(ads.rewarded_unit_for_build("victory", true, true) == ads.TEST_KEY_UNIT and ads.rewarded_unit_for_build("revive", true, true) == ads.TEST_KEY_UNIT, "explicit test mode uses only test units")

	# An invalid clear or an obsolete attempt is rejected before any ad request.
	fresh(7,500,70)
	check(gs.stage_victory15(7,false,5,6,false,1,0,0).is_empty() and gs.victory_serial15 == 0, "partial target progress cannot create a completed result")
	var obsolete: int = gs.begin_attempt15()
	var current: int = gs.begin_attempt15()
	check(current > obsolete and gs.charge_revive15(obsolete) == "ineligible" and gs.gems == 70, "an old attempt cannot charge diamonds")
	check(not ads.request_outcome_ad15("revive", {"attempt":obsolete}), "an old attempt cannot request a revive ad")

	# A last kill's pickups were already committed. A pending win is durable,
	# but its bonus, level, kills and streak are not granted until collection.
	fresh(); gs.add_combat_loot(25,2)
	var pending := stage(7)
	check(not pending.is_empty() and int(pending.base_cash) == 85, "journal uses only the dynamic level-7 completion bonus")
	check(gs.cash == 525 and gs.gems == 22 and gs.current_level == 7 and gs.total_kills == 5 and gs.win_streak == 0, "staging never pays pickups twice or completes early")
	var pending_id := int(pending.id)
	gs.cash = 1; gs.gems = 0; gs.pending_victory15 = {}; gs.load_game()
	check(gs.cash == 525 and gs.gems == 22 and int(gs.pending_victory15.id) == pending_id, "pending win and real pickup balances survive reload")
	gs.start_level(8)
	check(gs.current_level == 7 and not gs.pending_victory15.is_empty(), "a pending result cannot be bypassed by starting a different level")
	check(not gs.complete_level(6,true,3) and gs.cash == 525 and int(gs.pending_victory15.id) == pending_id, "legacy completion cannot bypass or double-pay a pending result")
	check(gs.collect_victory15(pending_id, 1), "normal collection saves")
	check(gs.cash == 610 and gs.gems == 22 and gs.current_level == 8 and gs.unlocked_level == 8 and gs.total_kills == 11 and gs.win_streak == 1, "normal bonus, completion, missions and streak commit together")
	check(not gs.collect_victory15(pending_id, 1) and gs.cash == 610, "repeated normal collect is rejected")
	gs.cash = 1; gs.current_level = 1; gs.load_game()
	check(gs.cash == 610 and gs.current_level == 8 and int(gs.victory_receipts15[str(pending_id)].multiplier) == 1, "receipt and completion survive reload without repeating")

	# Four/five different positions are real, constant-speed and frame-rate independent.
	fresh(12,979,100); gs.keys_collected = 2; pending = stage(12)
	var fake = make_fake(); var ui = win_screen(pending, fake)
	check(ui.cash_pool.size() == 16 and ui.key_icons.size() == 3 and ui.sections.size() == 5, "effects use fixed pools and three actual key slots")
	check(ui.selected_multiplier == 2 and ui.primary_action.text.contains("220") and ui.secondary_action.text.contains("110"), "buttons derive dynamic values from base bonus")
	ui._advance(1.2); check(is_equal_approx(ui.pointer_fraction, 1.0) and ui.selected_multiplier == 2, "pointer reaches the far end in 1.2 seconds")
	ui._advance(0.6); check(is_equal_approx(ui.pointer_fraction, 0.5) and ui.selected_multiplier == 6, "pointer returns at constant speed and selects center 6x")
	ui._advance(0.6); check(is_equal_approx(ui.pointer_fraction, 0.0), "pointer returns to start after 2.4 seconds")
	ui.confetti.start(); ui._advance(2.01)
	check(not ui.confetti.alive and ui.confetti.pieces.size() == 28, "bounded confetti disappears after two seconds")
	for safe in [Rect2(0,0,720,1280), Rect2(20,60,680,1120), Rect2(0,0,320,568), Rect2(20,20,700,350)]:
		ui._layout_in_safe_rect(safe)
		await frames(1)
		check(safe.grow(2).encloses(ui.primary_action.get_global_rect()) and safe.grow(2).encloses(ui.secondary_action.get_global_rect()), "both victory actions fit safe area " + str(safe))
	ui._layout_in_safe_rect(Rect2(0,0,720,1280))
	fake.permit = false; ui._on_collect_ad()
	check(ui.phase == "win_ready" and not ui.primary_action.disabled and not ui.secondary_action.disabled and gs.cash == 979, "unavailable ad restores normal and ad actions without credit")
	fake.permit = true; ui._update_multiplier(1, false); ui._on_collect_ad()
	var token: int = fake._session
	check(ui.phase == "win_ad" and ui.locked_multiplier == 4 and ui.primary_action.disabled and ui.secondary_action.disabled and gs.cash == 979, "showing freezes the actual 4x choice without pre-credit")
	fake.dismiss(token)
	check(ui.phase == "win_ready" and not ui.primary_action.disabled and not ui.secondary_action.disabled and gs.cash == 979, "unearned close restores both choices")
	await create_timer(0.30,true,false,true).timeout
	ui._update_multiplier(2, false); ui._on_collect_ad(); token = fake._session
	fake.earned(token); fake.earned(token)
	check(gs.cash == 979 + 110 * 6 and gs.current_level == 13 and ui.phase == "win_earned", "earned callback alone commits exactly one locked 6x bonus")
	check(ui.primary_action.disabled and ui.secondary_action.disabled, "buttons remain locked while fullscreen ad remains")
	fake.dismiss(token)
	check(ui.phase == "win_collecting", "successful close starts saved cash presentation")
	finished_signals = 0; ui._advance(1.20); ui._advance(2.0)
	check(finished_signals == 1 and ui.phase == "done" and gs.cash == 1639, "pooled flight completes once without another credit")
	await clean(ui); await clean(fake)

	# Real touch events hit the live controls, not a decorative proxy.
	fresh(); pending = stage(7); fake = make_fake(); ui = win_screen(pending, fake)
	await frames(2); await tap(ui.secondary_action)
	check(ui.phase == "win_collecting" and gs.cash == 585, "real touch on normal Collect saves exactly the base reward")
	await clean(ui); await clean(fake)
	fresh(); var touch_attempt: int = gs.begin_attempt15(); fake = make_fake(); ui = loss_screen(touch_attempt, fake)
	await frames(2); await tap(ui.no_thanks)
	check(ui.phase == "done" and home_signals == 1 and not ui.primary_action.visible, "No Thanks returns directly home")
	ui._request_final_defeat()
	check(home_signals == 1, "no duplicate navigation")
	await clean(ui); await clean(fake)

	# A legitimate callback can arrive after an unearned-looking dismissal and
	# even after normal collection. Only the missing difference is added once.
	fresh(); pending = stage(7); fake = make_fake(); ui = win_screen(pending, fake)
	ui._update_multiplier(1, false); ui._on_collect_ad(); token = fake._session; fake.dismiss(token)
	ui._on_collect_normal(); check(gs.cash == 585 and ui.phase == "win_collecting", "normal option works immediately after an unearned close")
	fake.earned(token); fake.earned(token)
	check(gs.cash == 500 + 85 * 4 and int(gs.victory_receipts15[str(pending.id)].multiplier) == 4, "late earned callback upgrades by the difference once")
	gs.load_game(); check(gs.cash == 840, "late-callback top-up and receipt survive reload")
	await clean(ui); await clean(fake)

	# Two ad attempts for the same clear may produce out-of-order callbacks.
	fresh(); pending = stage(7); fake = make_fake(); ui = win_screen(pending, fake)
	ui._update_multiplier(1, false); ui._on_collect_ad(); var first: int = fake._session; fake.dismiss(first)
	await create_timer(0.30,true,false,true).timeout
	ui._update_multiplier(2, false); ui._on_collect_ad(); var second: int = fake._session
	fake.earned(first); fake.earned(second); fake.earned(first)
	check(gs.cash == 500 + 85 * 4 and int(gs.victory_receipts15[str(pending.id)].multiplier) == 4, "competing ad callbacks cannot pay twice")
	fake.dismiss(second); await clean(ui); await clean(fake)

	# Atomic rollback and retry on synthetic disk failure, including an earned ad.
	fresh(); pending = stage(7); fake = make_fake(); ui = win_screen(pending, fake)
	var obstruction := ProjectSettings.globalize_path(gs.SAVE_PATH + ".tmp")
	check(DirAccess.make_dir_absolute(obstruction) == OK, "synthetic save obstruction created")
	ui._on_collect_normal()
	check(gs.cash == 500 and gs.current_level == 7 and not gs.pending_victory15.is_empty() and ui.phase == "win_ready", "failed normal save rolls back and remains retryable")
	check(DirAccess.remove_absolute(obstruction) == OK, "synthetic save obstruction removed")
	ui._on_collect_normal(); check(gs.cash == 585 and ui.phase == "win_collecting", "retry saves normal reward once")
	await clean(ui); await clean(fake)
	fresh(); pending = stage(7); fake = make_fake(); ui = win_screen(pending, fake)
	ui._update_multiplier(1,false); ui._on_collect_ad(); token = fake._session
	check(DirAccess.make_dir_absolute(obstruction) == OK, "earned-ad save obstruction created")
	fake.earned(token); fake.dismiss(token)
	check(gs.cash == 500 and not gs.pending_victory15.is_empty() and fake.pending_credit and ui.phase == "win_save_retry", "earned ad is never credited on a failed save")
	check(DirAccess.remove_absolute(obstruction) == OK, "earned-ad obstruction removed")
	ui._on_collect_ad(); fake.earned(token)
	check(gs.cash == 840 and not fake.pending_credit and ui.phase == "win_collecting", "retry commits the earned ad once")
	await clean(ui); await clean(fake)

	# Bonus stage preserves its existing diamonds; only its cash bonus multiplies.
	fresh(11,500,20); gs.pending_bonus_level = 10; gs.active_bonus_level = 10; gs.add_combat_loot(9,2)
	pending = stage(10,true)
	check(int(pending.base_cash) == 150 and gs.cash == 509 and gs.gems == 22, "bonus-stage pickup accounting stays separate")
	check(gs.apply_victory_ad_reward15(int(pending.id), 4) == "saved", "earned bonus-stage callback saves")
	check(gs.cash == 1109 and gs.gems == 32 and gs.pending_bonus_level == 0 and bool(gs.completed_bonus_levels.get("10",false)), "bonus cash multiplier leaves existing 10-diamond reward unchanged")
	check(gs.apply_victory_ad_reward15(int(pending.id), 6) == "already" and gs.cash == 1109, "bonus duplicate callback is idempotent")

	# The exact saved locker board becomes eligible only upon collection.
	fresh(); gs._make_locker_board(1234); var board = gs.locker_board.duplicate(true); gs.save_game()
	pending = stage(7); check(not gs.locker_ready() and gs.locker_board == board, "staged win leaves queued three-key board untouched")
	check(gs.collect_victory15(int(pending.id),1) and gs.locker_ready() and gs.locker_board.amounts == board.amounts and gs.locker_board.character_slot == board.character_slot, "collection unlocks the same un-rerolled locker board")

	# Debit is idempotent. An unconfirmed charge is refunded after process load.
	fresh(7,500,70); var attempt: int = gs.begin_attempt15()
	check(attempt > 0 and gs.charge_revive15(attempt) == "saved" and gs.gems == 20, "diamond revive reserves exactly 50")
	check(gs.charge_revive15(attempt) == "ineligible" and gs.gems == 20, "duplicate revive cannot deduct again")
	gs.load_game()
	check(gs.gems == 70 and gs.revive_escrow15.is_empty(), "unconfirmed revive is atomically refunded on reload")
	attempt = gs.begin_attempt15(); check(gs.charge_revive15(attempt) == "saved" and gs.confirm_revive15(attempt), "confirmed revive finalizes its single debit")
	gs.load_game(); check(gs.gems == 20 and gs.charge_revive15(attempt) == "ineligible", "confirmed debit and duplicate guard survive reload")
	attempt = gs.begin_attempt15(); check(gs.charge_revive15(attempt) == "insufficient" and gs.gems == 20, "insufficient diamonds never deduct")
	gs.gems = 70; gs.save_game(); check(DirAccess.make_dir_absolute(obstruction) == OK, "diamond save obstruction created")
	check(gs.charge_revive15(attempt) == "retry" and gs.gems == 70 and gs.revive_escrow15.is_empty(), "failed debit rolls back fully")
	check(DirAccess.remove_absolute(obstruction) == OK, "diamond save obstruction removed")

	# A blocked refund remains recoverable without another app restart.
	fresh(7,500,70); attempt = gs.begin_attempt15()
	check(gs.charge_revive15(attempt) == "saved" and gs.gems == 20, "unconfirmed diamond debit is durably reserved")
	check(DirAccess.make_dir_absolute(obstruction) == OK, "refund obstruction created")
	gs.load_game()
	check(gs.gems == 20 and not gs.revive_escrow15.is_empty(), "failed refund preserves its durable escrow for retry")
	check(gs.begin_attempt15() == 0 and gs.gems == 20, "a still-blocked refund cannot create an untracked attempt")
	check(DirAccess.remove_absolute(obstruction) == OK, "refund obstruction removed")
	var after_refund_attempt: int = gs.begin_attempt15()
	check(after_refund_attempt > attempt and gs.gems == 70 and gs.revive_escrow15.is_empty(), "next attempt retries and saves the refund exactly once")
	gs.load_game()
	check(gs.gems == 70 and gs.revive_escrow15.is_empty(), "retried refund survives reload without duplication")

	# Countdown, pause, callbacks and final defeat, with no live ad requests.
	fresh(7,500,20); attempt = gs.begin_attempt15(); fake = make_fake(); ui = loss_screen(attempt, fake)
	check(ui.phase == "revive_ready" and is_equal_approx(ui.remaining,10.0), "10-second countdown starts only when controls are interactive")
	ui._advance(1.2); check(ui.last_second == 9 and is_equal_approx(ui.remaining,8.8), "countdown uses continuous real seconds and displays ceiling")
	var remain: float = ui.remaining
	ui._app_focused = false; ui._last_ticks = Time.get_ticks_msec() - 3000; ui._process(0.0)
	check(is_equal_approx(ui.remaining,remain), "countdown pauses while unfocused")
	ui._app_focused = true; ui._last_ticks = Time.get_ticks_msec()
	ui._on_diamond_revive(); check(ui.phase == "revive_ready" and gs.gems == 20 and is_equal_approx(ui.remaining,remain), "insufficient diamonds show feedback and continue the offer")
	fake.permit = false; ui._on_free_revive()
	check(ui.phase == "revive_ready" and not ui.no_thanks.disabled and is_equal_approx(ui.remaining,remain), "unavailable revive ad restores all controls")
	fake.permit = true; ui._on_free_revive(); token = fake._session
	ui._advance(3.0); check(ui.phase == "revive_ad" and is_equal_approx(ui.remaining,remain), "countdown pauses while an ad is shown")
	fake.dismiss(token); check(ui.phase == "revive_ready" and is_equal_approx(ui.remaining,remain), "unearned close resumes exact remaining time")
	await create_timer(0.30,true,false,true).timeout
	ui._on_free_revive(); token = fake._session; fake.earned(token)
	ui._advance(20.0); check(ui.phase == "revive_earned" and is_equal_approx(ui.remaining,remain), "accepted reward cannot race countdown expiry")
	revive_signals = 0; fake.dismiss(token)
	await create_timer(0.34,true,false,true).timeout
	check(revive_signals == 1, "one earned ad causes one revive after fade")
	fake.earned(token); await create_timer(0.05,true,false,true).timeout
	check(revive_signals == 1, "duplicate earned callback cannot revive twice")
	await clean(ui); await clean(fake)

	fresh(7,500,70); gs.win_streak = 3; gs.streak_pending.cash = 1; gs.save_game()
	attempt = gs.begin_attempt15(); fake = make_fake(); ui = loss_screen(attempt, fake)
	ui._on_diamond_revive(); ui._on_diamond_revive()
	check(gs.gems == 20 and ui.phase == "reviving" and gs.win_streak == 3, "paid revive charges once and does not reset streak")
	await clean(ui); gs.recover_revive_escrow15(); await clean(fake)
	# Final defeat is not presented as saved if the streak write fails.
	fresh(7,500,20); gs.win_streak = 3; gs.streak_pending.cash = 1; gs.save_game()
	attempt = gs.begin_attempt15(); fake = make_fake(); ui = loss_screen(attempt,fake)
	check(DirAccess.make_dir_absolute(obstruction) == OK, "final defeat obstruction created")
	ui._request_final_defeat()
	check(ui.phase == "loss_save_retry" and gs.win_streak == 3 and not ui.secondary_action.visible and not ui.ring.visible and not ui.no_thanks.visible, "failed defeat save blocks navigation and shows only Retry Save")
	check(DirAccess.remove_absolute(obstruction) == OK, "final defeat obstruction removed")
	ui._on_diamond_revive(); ui._on_diamond_revive()
	check(ui.phase == "done" and gs.win_streak == 0 and home_signals == 1, "defeat retry saves before any navigation")
	gs.load_game()
	check(gs.win_streak == 0 and int(gs.streak_pending.cash) == 1 and gs.cash == 500, "retried defeat survives reload without consuming pending rewards")
	await clean(ui); await clean(fake)

	fresh(7,500,20); gs.win_streak = 3; gs.streak_pending.cash = 1; gs.save_game()
	attempt = gs.begin_attempt15(); fake = make_fake(); ui = loss_screen(attempt,fake)
	ui._advance(10.1)
	check(ui.phase == "done" and gs.win_streak == 0 and int(gs.streak_pending.cash) == 1 and gs.cash == 500, "expiry is final defeat, keeps pending streak claims, and grants no completion reward")
	check(not ui.primary_action.visible and not ui.secondary_action.visible and home_signals == 1, "timeout skips retry")
	ui._on_diamond_revive()
	check(home_signals == 1, "expired revive cannot navigate twice")
	await clean(ui); await clean(fake)
	fresh(); attempt = gs.begin_attempt15(); fake = make_fake(); ui = loss_screen(attempt,fake,false)
	check(ui.phase == "done" and not ui.ring.visible and not ui.no_thanks.visible and fake.show_count == 0, "second death skips revival and never starts an ad")
	ui._on_free_revive(); ui._on_free_revive()
	check(home_signals == 1, "final home navigation activates once")
	await clean(ui); await clean(fake)

	# Real level: death and revival leave the same guard dictionaries and items.
	fresh(7,500,70); gs.win_streak = 2; gs.save_game(); gs.start_level(7); await frames(4)
	var lv = current_scene
	lv.set_physics_process(false)
	check(lv.attempt_id15 > 0 and lv.total > 1, "real level has a durable attempt id and enemies")
	lv._kill_guard(0)
	var dead_count: int = lv.kills
	var live_before := 0
	for guard in lv.guards:
		if bool(guard.alive): live_before += 1
	var key_before: bool = lv.key_on_floor
	var cash_after_pickup: int = gs.cash
	lv.player_hp = 1; lv.invuln = 0
	lv._damage_player(1000)
	check(lv.finished and gs.win_streak == 2 and lv.player_rig.dead, "death freezes the attempt without resetting streak")
	lv._show_loss_result(); await frames(2)
	var actual = lv.overlay
	check(actual != null and actual.name == "DefeatScreen", "real level opens defeat/revive screen")
	actual._make_interactive(); actual._on_diamond_revive(); actual._on_diamond_revive()
	check(gs.gems == 20, "actual level revive deducts once")
	await create_timer(0.38,true,false,true).timeout; await frames(2)
	var live_after := 0
	for guard in lv.guards:
		if bool(guard.alive): live_after += 1
	check(not lv.finished and lv.revived_once15 and not lv.player_rig.dead and lv.kills == dead_count and live_before == live_after and lv.key_on_floor == key_before, "revive resumes the same level with defeated and remaining enemies/items intact")
	check(is_equal_approx(lv.player_hp,lv._player_max_health()) and is_equal_approx(lv.invuln,3.0) and not lv._solid(lv.player_pos), "revive has full health, safe position and three-second shield")
	check(gs.cash == cash_after_pickup and gs.gems == 20 and gs.revive_escrow15.is_empty() and not lv._damage_player(100.0), "saved pickup stays unchanged and shield blocks damage")
	lv.invuln = 0; lv.player_hp = 1; lv._damage_player(1000); lv._show_loss_result(); await frames(2)
	actual = lv.overlay; actual._make_interactive()
	await frames(4)
	check(current_scene != null and current_scene.scene_file_path == "res://scenes/home/home.tscn" and gs.win_streak == 0, "second death returns Home without another revive")
	check(gs.cash == cash_after_pickup and gs.gems == 20, "final defeat grants no completion reward and no second charge")
	current_scene.queue_free(); await frames(2)

	# Actual last-enemy transition journals the win before the blue screen.
	fresh(7,500,20); gs.start_level(7); await frames(4)
	lv = current_scene; lv.set_physics_process(false)
	var actual_total: int = lv.total
	for i in range(actual_total): lv._kill_guard(i)
	var after_loot: int = gs.cash
	check(lv.finished and not gs.pending_victory15.is_empty() and lv.overlay == null and lv.hud.find_child("ClearedFeedback",true,false) != null, "last enemy freezes input and journals before CLEARED feedback")
	check(gs.current_level == 7 and gs.total_kills == 5, "the transition itself does not collect the completion bonus")
	await create_timer(2.70,true,false,true).timeout; await frames(2)
	actual = lv.overlay
	check(is_instance_valid(actual) and actual.name == "VictoryScreen" and actual.phase == "win_ready", "real 0.5-second slow and delayed fade reach the interactive win screen")
	actual.set_process(false); actual._on_collect_normal(); actual._advance(1.2); await frames(4)
	check(current_scene != null and current_scene.scene_file_path == "res://scenes/home/home.tscn" and gs.cash == after_loot + 85 and gs.current_level == 8, "real normal collection saves once and returns home with next level selected")

	# A third-key board opens AFTER collection, preserving its exact contents.
	fresh(7,500,20); gs._make_locker_board(4321); var saved_board = gs.locker_board.duplicate(true); gs.save_game()
	gs.start_level(7); await frames(4); lv = current_scene; lv.set_physics_process(false)
	for i in range(lv.total): lv._kill_guard(i)
	check(not gs.locker_ready(), "queued locker does not interrupt the transition or result")
	lv._show_win15(); await frames(2); actual = lv.overlay; actual.set_process(false); actual._make_interactive()
	actual._on_collect_normal(); actual._advance(1.2); await frames(4)
	check(is_instance_valid(lv.locker_ui) and gs.locker_ready() and gs.locker_board.amounts == saved_board.amounts, "collection opens the original saved locker board")
	var locker = lv.locker_ui
	locker._pick(0); locker._pick(1); locker._pick(2); locker._finish(); await frames(4)
	check(current_scene != null and current_scene.scene_file_path == "res://scenes/home/home.tscn" and not gs.locker_pending(), "finishing locker returns home without rerolling or repeating")

	# Reopening home reconstructs a journaled victory instead of discarding it.
	fresh(); pending = stage(7); gs.cash = 1; gs.pending_victory15 = {}; gs.load_game()
	change_scene_to_file("res://scenes/home/home.tscn"); await frames(4)
	var home = current_scene
	check(is_instance_valid(home.outcome_recovery15) and int(home.outcome_recovery15.data.id) == int(pending.id), "home reconstructs the exact saved result after restart")
	actual = home.outcome_recovery15; actual.set_process(false); actual._make_interactive(); actual._on_collect_normal()
	check(gs.cash == 585 and gs.current_level == 8, "recovered victory collects exactly once")
	actual._advance(1.2); await frames(2)
	check(not is_instance_valid(home.outcome_recovery15) and gs.pending_victory15.is_empty(), "recovered result closes after collection")

	print("REFRESH 15 OUTCOME: ", checks, " checks, ", failures, " failures")
	quit(1 if failures else 0)
