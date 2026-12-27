extends SceneTree
## Actual result scenes, touch actions, safe layout, bonuses, lockers and save
## failure recovery. Run only in the harness's disposable user-data root.
const Choice := preload("res://scripts/game/ten_character_selection.gd")
const Result := preload("res://scripts/ui/level_result.gd")
var checks := 0
var failures := 0
var activations := 0
func _init() -> void: call_deferred("_run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", message)
func point(control: Control) -> Vector2:
	return root.get_stretch_transform() * control.get_global_rect().get_center()
func tap(control: Control) -> void:
	var at := point(control)
	var down := InputEventScreenTouch.new(); down.index = 0; down.pressed = true; down.position = at
	Input.parse_input_event(down); await process_frame
	var up := InputEventScreenTouch.new(); up.index = 0; up.pressed = false; up.position = at
	Input.parse_input_event(up); await process_frame; await process_frame; await process_frame
func setup_save(gs: Node, number: int) -> void:
	gs.sound_enabled = false; gs.haptics_enabled = false
	gs.cash = 500; gs.gems = 20; gs.current_level = number; gs.unlocked_level = number
	gs.total_kills = 5; gs.flawless_count = 0; gs.best_stars = {}
	gs.pending_bonus_level = 0; gs.active_bonus_level = 0; gs.completed_bonus_levels = {}
	gs.keys_collected = 0; gs.locker_board = {}
	gs.save_game()
func start(gs: Node, number: int) -> void:
	gs.start_level(number)
	await process_frame; await process_frame; await process_frame
	if current_scene != null: current_scene.set_physics_process(false)
func label(node: Node, name: String) -> Label:
	return node.find_child(name,true,false) as Label if node != null else null
func button(node: Node, name: String) -> Button:
	return node.find_child(name,true,false) as Button if node != null else null
func count_primary() -> void: activations += 1
func count_secondary() -> void: activations += 100

