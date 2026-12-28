extends SceneTree
## The former portrait/stars result was intentionally replaced. This suite
## tests the live, reference-matched outcome components and responsive actions.
## All saves are disposable and the ad service is a network-free test double.
var checks := 0
var failures := 0
func _init() -> void: call_deferred("_run")
func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", what)
func frames() -> void: await process_frame; await process_frame; await process_frame
func _run() -> void:
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing result test outside disposable data"); quit(1); return
	root.size = Vector2i(720,1280)
	var gs = root.get_node("GameState")
	gs.sound_enabled = false; gs.haptics_enabled = false
	gs.cash = 2468; gs.gems = 143; gs.current_level = 43; gs.unlocked_level = 43
	gs.pending_victory15 = {}; gs.victory_receipts15 = {}; gs.victory_serial15 = 0
	gs.pending_bonus_level = 0; gs.completed_bonus_levels = {}; gs.keys_collected = 2; gs.locker_board = {}
	gs.save_game()
	var pending: Dictionary = gs.stage_victory15(43,false,9,9,false,1,1,1)
	var fake_script = load("res://tests/fake_outcome_ads15.gd")
	var fake = fake_script.new(); root.add_child(fake)
	var script = load("res://scripts/ui/outcome_screen15.gd")
	var win = script.new(); win.setup_victory(pending,fake); root.add_child(win)
	check(win.name == "VictoryScreen" and win.phase == "intro", "victory begins in a non-interactive intro")
	win._on_collect_normal(); check(gs.cash == 2468 and not gs.pending_victory15.is_empty(), "intro cannot accidentally collect")
	check(win.find_child("BlueSkullBackground",true,false) != null and win.find_child("OutcomeBanner",true,false) != null, "victory uses the established skull background and green ribbon")
	check(win.find_child("SelectedCharacter",true,false) == null and win.find_child("EarnedStars",true,false) == null and win.find_child("XPBar",true,false) == null, "no retired portrait, stars or XP bar appears")
	check(win.find_child("UpgradeButton",true,false) == null and win.key_icons.size() == 3, "no upgrade action appears; exactly three key slots exist")
	check(win.cash_value.text == "2468" and win.diamond_value.text == "143" and win.key_value.text == "2", "all header balances are real values")
	check(int(win.data.base_cash) == 265 and win.secondary_action.text == "Collect 265", "displayed bonus is dynamic and excludes pickups")
	var deadline := Time.get_ticks_msec() + 8000
	while win.phase == "intro" and Time.get_ticks_msec() < deadline: await process_frame
	await frames()
	win.set_process(false); win._advance(1.0)
	check(win.phase == "win_ready" and win.target_text.text == "9/9 TARGETS" and win.cash_amount.text == "265", "actual targets and completion bonus finish counting")
	for safe in [Rect2(0,0,720,1280), Rect2(20,60,680,1120), Rect2(0,0,320,568), Rect2(30,20,700,350), Rect2(40,120,540,900)]:
		win._layout_in_safe_rect(safe); await frames()
		for control in [win.primary_action, win.secondary_action, win.cash_wallet, win.target_panel]:
			check(safe.grow(2).encloses(control.get_global_rect()), "%s fits safe area %s" % [control.name, str(safe)])
	win._layout_in_safe_rect(Rect2(0,0,720,1280)); await frames()
	var m := [2,4,6,4,2]
	for i in range(5):
		win._update_multiplier(i,false)
		check(win.selected_multiplier == m[i] and win.primary_action.text.contains(str(265*m[i])), "section %d selects its real multiplier and payout" % i)
	check(win.ad_cash_icon.visible and win.find_child("RewardCashIcon",true,false) != null, "rewarded action includes the cash icon")
	win._on_collect_normal(); win._on_collect_normal()
	check(gs.cash == 2733 and gs.current_level == 44 and gs.pending_victory15.is_empty(), "normal collect commits once")
	win._advance(0.6)
	check(win.cash_value.text.to_int() >= 2468 and win.cash_value.text.to_int() <= 2733, "cash counter flies toward the actual wallet")
	win.queue_free(); await frames(); fake.queue_free(); await frames()

	# Failure screen carries actual progress, countdown colours and safe controls.
	gs.pending_victory15 = {}; gs.revive_escrow15 = {}; gs.gems = 143; gs.save_game()
	var attempt: int = gs.begin_attempt15()
	fake = fake_script.new(); root.add_child(fake)
	var loss = script.new(); loss.setup_failure({"attempt":attempt,"level":43,"kills":4,"total":9},true,fake); root.add_child(loss)
	loss.set_process(false); loss._make_interactive()
	check(loss.name == "DefeatScreen" and loss.phase == "revive_ready" and loss.remaining == 10.0, "revive starts at ten seconds only once interactive")
	for sample in [[10,"62fa00"],[6,"62fa00"],[5,"ffd600"],[4,"ffd600"],[3,"ff9200"],[2,"ff9200"],[1,"ff2735"],[0,"ff2735"]]:
		loss.ring.number = sample[0]
		check(loss.ring.ring_color().is_equal_approx(Color(sample[1])), "countdown colour is correct at %s" % str(sample[0]))
	for safe in [Rect2(0,0,720,1280), Rect2(20,60,680,1120), Rect2(0,0,320,568), Rect2(30,20,700,350)]:
		loss._layout_in_safe_rect(safe); await frames()
		for control in [loss.primary_action, loss.secondary_action, loss.no_thanks, loss.ring]:
			check(safe.grow(2).encloses(control.get_global_rect()), "%s fits loss safe area %s" % [control.name, str(safe)])
	loss._layout_in_safe_rect(Rect2(0,0,720,1280)); await frames()
	loss._on_free_revive(); var token: int = fake._session
	var before: float = loss.remaining; loss._advance(7.0)
	check(loss.phase == "revive_ad" and is_equal_approx(loss.remaining,before), "ad display pauses the real countdown")
	fake.fail(token)
	check(loss.phase == "revive_ready" and not loss.no_thanks.disabled and is_equal_approx(loss.remaining,before), "failed show resumes remaining time and keeps No Thanks")
	var home_requests := [0]
	loss.home_requested.connect(func(): home_requests[0] += 1)
	loss._request_final_defeat()
	loss._request_final_defeat()
	check(loss.phase == "done" and home_requests[0] == 1, "final defeat requests Home exactly once")
	check(not loss.ring.visible and not loss.no_thanks.visible and not loss.primary_action.visible and not loss.secondary_action.visible and fake.show_count == 1, "no retry screen or extra ad after defeat")
	print("LEVEL RESULT COMPONENTS: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
