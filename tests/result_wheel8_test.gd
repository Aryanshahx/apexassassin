extends SceneTree
## Reference result screens and upright wheel labels. Uses synthetic data only.
## Never mutates a real player's save; the full result-flow suite tests real
## navigation, save-failure and bonus recovery separately.
const Result := preload("res://scripts/ui/level_result.gd")
const Choice := preload("res://scripts/game/ten_character_selection.gd")
var checks := 0
var failures := 0
var callbacks := [0, 0]
func _init() -> void: call_deferred("_run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", message)
func wait_frame() -> void:
	await process_frame; await process_frame
func label(n: Node, node_name: String) -> Label:
	return n.find_child(node_name, true, false) as Label
func _primary() -> void: callbacks[0] += 1
func _secondary() -> void: callbacks[1] += 1
func actions() -> Array:
	return [["Next Level", _primary], ["Home", _secondary]]
func fit_text(l: Label) -> bool:
	if l == null: return false
	var font := l.get_theme_font("font")
	var size := l.get_theme_font_size("font_size")
	return font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + float(l.get_theme_constant("outline_size") * 2) <= l.size.x + 0.1

func _run() -> void:
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing result/wheel8 test outside disposable user data"); quit(1); return
	root.size = Vector2i(720, 1280)
	var gs = root.get_node("GameState")
	gs.sound_enabled = false; gs.haptics_enabled = false
	var cash_before: int = gs.cash
	var gems_before: int = gs.gems
	var current_before: int = gs.current_level

	var win := Result.new()
	win.setup({"won":true,"bonus":false,"level":52,"look":"shadow","stars":2,"cash":170,"diamonds":10,"cash_balance":549,"diamond_balance":20}, actions())
	root.add_child(win); await wait_frame()
	ScreenUtil.fit_container(win.safe_center, Rect2(0,0,720,1280)); await wait_frame()
	check(win.name == "VictoryScreen" and label(win,"ResultLevel").text == "LEVEL 52" and label(win,"ResultTitle").text == "MISSION COMPLETE", "victory shows actual level and correct variant")
	var portrait := win.find_child("SelectedCharacter", true, false) as TextureRect
	check(portrait != null and portrait.texture == Choice.portrait("shadow"), "actual selected portrait is used rather than the example artwork")
	var art := win.find_child("ReferenceResultArtwork", true, false) as TextureRect
	check(art != null and art.texture == Result.WIN_SHELL, "victory uses the supplied reference shell")
	var img := Result.WIN_SHELL.get_image()
	check(img != null and img.get_size() == Vector2i(896,1117) and img.get_pixel(0,0).a < 0.01, "trimmed banner-free victory shell retains transparent corners")
	var stars = win.find_child("EarnedStars", true, false)
	check(stars != null and stars.earned == 2 and stars.star_on == Result.STAR_ON and stars.star_off == Result.STAR_OFF, "two earned stars use the reference on/off artwork")
	check(label(win,"CashAmount").text == "+0" and label(win,"CashBalance").text == "TOTAL 379" and label(win,"GemAmount").text == "+0" and label(win,"GemBalance").text == "TOTAL 10", "reward and total labels start at the actual pre-award totals")
	win._render_reward_progress(0.5)
	check(label(win,"CashAmount").text == "+85" and label(win,"CashBalance").text == "TOTAL 464" and label(win,"GemAmount").text == "+5" and label(win,"GemBalance").text == "TOTAL 15", "live reward values and both balances count up")
	win.update_wallet_totals(700,30)
	check(label(win,"CashBalance").text == "TOTAL 615" and label(win,"GemBalance").text == "TOTAL 25", "late balance update preserves the current presentation progress")
	win._render_reward_progress(1.0)
	check(label(win,"CashBalance").text == "TOTAL 700" and label(win,"GemBalance").text == "TOTAL 30", "late totals finish at the actual supplied wallet")
	check(gs.cash == cash_before and gs.gems == gems_before and gs.current_level == current_before, "result construction and animation never pay or advance the player")
	var home_icon := win.secondary_action.find_child("HomeActionIcon", true, false) as Control
	var home_label := win.secondary_action.find_child("HomeActionLabel", true, false) as Label
	check(win.secondary_action.text == "Home" and home_icon != null and home_label != null and home_label.text == "Home" and home_icon.position.x + home_icon.size.x <= home_label.position.x, "Home remains a real button with its icon grouped before its live label")
	for safe: Rect2 in [Rect2(0,0,720,1280), Rect2(20,60,680,1120), Rect2(0,0,320,568), Rect2(30,20,700,350), Rect2(12,80,336,688)]:
		ScreenUtil.fit_container(win.safe_center, safe); await wait_frame()
		check(safe.grow(1).encloses(win.primary_action.get_global_rect()) and safe.grow(1).encloses(win.secondary_action.get_global_rect()), "both real action targets stay inside the safe area " + str(safe))
	win.secondary_action.pressed.emit(); win.primary_action.pressed.emit(); win.secondary_action.pressed.emit()
	check(callbacks == [0,1] and win.primary_action.disabled and win.secondary_action.disabled, "Home activates once and blocks repeat and competing taps")
	win.queue_free(); await wait_frame()

	for earned in [-5,0,1,2,3,8]:
		var s := Result.new()
		s.setup({"won":true,"stars":earned,"level":2,"look":"standard"}, actions())
		root.add_child(s); await wait_frame()
		var shown = s.find_child("EarnedStars", true, false)
		check(shown != null and shown.earned == clampi(earned,0,3), "star count clamps and displays actual value " + str(earned))
		s.queue_free(); await wait_frame()
	for look in Choice.ALL_LOOKS:
		var r := Result.new()
		r.setup({"won":true,"level":1,"look":look}, actions())
		root.add_child(r); await wait_frame()
		var chosen := r.find_child("SelectedCharacter", true, false) as TextureRect
		check(chosen != null and chosen.texture == Choice.portrait(look), "selected character is dynamic: " + String(look))
		r.queue_free(); await wait_frame()

	var loss := Result.new()
	loss.setup({"won":false,"level":73,"look":"speed_10","kills":7,"total":22}, [["Retry",_primary],["Home",_secondary]])
	root.add_child(loss); await wait_frame()
	var loss_art := loss.find_child("ReferenceResultArtwork",true,false) as TextureRect
	check(loss.name == "DefeatScreen" and label(loss,"ResultLevel").text == "LEVEL 73" and label(loss,"ResultTitle").text == "MISSION FAILED" and label(loss,"EliminationsValue").text == "7 / 22", "defeat shows the actual level and kills")
	check(loss_art != null and loss_art.texture == Result.LOSS_SHELL and loss.primary_action.text == "Retry" and loss.secondary_action.text == "Home", "defeat uses the supplied reference and real Retry/Home buttons")
	check(loss.reward_source == null and loss.cash_reward_label == null and loss.diamond_reward_label == null, "defeat has no reward animation or credit")
	loss.primary_action.pressed.emit(); loss.primary_action.pressed.emit()
	check(callbacks == [1,1], "Retry activates exactly once")
	loss.queue_free(); await wait_frame()

	var bonus := Result.new()
	bonus.setup({"won":true,"bonus":true,"level":100,"look":"crimson_blade","already_claimed":true}, actions())
	root.add_child(bonus); await wait_frame()
	check(label(bonus,"ResultLevel").text == "BONUS LEVEL 100" and bonus.title_label.visible and bonus.title_label.text == "BONUS COMPLETE" and label(bonus,"BonusStatus") != null, "bonus variant replaces the normal title and stars")
	check(label(bonus,"AlreadyClaimed") != null and bonus.cash_reward_label == null and bonus.reward_source == null, "already-claimed bonus cannot present another reward")
	bonus.begin_reward_presentation(bonus); bonus.update_wallet_totals(900,30)
	check(gs.cash == cash_before and gs.gems == gems_before and gs.current_level == current_before, "already-claimed bonus is presentation-only")
	bonus.queue_free(); await wait_frame()

	var long_values := Result.new()
	long_values.setup({"won":true,"level":100,"stars":3,"cash":2147483647,"diamonds":123456789,"cash_balance":2147483647,"diamond_balance":123456789}, [["Bonus Level",_primary],["Home",_secondary]])
	root.add_child(long_values); await wait_frame(); long_values._render_reward_progress(1.0)
	check(long_values.primary_action.text == "Bonus Level" and label(long_values,"CashAmount").text == "+2147483647" and label(long_values,"GemBalance").text == "TOTAL 123456789", "long values and bonus navigation remain dynamic")
	check(fit_text(label(long_values,"CashAmount")) and fit_text(label(long_values,"CashBalance")) and fit_text(label(long_values,"GemAmount")) and fit_text(label(long_values,"GemBalance")), "large balances shrink to fit instead of clipping")
	long_values.queue_free(); await wait_frame()

	gs.last_wheel_day = "2000-01-01"; gs.last_wheel_result = {}
	var wheel = load("res://scripts/ui/lucky_wheel.gd").new()
	root.add_child(wheel); await wait_frame()
	check(wheel.spin_btn.text == "SPIN" and not wheel.spin_btn.disabled and wheel.pointer.visible, "fresh wheel retains the free daily spin behavior")
	var seg := TAU / float(gs.WHEEL_PRIZES.size())
	var min_wedge_margin := 10.0
	var min_hub_clearance := 1000.0
	var max_radius := 0.0
	var bad_layouts := 0
	# Sample 360 positions, every one of the eight actual prizes and every
	# corner of both artwork and outlined text. This covers the previous
	# flip boundary as well as arbitrary animation frames and saved angles.
	for step in range(360):
		var angle := float(step) * TAU / 360.0
		for i in range(gs.WHEEL_PRIZES.size()):
			var mid := angle + (float(i) + 0.5) * seg - PI / 2.0
			var layout: Dictionary = wheel._prize_layout(mid, int(gs.WHEEL_PRIZES[i].amount))
			var icon: Rect2 = layout.icon_rect
			var text: Rect2 = layout.text_rect
			var center: Vector2 = layout.center
			if float(layout.rotation) != 0.0 or icon.end.y + 2.9 > text.position.y:
				bad_layouts += 1
			for raw_rect: Rect2 in [icon, text.grow(float(wheel.PRIZE_OUTLINE))]:
				for p: Vector2 in [raw_rect.position, Vector2(raw_rect.end.x,raw_rect.position.y), raw_rect.end, Vector2(raw_rect.position.x,raw_rect.end.y)]:
					var point := center + p
					var difference := absf(fposmod(point.angle() - mid + PI, TAU) - PI)
					min_wedge_margin = minf(min_wedge_margin, seg * 0.5 - difference)
					min_hub_clearance = minf(min_hub_clearance, point.length() - 70.0)
					max_radius = maxf(max_radius, point.length())
	check(bad_layouts == 0, "2,880 prize stacks remain upright with icon above amount at every sampled rotation")
	check(min_wedge_margin > 0.0 and min_hub_clearance > 0.0 and max_radius < wheel.RADIUS, "all sampled icons and outlined text stay inside their own wedges, hub and rim (margin=%.4f hub=%.1f max=%.1f)" % [min_wedge_margin,min_hub_clearance,max_radius])
	check(gs.WHEEL_PRIZES.size() == 8 and gs.WHEEL_PRIZES[0].amount == 50 and gs.WHEEL_PRIZES[7].amount == 60, "actual saved prize order remains unchanged")
	wheel.queue_free(); await wait_frame()
	print("RESULT / WHEEL 8: %d checks, %d failures; wheel sampled 2880 positions" % [checks,failures])
	quit(1 if failures else 0)
