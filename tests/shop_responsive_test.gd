extends SceneTree
## Real Godot controls and simulated mobile safe areas. No SDK, network, UMP
## result or live ad is used. Each run requires a disposable user-data root.
var checks := 0
var failures := 0
func _init() -> void: call_deferred("_run")
func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: ", message)
func tap(control: Control) -> void:
	var at := root.get_stretch_transform() * control.get_global_rect().get_center()
	var down := InputEventScreenTouch.new(); down.index = 0; down.position = at; down.pressed = true
	Input.parse_input_event(down); await process_frame
	var up := InputEventScreenTouch.new(); up.index = 0; up.position = at; up.pressed = false
	Input.parse_input_event(up); await process_frame; await process_frame
func _run() -> void:
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing Shop layout test outside disposable user data"); quit(1); return
	root.size = Vector2i(720, 1280)
	var gs = root.get_node("GameState")
	var ads = root.get_node("Ads")
	gs.sound_enabled = false; gs.haptics_enabled = false
	gs.locker_board = {}; gs.keys_collected = 1; gs.pending_bonus_level = 0; gs.active_bonus_level = 0
	gs.save_game()
	change_scene_to_file("res://scenes/home/home.tscn")
	await process_frame; await process_frame; await process_frame
	var home = current_scene
	home._open_shop(); await process_frame; await process_frame; await process_frame
	check(not ads._native_available(), "desktop test fails closed and cannot load a live ad")
	var names := ["WatchKeyAdButton", "WatchCashAdButton", "WatchDiamondAdButton"]
	for name in ["ShopKeysInfo", "ShopCashInfo", "ShopDiamondsInfo"]:
		var card := home.find_child(name, true, false) as PanelContainer
		check(card != null and card.find_child("RewardArtwork",true,false) != null and card.find_child("RewardCopy",true,false) != null, name + " contains separate art and description")
	var captures := {"count": 0}
	for name in names:
		var btn := home.find_child(name, true, false) as Button
		check(btn != null and btn.disabled and btn.get_node("WatchAdShine").mouse_filter == Control.MOUSE_FILTER_IGNORE, name + " is real, opt-in and safely disabled on desktop")
		btn.disabled = false # Input routing only: desktop Ads still fails closed.
		btn.pressed.connect(func(): captures.count += 1)
	# Relative rectangles simulate insets, narrow phones, tall phones and a
	# short landscape window, all inside the real 720x1280 test viewport.
	for safe: Rect2 in [Rect2(0,0,720,1280), Rect2(18,55,684,1150), Rect2(0,0,360,640), Rect2(12,18,320,568), Rect2(4,4,700,360)]:
		home._layout_overlay(safe)
		await process_frame; await process_frame; await process_frame
		var scroll: ScrollContainer = home.collection_scroll
		check(safe.grow(1).encloses(home.overlay_safe.get_global_rect()), "Shop frame stays inside safe area " + str(safe))
		for name in names:
			var button := home.find_child(name, true, false) as Button
			scroll.ensure_control_visible(button)
			await process_frame; await process_frame
			var target := button.get_global_rect()
			check(safe.grow(1).encloses(target) and scroll.get_global_rect().grow(1).encloses(target), name + " fits its visible scroll region " + str(safe.size))
			check(target.size.x >= 45 and target.size.y >= 18, name + " has a usable scaled target " + str(target.size))
			var before := int(captures.count)
			await tap(button)
			check(int(captures.count) == before + 1, name + " receives exactly one real touchscreen tap " + str(safe.size))
			check(ads._session == 0 and not ads._showing, "desktop tap cannot request or show a real ad")
	home._close_overlay()
	await process_frame
	print("SHOP RESPONSIVE: ", checks, " checks, ", failures, " failures")
	quit(1 if failures else 0)