func _run() -> void:
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing result test outside its disposable user-data root")
		quit(1); return
	root.size = Vector2i(720,1280)
	var gs = root.get_node("GameState")
	var counter := Result.new()
	counter.setup({"won":false,"level":1,"look":"standard"}, [["Retry",count_primary],["Home",count_secondary]])
	root.add_child(counter); await process_frame
	counter.primary_action.pressed.emit(); counter.primary_action.pressed.emit(); counter.secondary_action.pressed.emit()
	check(activations == 1 and counter.primary_action.disabled and counter.secondary_action.disabled, "rapid duplicate inputs activate one navigation callback only")
	counter.queue_free(); await process_frame

	# Real normal win: collected loot was already credited during gameplay.
	setup_save(gs,7); await start(gs,7)
	var lv = current_scene; lv.money_collected = 25; lv.gems_collected = 2
	gs.add_combat_loot(25,2)
	lv.kills = lv.total; lv.was_alerted = true; lv.damage_taken = 0
	var total: int = lv.total
	lv._win()
	check(lv.overlay != null and label(lv.overlay,"CashAmount").text == "+0" and label(lv.overlay,"GemAmount").text == "+0", "saved victory initially presents both rewards at zero")
	check(label(lv.overlay,"CashBalance").text == "TOTAL 500" and label(lv.overlay,"GemBalance").text == "TOTAL 20", "victory also starts the actual wallet totals before this mission's gains")
	await process_frame; await process_frame; await process_frame
	check(lv.overlay != null and lv.overlay.name == "VictoryScreen", "normal win opens the new victory screen")
	if lv.overlay == null: quit(1); return
	var result = lv.overlay
	check(label(result,"ResultTitle").text == "MISSION COMPLETE" and label(result,"ResultLevel").text == "LEVEL 07", "victory identifies the cleared level")
	check(result.find_child("CashCollectionEffect",true,false) != null and result.find_child("DiamondCollectionEffect",true,false) != null, "victory starts distinct cash and diamond collection flights")
	result.begin_reward_presentation(result)
	check(result.find_children("CashCollectionEffect","Control",true,false).size() == 1 and result.find_children("DiamondCollectionEffect","Control",true,false).size() == 1, "repeated presentation cannot duplicate collection effects")
	await create_timer(0.36).timeout
	var middle_cash := label(result,"CashAmount").text.to_int()
	var middle_gems := label(result,"GemAmount").text.to_int()
	check(middle_cash > 0 and middle_cash < 110 and middle_gems >= 0 and middle_gems <= 2, "saved reward values visibly count up during the animation")
	check(gs.cash == 610 and gs.gems == 22, "animation progress does not credit the saved wallet again")
	await create_timer(1.10).timeout
	check(label(result,"CashAmount").text == "+110" and label(result,"GemAmount").text == "+2", "victory finishes at earned cash and diamonds including collected loot")
	check(label(result,"CashBalance").text == "TOTAL 610" and label(result,"GemBalance").text == "TOTAL 22", "animated totals finish at the actual saved wallet")
	result.update_wallet_totals(1110,32)
	check(label(result,"CashBalance").text == "TOTAL 1110" and label(result,"GemBalance").text == "TOTAL 32" and gs.cash == 610 and gs.gems == 22, "late wallet refresh is presentation-only and does not credit anything")
	result.update_wallet_totals(gs.cash, gs.gems)
	var stars = result.find_child("EarnedStars",true,false)
	check(stars != null and stars.earned == 2 and int(gs.best_stars.get("7",0)) == 2, "the displayed stars match the saved alerted result")
	var portrait := result.find_child("SelectedCharacter",true,false) as TextureRect
	var result_card := result.find_child("ResultCard", true, false) as Control
	check(portrait != null and result_card != null and portrait.texture == Choice.portrait(lv.active_look) and Rect2(Vector2.ZERO, result_card.size).encloses(Rect2(portrait.position, portrait.size)) and portrait.size.x <= result_card.size.x * 0.32 and portrait.size.y <= result_card.size.y * 0.28 and portrait.material is ShaderMaterial and (portrait.material as ShaderMaterial).shader == Result.PORTRAIT_MASK, "victory keeps the selected portrait smoothly masked within the banner-free reference card")
	check(gs.cash == 610 and gs.gems == 22 and gs.current_level == 8 and gs.total_kills == 5 + total, "normal victory credits and advances exactly once")
	lv._win()
	check(gs.cash == 610 and gs.gems == 22 and gs.current_level == 8, "repeated win callback cannot duplicate the reward")
	gs.cash = 0; gs.gems = 0; gs.load_game()
	check(gs.cash == 610 and gs.gems == 22 and gs.current_level == 8, "normal win and collected loot survive reload before animation or navigation")
	# Button targets remain wholly in a range of simulated safe rectangles.
	for safe: Rect2 in [Rect2(0,0,720,1280),Rect2(20,60,680,1120),Rect2(0,0,320,568),Rect2(30,20,700,350)]:
		lv._layout_hud_for_rect(safe); await process_frame
		var p: Button = result.primary_action; var h: Button = result.secondary_action
		check(safe.grow(1.0).encloses(p.get_global_rect()) and safe.grow(1.0).encloses(h.get_global_rect()), "victory actions fit simulated safe rectangle " + str(safe))
	lv._layout_hud(); await process_frame; await process_frame
	var old_id := lv.get_instance_id()
	await tap(result.primary_action)
	check(current_scene != null and int(current_scene.data.id) == 8 and not is_instance_id_valid(old_id), "a real touchscreen tap on Next Level loads the next level")
	lv = current_scene; lv.set_physics_process(false)
	var before_cash: int = gs.cash; var before_gems: int = gs.gems
	lv.kills = mini(3,lv.total); total = lv.total
	lv._lose(); await create_timer(0.82).timeout; await process_frame
	check(lv.overlay != null and lv.overlay.name == "DefeatScreen", "delayed defeat opens the new loss screen")
	if lv.overlay == null: quit(1); return
	result = lv.overlay
	check(label(result,"ResultTitle").text == "MISSION FAILED" and label(result,"EliminationsValue").text == "%d / %d" % [lv.kills,total], "loss shows the actual defeat statistics")
	old_id = lv.get_instance_id(); await tap(result.primary_action)
	check(current_scene != null and int(current_scene.data.id) == 8 and not is_instance_id_valid(old_id), "a real touchscreen tap on Retry reloads the same level")
	check(gs.cash == before_cash and gs.gems == before_gems and gs.current_level == 8, "defeat and retry do not award or reset progress")
	lv = current_scene; lv.set_physics_process(false); lv._lose(); lv._show_loss_result(); await process_frame; await process_frame
	if lv.overlay != null:
		await tap(lv.overlay.secondary_action)
		check(current_scene != null and current_scene.scene_file_path == "res://scenes/home/home.tscn", "a real touchscreen tap on loss Home opens home")
	else: check(false,"loss Home action exists")
	check(gs.cash == before_cash and gs.gems == before_gems and gs.current_level == 8, "loss Home preserves the saved wallet and level")

	# A failed disk write cannot show a false victory or pay the reward; the
	# existing Retry Save action must work once the obstruction is removed.
	setup_save(gs,6); await start(gs,6); lv = current_scene; lv.kills = lv.total
	var obstruction := ProjectSettings.globalize_path(gs.SAVE_PATH + ".tmp")
	check(DirAccess.make_dir_absolute(obstruction) == OK, "synthetic save obstruction created")
	lv._win(); await process_frame
	check(lv.completion_retry_pending and lv.overlay != null and lv.overlay.name != "VictoryScreen" and gs.cash == 500 and gs.current_level == 6, "failed completion rolls back and shows save recovery instead of victory")
	check(DirAccess.remove_absolute(obstruction) == OK, "synthetic save obstruction removed")
	var retry_save := button(lv.overlay,"Button")
	# Generic panel buttons have generated names; locate by text instead.
	for candidate: Button in lv.overlay.find_children("*","Button",true,false):
		if candidate.text == "Retry Save": retry_save = candidate
	check(retry_save != null and retry_save.text == "Retry Save", "save failure offers Retry Save")
	if retry_save != null and retry_save.text == "Retry Save":
		await tap(retry_save)
		check(lv.overlay != null and lv.overlay.name == "VictoryScreen" and gs.cash == 580 and gs.current_level == 7, "Retry Save commits once and then opens victory")
		var saved_cash: int = gs.cash; gs.load_game()
		check(gs.cash == saved_cash and gs.current_level == 7, "retried completion is durable")
		if lv.overlay != null and lv.overlay.name == "VictoryScreen":
			await tap(lv.overlay.secondary_action)
			check(current_scene != null and current_scene.scene_file_path == "res://scenes/home/home.tscn", "a real touchscreen tap on victory Home opens home")

	# A milestone win queues the existing bonus action. Completion pays its
	# exact existing base reward plus previously collected loot, only once.
	setup_save(gs,10); await start(gs,10); lv = current_scene; lv.kills = lv.total
	lv._win(); await process_frame; await process_frame
	check(gs.pending_bonus_level == 10 and lv.overlay != null and lv.overlay.primary_action.text == "Bonus Level", "milestone victory offers the queued bonus level")
	if lv.overlay != null:
		await tap(lv.overlay.primary_action)
		lv = current_scene; lv.set_physics_process(false)
		check(lv.is_bonus_level and lv.bonus_milestone == 10, "bonus button opens the real queued bonus scene")
		var before_bonus_cash: int = gs.cash; var before_bonus_gems: int = gs.gems
		gs.add_combat_loot(9,2); lv.money_collected = 9; lv.gems_collected = 2; lv.kills = lv.total
		lv._win()
		check(label(lv.overlay,"CashAmount").text == "+0" and label(lv.overlay,"GemAmount").text == "+0", "bonus rewards also start counting from zero")
		await process_frame; await process_frame; await process_frame
		check(lv.overlay != null and lv.overlay.name == "VictoryScreen" and label(lv.overlay,"ResultTitle").text == "BONUS COMPLETE", "bonus win opens its new bonus victory variant")
		check(lv.overlay.find_child("CashCollectionEffect",true,false) != null and lv.overlay.find_child("DiamondCollectionEffect",true,false) != null, "bonus shows both collection effects")
		await create_timer(1.42).timeout
		check(label(lv.overlay,"CashAmount").text == "+159" and label(lv.overlay,"GemAmount").text == "+12", "bonus counters finish at base reward plus collected loot")
		check(gs.cash == before_bonus_cash + 159 and gs.gems == before_bonus_gems + 12 and gs.pending_bonus_level == 0 and bool(gs.completed_bonus_levels.get("10",false)), "bonus reward is saved once and clears its pending marker")
		var final_cash: int = gs.cash; var final_gems: int = gs.gems
		check(not gs.complete_bonus_level(10,1) and gs.cash == final_cash and gs.gems == final_gems, "completed bonus cannot be paid twice")
		if lv.overlay != null:
			await tap(lv.overlay.primary_action)
			check(current_scene != null and not current_scene.is_bonus_level and int(current_scene.data.id) == 11, "bonus Next Level returns to normal progression")

	# Bonus save failure follows the same atomic retry path, without marking
	# the bonus complete or showing a false reward before the write succeeds.
	setup_save(gs,11); gs.pending_bonus_level = 10; gs.save_game(); await start(gs,11); lv = current_scene
	check(lv.is_bonus_level, "synthetic queued bonus loads for save-failure test")
	lv.kills = lv.total
	check(DirAccess.make_dir_absolute(obstruction) == OK, "synthetic bonus-save obstruction created")
	lv._win(); await process_frame
	check(lv.completion_retry_pending and gs.cash == 500 and gs.gems == 20 and gs.pending_bonus_level == 10 and not bool(gs.completed_bonus_levels.get("10",false)), "failed bonus completion restores balances and the queued bonus")
	check(DirAccess.remove_absolute(obstruction) == OK, "synthetic bonus-save obstruction removed")
	retry_save = null
	for candidate: Button in lv.overlay.find_children("*","Button",true,false):
		if candidate.text == "Retry Save": retry_save = candidate
	if retry_save != null:
		await tap(retry_save)
		check(lv.overlay != null and lv.overlay.name == "VictoryScreen" and gs.cash == 650 and gs.gems == 30 and gs.pending_bonus_level == 0, "retrying bonus save pays its existing reward exactly once")
		var saved_cash: int = gs.cash; var saved_gems: int = gs.gems
		# Reproduce a stale already-claimed bonus scene without queuing a new
		# bonus through start_level; it must never duplicate the reward.
		gs.active_bonus_level = 10
		change_scene_to_file("res://scenes/level/level.tscn")
		await process_frame; await process_frame; await process_frame
		lv = current_scene; lv.set_physics_process(false); lv.kills = lv.total
		lv._win(); await process_frame; await process_frame
		check(lv.overlay != null and label(lv.overlay,"AlreadyClaimed") != null and gs.cash == saved_cash and gs.gems == saved_gems, "an already-claimed bonus displays no additional reward")
		if lv.overlay != null: await tap(lv.overlay.primary_action)
		check(current_scene != null and not current_scene.is_bonus_level and int(current_scene.data.id) == 11, "already-claimed bonus can return to normal progression")
	else: check(false,"bonus save failure offers Retry Save")

	# Locker presentation remains above the new win screen and returns to it.
	setup_save(gs,6); gs._make_locker_board(41); gs.save_game(); await start(gs,6); lv = current_scene
	lv.kills = lv.total; lv._win(); await process_frame; await process_frame; await process_frame
	check(lv.overlay != null and lv.overlay.name == "VictoryScreen" and lv.locker_ui != null and gs.locker_ready(), "queued locker appears above victory after the save")
	if lv.locker_ui != null:
		var locker = lv.locker_ui
		locker._pick(0); locker._pick(1); locker._pick(2)
		check(gs.locker_board.opened.size() == 3, "three locker choices still save real rewards")
		locker._finish(); await process_frame; await process_frame
		check(lv.locker_ui == null and lv.overlay != null and lv.overlay.name == "VictoryScreen" and not gs.locker_pending(), "finishing the locker returns to the existing victory actions")

	# A pending defeat timer must not create an overlay on a later scene.
	setup_save(gs,2); await start(gs,2); lv = current_scene; lv._lose()
	await start(gs,3); await create_timer(0.82).timeout
	check(current_scene != null and int(current_scene.data.id) == 3 and current_scene.overlay == null, "leaving during the loss delay does not create a stale result")
	print("LEVEL RESULT FLOW: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
