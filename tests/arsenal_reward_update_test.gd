extends SceneTree
const WholeGrass := preload("res://tests/whole_grass_helper.gd")
## Headless functional tests only, always inside an explicitly disposable user
## data directory. No gameplay preview and no access to a real player's save.
const Choice := preload("res://scripts/game/ten_character_selection.gd")
const Rig := preload("res://scripts/game/ten_character_player.gd")
const Meta := preload("res://scripts/game/ten_character_art_meta.gd")
var checks := 0
var failures := 0

func _init() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", message)

func write_json(path: String, value: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		printerr("Unable to write synthetic fixture: ", path)
		failures += 1
		return
	file.store_string(JSON.stringify(value))
	file.close()

func point(control: Control) -> Vector2:
	return root.get_stretch_transform() * control.get_global_rect().get_center()

func swipe(at: Vector2, delta: Vector2) -> void:
	var down := InputEventScreenTouch.new()
	down.index = 0
	down.pressed = true
	down.position = at
	Input.parse_input_event(down)
	await process_frame
	for i in range(1, 7):
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.position = at + delta * float(i) / 6.0
		drag.relative = delta / 6.0
		Input.parse_input_event(drag)
		await process_frame
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.pressed = false
	up.position = at + delta
	Input.parse_input_event(up)
	await process_frame
	await process_frame

func _run() -> void:
	# This isolated fixture exercises permanent purchases with free access off.
	Choice.expanded_roster = false
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing to run outside a declared disposable data root")
		quit(1)
		return
	var gs = root.get_node("GameState")
	var sfx = root.get_node("Sfx")
	sfx.enabled = false
	gs.haptics_enabled = false
	check(not FileAccess.file_exists(gs.SAVE_PATH) and not FileAccess.file_exists(Choice.SAVE_PATH), "fresh synthetic installation starts without a save")
	check(gs.is_standard_unlocked("standard") and not gs.is_standard_unlocked("shadow"), "new players start with one free Standard")
	check(Choice.read_selection() == {"look":"standard", "weapon":"energy_sword"}, "safe new-player selection")
	check(not Choice.save_selection("shadow", "energy_sword"), "unowned Standard cannot be equipped")
	check(not Choice.save_selection("standard", "knife"), "unowned non-starter weapon cannot be equipped")
	check(Choice.save_selection("standard", "energy_sword"), "free character equips the free starter weapon")
	gs.load_game()
	check(not gs.is_standard_unlocked("shadow") and not Choice._saved_standard_unlocked("shadow"), "schema-2 selection alone does not unlock every character")
	var speed: float = gs.player_speed()
	var damage: int = gs.player_damage()
	var cooldown: float = gs.attack_cooldown()
	var health: float = gs.max_health()
	gs.cash = 599
	check(not gs.buy_standard("shadow", 600) and gs.cash == 599, "insufficient cash is not spent")
	gs.cash = 1000
	gs.gems = 120
	gs.save_game()
	var disk_before_failure := FileAccess.get_file_as_string(gs.SAVE_PATH)
	var obstruction := ProjectSettings.globalize_path(gs.SAVE_PATH + ".tmp")
	check(DirAccess.make_dir_absolute(obstruction) == OK, "synthetic write-failure fixture is isolated")
	print("EXPECTING synthetic save errors: purchase rollback")
	check(not gs.buy_standard("shadow", 600) and gs.cash == 1000 and not gs.is_standard_unlocked("shadow") and FileAccess.get_file_as_string(gs.SAVE_PATH) == disk_before_failure, "failed Standard save rolls back cash and entitlement")
	check(not gs.buy_superior("crimson_blade", 120) and gs.gems == 120 and not gs.is_superior_unlocked("crimson_blade") and FileAccess.get_file_as_string(gs.SAVE_PATH) == disk_before_failure, "failed Superior save rolls back diamonds and entitlement")
	check(DirAccess.remove_absolute(obstruction) == OK, "synthetic write obstruction removed")
	check(not gs.buy_standard("shadow", 1) and gs.cash == 1000, "forged Standard price is rejected")
	check(gs.buy_standard("shadow", 600) and gs.cash == 400, "Standard character is unlocked for the listed cash")
	check(not gs.buy_standard("shadow", 600) and gs.cash == 400, "owned Standard cannot be charged twice")
	check(Choice.save_selection("shadow", "energy_sword") and Choice.read_selection().look == "shadow", "purchased Standard can be equipped")
	gs.standard_unlocks["future_standard"] = true
	gs.save_game()
	gs.standard_unlocks = {}
	gs.cash = 0
	gs.load_game()
	check(gs.cash == 400 and gs.is_standard_unlocked("shadow") and gs.is_standard_unlocked("future_standard") and not gs.is_standard_unlocked("speed_10"), "new ownership, unknown entitlements and wallet survive reload")
	check(gs.player_speed() == speed and gs.player_damage() == damage and gs.attack_cooldown() == cooldown and gs.max_health() == health, "cosmetic purchases do not change saved combat stats")

	# A genuine pre-update main save had every Standard available for free.
	var legacy := {"schema":4, "cash":512, "gems":333, "current_level":18, "unlocked_level":30,
		"selected_assassin":"fiesta", "unlocked_assassins":{"ronin":true,"fiesta":true,"future_assassin":true},
		"selected_knife":"frost", "unlocked_knives":{"standard":true,"frost":true},
		"upgrades":{"speed":2,"health":3,"damage":1}, "mission_claims":{"future_claim":true},
		"keys_collected":1, "superior_unlocks":{"crimson_blade":true,"future_superior":true}}
	write_json(gs.SAVE_PATH, legacy)
	write_json(Choice.SAVE_PATH, {"schema":1,"look":"speed_40","weapon":"thor"})
	var old_selection_bytes := FileAccess.get_file_as_string(Choice.SAVE_PATH)
	gs.load_game()
	check(gs.cash == 512 and gs.gems == 333 and gs.current_level == 18 and gs.upgrades.health == 3 and gs.keys_collected == 1, "legacy progress and currencies are preserved")
	check(gs.selected_assassin == "fiesta" and gs.selected_knife == "frost" and gs.unlocked_assassins.has("future_assassin") and gs.mission_claims.has("future_claim"), "legacy combat and unrelated entitlements are preserved")
	check(gs.is_superior_unlocked("crimson_blade") and gs.superior_unlocks.has("future_superior"), "existing Superior entitlements remain owned")
	for id in Choice.LOOKS:
		check(gs.is_standard_unlocked(id) and Choice._saved_standard_unlocked(id), "legacy free Standard remains available: " + id)
	check(Choice.read_selection() == {"look":"speed_40","weapon":"hammer"}, "legacy selected hammer maps to pictured hammer")
	check(FileAccess.get_file_as_string(Choice.SAVE_PATH) == old_selection_bytes, "reading legacy selection never overwrites it")
	var diamond_before: int = gs.gems
	check(not gs.buy_superior("frost_tech", 20) and gs.gems == diamond_before, "old and forged Superior price cannot bypass new price")
	check(gs.buy_superior("frost_tech", 120) and gs.gems == diamond_before - 120, "Superior is harder to unlock and charges once")
	gs.load_game()
	check(gs.is_standard_unlocked("health_40") and gs.is_superior_unlocked("crimson_blade") and gs.is_superior_unlocked("frost_tech"), "migrated access and Superior purchases survive save reload")

	# Migration also works when the pre-update selection is the only old file.
	DirAccess.remove_absolute(gs.SAVE_PATH)
	DirAccess.remove_absolute(gs.OLD_SAVE_PATH)
	DirAccess.remove_absolute(Choice.LEGACY_SELECTION_PATH)
	write_json(Choice.SAVE_PATH, {"schema":1,"look":"speed_40","weapon":"thor"})
	gs.load_game()
	check(gs.is_standard_unlocked("health_40") and Choice.save_selection("speed_30", "thor"), "selection-only legacy player retains free Standard access")
	gs.load_game()
	check(gs.is_standard_unlocked("health_40") and Choice.read_selection() == {"look":"speed_30","weapon":"hammer"}, "rewriting a legacy-only selection preserves its migration marker")

	# Every supplied illustrated weapon is the only visible active catalogue;
	# its pixel grip and all character rig attachments remain independently held.
	check(Choice.WEAPONS.size() == 25 and Choice.WEAPON_LABELS.size() == 25, "twenty-five pictured weapons are available")
	for old_id in Choice.LEGACY_WEAPON_MAP:
		check(Choice.resolve_weapon(old_id) == Choice.LEGACY_WEAPON_MAP[old_id], "legacy weapon maps safely: " + old_id)
	for weapon in Choice.WEAPONS:
		var icon := Choice.weapon_icon(weapon)
		var texture := load("res://assets/characters/arsenal-20/%s-grip.png" % weapon) as Texture2D
		var anchor: Array = Meta.WEAPON_GRIP[weapon]
		var image := texture.get_image()
		if image.is_compressed(): image.decompress()
		var pixel := Vector2i(roundi(float(anchor[0])), roundi(float(anchor[1])))
		check(icon != null and texture != null and Rect2i(Vector2i.ZERO,image.get_size()).has_point(pixel) and image.get_pixelv(pixel).a >= 0.45, weapon + " icon and real handle anchor load")
	for look in Choice.ALL_LOOKS:
		var rig := Rig.new()
		root.add_child(rig)
		rig.setup(look, "player")
		rig.set_process(false)
		for weapon in Choice.WEAPONS:
			rig.set_knife(weapon)
			var a: Array = Meta.WEAPON_GRIP[weapon]
			var anchor := Vector2(float(a[0]), float(a[1]))
			var fist := Vector2.ZERO if Rig.PARTS16.has(look) else rig.weapon_fist - rig.wrist_anchor
			check(rig.weapon_art.get_parent() == rig.wrist and rig.weapon_art.texture.resource_path.ends_with("/" + weapon + "-grip.png") and rig.weapon_art.to_global(anchor).distance_to(rig.wrist.to_global(fist)) < 0.04, look + "/" + weapon + " follows its real fist")
		if Choice.SUPERIOR_LOOKS.has(look):
			check(rig.superior_knife_arm != rig.superior_free_arm and rig.superior_knife_arm != null and rig.superior_free_arm != null, look + " retains independently animated arms")
		rig.free()

	# Validate generated shape dimensions for the complete authored campaign.
	var Level = load("res://scripts/game/level.gd")
	var counts := {"4x4":0, "1x3":0, "2x3":0}
	for n in range(1, 101):
		var lv = Level.new()
		lv._load_level(n)
		lv._build_grid()
		lv._build_walkable_regions()
		var old_blockers: Array = lv.blocking_rects.duplicate()
		lv._build_grass()
		check(lv.grass_groups.size() >= 2 and lv.grass_groups.size() <= 3 and lv.blocking_rects == old_blockers, "level %d retains reachable grass without changing collision" % n)
		for patch: Dictionary in lv.grass_groups:
			var shape := Vector2i(patch.shape)
			var valid := WholeGrass.valid_group(patch)
			check(valid, "level %d has only complete requested whole-grass patches" % n)
			if valid: counts["%dx%d" % [shape.x,shape.y]] += 1
		lv.free()
	check(counts["4x4"] > 0 and counts["1x3"] > 0 and counts["2x3"] > 0, "all three requested grass sizes occur")

	check(sfx.streams.has("money_collection") and sfx.streams.money_collection.resource_path == "res://assets/audio/money_collection.mp3", "supplied collection MP3 is imported into the sound pool")
	check(sfx.streams.has("hurt") and sfx.streams.hurt.resource_path == "res://assets/audio/hurt.mp3", "original tracked damage sound remains in use")
	gs.sound_enabled = true
	sfx.enabled = true
	for player in sfx.players:
		player.stream = sfx.streams.hurt
		player.play()
	sfx.play("money_collection")
	check(sfx.players.all(func(player): return player.stream == sfx.streams.hurt), "full pool of damage sounds is never interrupted by collection")
	for player in sfx.players:
		player.stop()
		player.stream = sfx.streams.coin
		player.play()
	sfx.play("money_collection")
	check(sfx.players.any(func(player): return player.stream == sfx.streams.money_collection), "collection sound plays when the non-damage pool is full")
	for player in sfx.players: player.stop()
	gs.sound_enabled = false
	sfx.play("money_collection")
	check(sfx.players.all(func(player): return not player.playing), "collection sound obeys the existing sound setting")
	sfx.enabled = false

	# Exercise real collection touch paths, purchase confirmation and reward FX.
	DirAccess.remove_absolute(Choice.SAVE_PATH)
	DirAccess.remove_absolute(Choice.LEGACY_SELECTION_PATH)
	gs.standard_unlocks = {"standard":true}
	gs.superior_unlocks = {}
	gs.cash = 1000
	gs.mission2_claimed = false
	gs.pending_bonus_level = 0
	gs.locker_board = {}
	gs.save_game()
	root.size = Vector2i(360,640)
	var home = load("res://scenes/home/home.tscn").instantiate()
	root.add_child(home)
	current_scene = home
	await process_frame
	await process_frame
	home._open_assassins("standard")
	await process_frame
	await process_frame
	await process_frame
	var scroll: ScrollContainer = home.collection_scroll
	# Simulate a taller collection to exercise swipes even if all four cards fit.
	home.find_child("CharacterCollectionEndInset", true, false).custom_minimum_size.y = 1200
	await process_frame; await process_frame
	var card := home.find_child("LookCard_shadow", true, false).get_node("PortraitButton") as Button
	var before_cash: int = gs.cash
	var selection := Choice.read_selection()
	check(home.find_child("StandardLock",true,false) != null and scroll.get_v_scroll_bar().max_value > scroll.get_v_scroll_bar().page, "locked Standard cards and a real vertical range are visible")
	await swipe(point(card),Vector2(0,-130))
	var down_position := scroll.scroll_vertical
	check(down_position > 30 and gs.cash == before_cash and Choice.read_selection() == selection and home.find_child("StandardPurchaseConfirmation",true,false) == null, "upward swipe scrolls down without an accidental purchase")
	await swipe(point(scroll),Vector2(0,130))
	check(scroll.scroll_vertical < down_position and gs.cash == before_cash, "downward swipe scrolls back up without buying")
	var tabs := home.find_child("CharacterCategories",true,false) as Control
	check(tabs != null and tabs.get_parent() != scroll.get_child(0), "character category tabs remain fixed outside the scrolling cards")
	check(home.find_child("CollectionScrollDown",true,false) == null and home.find_child("CollectionScrollUp",true,false) == null, "no scroll-arrow buttons remain")
	check(scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER, "the hidden scrollbar still supports dragging and the mouse wheel")
	await create_timer(0.32).timeout
	home._on_look_pressed("shadow")
	await process_frame
	var dialog = home.find_child("StandardPurchaseConfirmation",true,false)
	check(dialog != null and gs.cash == before_cash and not gs.is_standard_unlocked("shadow"), "cash unlock requires deliberate confirmation")
	if dialog != null:
		dialog.emit_signal("confirmed")
		await process_frame
		await process_frame
	check(gs.cash == before_cash - 600 and gs.is_standard_unlocked("shadow") and Choice.read_selection().look == "shadow", "confirmed Standard purchase spends exactly once and equips")
	home._close_overlay()
	await process_frame
	var mission_before: int = gs.cash
	var claim_file := FileAccess.get_file_as_string(gs.SAVE_PATH)
	check(DirAccess.make_dir_absolute(obstruction) == OK, "synthetic claim-write obstruction created")
	print("EXPECTING synthetic save error: mission rollback")
	home._claim_mission(2)
	check(gs.cash == mission_before and not gs.mission2_claimed and home.find_child("CashCollectionEffect",true,false) == null and FileAccess.get_file_as_string(gs.SAVE_PATH) == claim_file, "failed claim rolls back flags and cash without false animation")
	check(DirAccess.remove_absolute(obstruction) == OK, "synthetic claim-write obstruction removed")
	home._claim_mission(2)
	check(gs.cash == mission_before + 200 and gs.mission2_claimed and home.find_child("CashCollectionEffect",true,false) != null, "claim saves cash once and starts a collection animation")
	home._claim_mission(2)
	check(gs.cash == mission_before + 200, "repeat claim never duplicates money")
	var effect = home.find_child("CashCollectionEffect",true,false)
	var amount_label = effect.get_node_or_null("CollectedCashAmount") if effect != null else null
	check(amount_label != null and amount_label.text == "+200 CASH", "mission animation displays the actual reward")
	home.queue_free()
	await process_frame

	# Normal and bonus wins credit their existing completion amount exactly once.
	gs.cash = 1000
	gs.current_level = 1
	gs.unlocked_level = 1
	gs.pending_bonus_level = 0
	gs.active_bonus_level = 0
	gs.save_game()
	var lv = load("res://scenes/level/level.tscn").instantiate()
	root.add_child(lv)
	current_scene = lv
	lv.set_physics_process(false)
	lv.money_collected = 25 # These guard drops were already credited during play.
	lv.kills = lv.total
	var win_file := FileAccess.get_file_as_string(gs.SAVE_PATH)
	check(DirAccess.make_dir_absolute(obstruction) == OK, "synthetic win-write obstruction created")
	print("EXPECTING synthetic save error: normal completion rollback")
	lv._win()
	check(gs.cash == 1000 and gs.current_level == 1 and FileAccess.get_file_as_string(gs.SAVE_PATH) == win_file and lv.overlay.find_child("CashCollectionEffect",true,false) == null, "failed win save keeps completion, cash and effects uncommitted")
	check(DirAccess.remove_absolute(obstruction) == OK, "synthetic win-write obstruction removed")
	lv._retry_completion_save()
	lv._retry_completion_save() # A repeated tap must not pay the next level.
	lv._win(); lv._show_win15()
	var result = lv.overlay
	result.set_process(false); result._make_interactive()
	check(gs.cash == 1000 and int(result.data.base_cash) == 55, "normal result separates the 55 bonus from already-credited drops")
	result._on_collect_normal(); result._on_collect_normal()
	check(gs.cash == 1055 and gs.current_level == 2, "normal collection credits only the 55 completion cash once")
	lv.queue_free()
	await process_frame
	gs.cash = 2000
	gs.gems = 0
	gs.current_level = 11
	gs.pending_bonus_level = 10
	gs.active_bonus_level = 10
	gs.completed_bonus_levels = {}
	gs.save_game()
	var bonus = load("res://scenes/level/level.tscn").instantiate()
	root.add_child(bonus)
	current_scene = bonus
	bonus.set_physics_process(false)
	bonus.money_collected = 30
	bonus.kills = bonus.total
	var bonus_file := FileAccess.get_file_as_string(gs.SAVE_PATH)
	check(DirAccess.make_dir_absolute(obstruction) == OK, "synthetic bonus-write obstruction created")
	print("EXPECTING synthetic save error: bonus completion rollback")
	bonus._win()
	check(gs.cash == 2000 and gs.gems == 0 and gs.pending_bonus_level == 10 and not gs.completed_bonus_levels.has("10") and FileAccess.get_file_as_string(gs.SAVE_PATH) == bonus_file, "failed bonus save restores money and milestone")
	check(DirAccess.remove_absolute(obstruction) == OK, "synthetic bonus-write obstruction removed")
	bonus._retry_completion_save()
	bonus._retry_completion_save() # A repeated tap must not pay twice.
	bonus._win(); bonus._show_win15()
	result = bonus.overlay
	result.set_process(false); result._make_interactive()
	check(gs.cash == 2000 and int(result.data.base_cash) == 150, "bonus result excludes already-credited drops from its displayed bonus")
	result._on_collect_normal(); result._on_collect_normal()
	check(gs.cash == 2150 and gs.gems == 10 and gs.pending_bonus_level == 0, "bonus collection credits its existing reward once")
	bonus.queue_free()
	await process_frame
	print("ARSENAL / REWARDS / MIGRATION: ",checks," checks, ",failures," failures; grass ",counts)
	quit(1 if failures else 0)
