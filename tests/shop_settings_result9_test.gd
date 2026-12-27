extends SceneTree
## Reference menus, banner-free results and save-safe user-requested changes.
## No real ads, real saves, network privacy form, APK or phone are exercised.
const Result := preload("res://scripts/ui/level_result.gd")
const Choice := preload("res://scripts/game/ten_character_selection.gd")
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
func _run() -> void:
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing screen9 test outside disposable user data"); quit(1); return
	root.size = Vector2i(720,1280)
	var gs = root.get_node("GameState")
	var ads = root.get_node("Ads")
	gs.sound_enabled = false; gs.haptics_enabled = false
	gs.cash = 1000; gs.gems = 25; gs.current_level = 1; gs.unlocked_level = 1
	gs.total_kills = 30; gs.flawless_count = 1
	gs.mission1_claimed = false; gs.mission2_claimed = false; gs.mission3_claimed = false
	gs.mission_claims = {}; gs.locker_board = {}; gs.keys_collected = 0
	gs.peak_stock = {"grenade":3,"smoke":3}; gs.upgrades = {"health":2,"damage":1,"speed":3}
	gs.save_game()
	change_scene_to_file("res://scenes/home/home.tscn"); await wait_frames()
	var home = current_scene
	check(home.cash_label.text == "1000", "home starts at the saved cash amount")
	var saved_upgrades: Dictionary = gs.upgrades.duplicate(true)
	var purchased_health: float = gs.max_health()
	var purchased_damage: int = gs.player_damage()
	var purchased_speed: float = gs.player_speed()

	# Both menus use the character-selection header and live controls.
	home._open_shop(); await wait_frames()
	var title := home.find_child("MenuHeaderText", true, false) as Label
	var title_art := home.find_child("GlossySelectionTitle", true, false) as TextureRect
	check(title != null and title.text == "SHOP" and title_art != null and title_art.texture == home.MENU9_HEADER, "Shop uses live title on Choose Character header art")
	check(home.find_child("CloseSelection", true, false) is Button and home.find_child("ShopReferenceFrame", true, false) != null, "Shop has the matching close button and reference frame")
	for pair in [["WatchKeyAdButton","key"],["WatchCashAdButton","cash"],["WatchDiamondAdButton","diamonds"]]:
		var button := home.find_child(pair[0], true, false) as Button
		check(button != null and button.text == ads.ad_button_text(pair[1]) and button.disabled == not ads.can_press_reward_ad(pair[1]), pair[0] + " retains truthful ad state")
	check(home.find_child("ShopKeyBalance", true, false).text.contains("0/3"), "Shop retains live key balance")
	check(home.find_child("TwentyWeaponGrid", true, false) == null and ads._session == 0, "opening Shop does not show an ad or replace weapons")

	home._open_settings(); await wait_frames()
	title = home.find_child("MenuHeaderText", true, false)
	title_art = home.find_child("GlossySelectionTitle", true, false)
	check(title != null and title.text == "Settings" and title_art.texture == home.MENU9_HEADER, "Settings uses the same character-selection header")
	var sound := home.find_child("SoundToggleButton", true, false) as Button
	var haptics := home.find_child("HapticsToggleButton", true, false) as Button
	var privacy := home.find_child("PrivacyPolicyButton", true, false) as Button
	var options := home.find_child("AdPrivacyOptionsButton", true, false) as Button
	check(sound != null and haptics != null and sound.text == "OFF" and haptics.text == "OFF", "settings display actual saved toggle states")
	check(privacy != null and privacy.text == "View" and privacy.get_signal_connection_list("pressed").size() > 0, "privacy policy remains a live View action")
	var options_row := options.get_meta("settings_row") as Control if options != null else null
	check(options_row != null and options_row.visible == ads.privacy_options_required(), "required ad privacy choices remain available conditionally")
	if sound != null and haptics != null:
		sound.pressed.emit(); haptics.pressed.emit(); await wait_frames()
		check(gs.sound_enabled and gs.haptics_enabled and sound.text == "ON" and haptics.text == "ON", "both settings toggle without changing their meaning")
		gs.load_game()
		check(gs.sound_enabled and gs.haptics_enabled, "sound and haptics settings persist on reload")
		gs.sound_enabled = false; gs.haptics_enabled = false; gs.save_game()
	home._close_overlay(); await wait_frames()

	# Reward commits once before visual count-up and can handle rapid claims.
	home._claim_mission(2)
	check(gs.cash == 1200 and gs.mission2_claimed and home.cash_label.text == "1000" and home._cash_counting, "mission reward saves immediately while displayed balance starts at old value")
	var saved := JSON.parse_string(FileAccess.get_file_as_string(gs.SAVE_PATH)) as Dictionary
	check(int(saved.get("cash",-1)) == 1200 and bool(saved.get("mission2_claimed",false)), "cash and claim are committed together before presentation")
	await create_timer(0.28).timeout
	var midway := int(home.cash_label.text)
	check(midway > 1000 and midway < 1200, "cash display visibly increases during the animation")
	home._claim_mission(1)
	check(gs.cash == 1350 and gs.mission1_claimed and home._cash_animation_start == midway and home._cash_animation_target == 1350, "a second quick claim retargets from the currently shown amount")
	home._claim_mission(1); home._claim_mission(2)
	check(gs.cash == 1350, "repeated mission claims never pay twice")
	await create_timer(1.35).timeout
	check(not home._cash_counting and home.cash_label.text == "1350", "concurrent claim animations finish at the exact actual balance")
	gs.cash = 0; gs.load_game()
	check(gs.cash == 1350 and gs.mission1_claimed and gs.mission2_claimed, "claims and combined rewards survive reload")
	home._refresh_values(); home._claim_mission(3)
	gs.cash += 7; gs.save_game(); home._refresh_values()
	check(not home._cash_counting and home.cash_label.text == str(gs.cash), "unrelated balance changes supersede an in-progress visual counter")
	await create_timer(1.3).timeout
	check(home.cash_label.text == str(gs.cash), "a canceled counter cannot overwrite a later balance")

	# Failure must not animate or mutate the wallet, stock or original save.
	gs.mission2_claimed = false; gs.cash = 2500; gs.save_game(); home._refresh_values()
	var saved_before := FileAccess.get_file_as_string(gs.SAVE_PATH)
	var obstruction := ProjectSettings.globalize_path(gs.SAVE_PATH + ".tmp")
	check(DirAccess.make_dir_absolute(obstruction) == OK, "synthetic save obstruction created")
	print("EXPECTING synthetic save errors: mission and direct Peak Skills")
	home._claim_mission(2)
	check(gs.cash == 2500 and not gs.mission2_claimed and not home._cash_counting and FileAccess.get_file_as_string(gs.SAVE_PATH) == saved_before, "failed mission save does not grant, claim or animate")
	home._open_knives(); await wait_frames()
	var original_stock: int = gs.peak_skill_count("smoke")
	home._buy_peak_skill("smoke"); await wait_frames()
	check(gs.cash == 2500 and gs.peak_skill_count("smoke") == original_stock and FileAccess.get_file_as_string(gs.SAVE_PATH) == saved_before, "failed direct refill rolls back cash and stock")
	check(home.find_child("SkillPurchaseConfirmation",true,false) == null and home.find_child("SkillPurchaseSaveError",true,false) != null, "failed refill shows an error, not a purchase confirmation")
	check(DirAccess.remove_absolute(obstruction) == OK, "synthetic save obstruction removed")
	var notice = home.find_child("SkillPurchaseSaveError",true,false)
	if notice != null: notice.emit_signal("confirmed")
	await wait_frames()
	check(home.find_child("StatUpgradesButton",true,false) == null and not home.has_method("_open_upgrades"), "Stat Upgrades is no longer offered")
	check(gs.upgrades == saved_upgrades and is_equal_approx(gs.max_health(),purchased_health) and gs.player_damage() == purchased_damage and is_equal_approx(gs.player_speed(),purchased_speed), "existing purchased upgrades and their effects remain unchanged")
	gs.load_game()
	check(gs.upgrades == saved_upgrades, "existing purchased upgrade levels remain saved")
	home._close_overlay(); await wait_frames()

	# Banner-free, actual selected portraits are framed by animated shaders.
	for won in [true,false]:
		var result := Result.new()
		result.setup({"won":won,"bonus":false,"level":9,"look":"shadow","stars":2,"kills":3,"total":7,"cash":150,"cash_balance":2650}, [["Next" if won else "Retry",func():pass],["Home",func():pass]])
		root.add_child(result); await wait_frames()
		var art := result.find_child("ReferenceResultArtwork",true,false) as TextureRect
		var pic := result.find_child("SelectedCharacter",true,false) as TextureRect
		var halo := result.find_child("PortraitRotatingLights",true,false) as ColorRect
		check(art != null and art.texture == (Result.WIN_SHELL if won else Result.LOSS_SHELL), "result uses correct banner-free blue panel")
		check(pic != null and pic.texture == Choice.portrait("shadow") and pic.material is ShaderMaterial and (pic.material as ShaderMaterial).shader == Result.PORTRAIT_MASK, "selected character uses a smooth circular portrait mask")
		check(halo != null and halo.mouse_filter == Control.MOUSE_FILTER_IGNORE and halo.material is ShaderMaterial and (halo.material as ShaderMaterial).shader == Result.RESULT_HALO and absf(float((halo.material as ShaderMaterial).get_shader_parameter("spin_speed"))) > 0.1, "result has independently rotating, non-intercepting light")
		check((result.find_child("ResultLevel",true,false) as Label).text == "LEVEL 09" and result.primary_action != null and result.secondary_action != null, "level and result navigation remain live")
		check(result.find_child("PerformanceCaption" if won else "EnemiesCaption",true,false) != null, "halo stays behind the relevant result caption")
		var img := art.texture.get_image() if art != null else null
		check(img != null and img.get_width() == 896 and img.get_height() == (1117 if won else 1084), "banner is removed and panel is trimmed without blank space")
		var unwanted := 0
		if img != null:
			for y in range(0,55,2):
				for x in range(0,img.get_width(),2):
					var c := img.get_pixel(x,y)
					if c.a > 0.5 and ((c.g > 0.6 and c.r < 0.25 and c.g > c.b * 1.3) if won else (c.r > 0.65 and c.r > c.g * 1.6 and c.r > c.b * 1.6)):
						unwanted += 1
		check(unwanted == 0, "removed green or red banner does not remain in top panel pixels")
		result.queue_free(); await wait_frames()
	check(gs.upgrades == saved_upgrades, "result presentation never changes purchased stat upgrades")
	print("SHOP SETTINGS RESULT 9: %d checks, %d failures (synthetic saves only)" % [checks,failures])
	quit(1 if failures else 0)
