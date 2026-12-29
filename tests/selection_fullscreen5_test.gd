extends SceneTree
## Selection layout, currency artwork and consistent Peak Skill art. Uses only
## synthetic saves; no device, network, live ad, or APK is involved.
const Choice := preload("res://scripts/game/ten_character_selection.gd")
const CASH := preload("res://assets/ui/shop/shop_foreground_cash.png")
const DIAMOND := preload("res://assets/ui/shop/shop_foreground_diamond.png")
const GRENADE := preload("res://assets/ui/reference_selection4/grenade_reference.png")
const SMOKE := preload("res://assets/ui/reference_selection4/smoke_reference.png")
var checks := 0
var failures := 0

func _init() -> void: call_deferred("_run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", message)

func inspect_name(label: Label, minimum_font: int, context: String) -> void:
	var font := label.get_theme_font("font")
	var size := label.get_theme_font_size("font_size")
	check(size >= minimum_font, context + " has enlarged text")
	var line_count := label.get_line_count()
	var line_spacing := maxi(0, label.get_theme_constant("line_spacing"))
	check(line_count * font.get_height(size) + maxi(0, line_count - 1) * line_spacing <= label.size.y + 1.0, context + " fits vertically with wrapping and line spacing")
	check(label.get_visible_line_count() == line_count, context + " displays every wrapped line")
	for word in label.text.split(" "):
		check(font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= label.size.x + 1.0, context + " fits each word horizontally")

func inspect_price(button: Button, amount: int, currency: String, context: String) -> void:
	var expected: Texture2D = CASH if currency == "cash" else DIAMOND
	var group := button.get_node_or_null("CompactPrice") as HBoxContainer
	var art := button.get_node_or_null("CompactPrice/PriceCurrencyIcon") as TextureRect
	var text := button.get_node_or_null("CompactPrice/PriceText") as Label
	check(group != null and art != null and art.texture == expected, context + " uses the exact Shop " + currency + " art")
	check(text != null and text.text == button.text and group.get_theme_constant("separation") <= 2, context + " displays text and icon as one compact group")
	check(button.text.contains(str(amount)), context + " retains its exact price amount")
	check(not button.text.to_lower().contains("cash") and not button.text.to_lower().contains("diamond"), context + " uses art instead of currency words")
	check(button.tooltip_text.contains(str(amount)) and button.tooltip_text.contains(currency), context + " has an accessible price description")
	var font := button.get_theme_font("font")
	var width := font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size")).x
	var style := button.get_theme_stylebox("disabled" if button.disabled else "normal")
	check(width + 34.0 + 2.0 + style.get_minimum_size().x <= button.size.x + 1.0, context + " fits text and currency image without overlap")

func inspect_frame(home: Control, screen: Vector2i, is_character: bool) -> void:
	var background := home.find_child("ReferenceBlueSkullPattern", true, false) as TextureRect
	var title := home.find_child("GlossySelectionTitle", true, false) as TextureRect
	var close := home.find_child("CloseSelection", true, false) as Button
	var head := home.find_child("ReferenceSelectionHeader", true, false) as Control
	var view := root.get_visible_rect()
	check(background != null and background.get_parent() == home.overlay, str(screen) + " background belongs to fullscreen overlay")
	check(background != null and background.get_global_rect().is_equal_approx(view), str(screen) + " background covers the whole game viewport")
	check(title != null and title.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT and absf(title.get_global_rect().position.x - head.get_global_rect().position.x) < 1.1, str(screen) + " title art is left-aligned")
	check(title != null and close != null and title.get_global_rect().end.x <= close.get_global_rect().position.x + 1.0, str(screen) + " title and close controls do not overlap")
	check(home.find_child("ReferenceCrossedSwords", true, false) == null, str(screen) + " no crossed swords")
	check(home.find_child("CollectionScrollUp", true, false) == null and home.find_child("CollectionScrollDown", true, false) == null and home.collection_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER, str(screen) + " scroll arrows remain hidden")
	if is_character:
		check(home.find_child("CharacterCollectionBackdrop", true, false) == null, str(screen) + " no translucent character-grid backdrop")
		check(home.find_child("CharacterCollectionCaption", true, false) == null, str(screen) + " no Standard/Superior explanation")
		var gap := home.find_child("CharacterCollectionGap", true, false) as Control
		var tabs := home.find_child("CharacterCategories", true, false) as Control
		var grid := home.find_child("TenCharacterGrid", true, false) as Control
		if grid == null: grid = home.find_child("SuperiorCharacterGrid", true, false) as Control
		check(gap != null and gap.custom_minimum_size.y == 30.0 and gap.mouse_filter == Control.MOUSE_FILTER_IGNORE, str(screen) + " retains deliberate gap")
		check(gap != null and tabs != null and grid != null and grid.get_global_rect().position.y >= gap.get_global_rect().end.y - 1.0 and gap.get_global_rect().position.y >= tabs.get_global_rect().end.y - 1.0, str(screen) + " gap is between tabs and first cards")
	else:
		var old_info := false
		for label: Label in home.overlay.find_children("*", "Label", true, false):
			if label.text.contains("drag the red aim marker"): old_info = true
		check(not old_info, str(screen) + " old Peak Skills instruction removed")

func inspect_mock_safe_area(home: Control, screen: Vector2i, category: String) -> void:
	# Model a top cutout and side/bottom insets. Background stays full-viewport;
	# visible controls must remain inside the mock safe area plus extra top room.
	var top := minf(54.0, float(screen.y) * 0.1)
	var side := minf(12.0, float(screen.x) * 0.05)
	var safe := Rect2(side, top, float(screen.x) - side * 2.0, float(screen.y) - top - 10.0)
	home._layout_overlay(safe)
	await process_frame; await process_frame; await process_frame
	var background := home.find_child("ReferenceBlueSkullPattern", true, false) as Control
	var title := home.find_child("GlossySelectionTitle", true, false) as Control
	var close := home.find_child("CloseSelection", true, false) as Control
	var extra := minf(44.0, safe.size.y * 0.08)
	check(background.get_global_rect().is_equal_approx(root.get_visible_rect()), category + "/" + str(screen) + " background covers simulated cutout")
	check(safe.grow(1.0).encloses(title.get_global_rect()) and safe.grow(1.0).encloses(close.get_global_rect()), category + "/" + str(screen) + " header controls stay inside safe area")
	check(title.get_global_rect().position.y >= safe.position.y + extra - 1.0 and close.get_global_rect().position.y >= safe.position.y + extra - 1.0, category + "/" + str(screen) + " header has extra top padding")
	home._layout_overlay(ScreenUtil.safe_rect(root))
	await process_frame; await process_frame; await process_frame

func _run() -> void:
	# This isolated fixture exercises permanent purchases with free access off.
	Choice.expanded_roster = false
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing fullscreen selection test outside disposable user data"); quit(1); return
	var gs = root.get_node("GameState")
	gs.sound_enabled = false; gs.haptics_enabled = false; gs.locker_board = {}
	gs.cash = 10000; gs.gems = 1000; gs.peak_stock = {"grenade":3, "smoke":3}
	gs.standard_unlocks = {"standard":true}; gs.superior_unlocks = {}; gs.weapon_unlocks = {"energy_sword":true}
	gs.save_game(); Choice.save_selection("standard", "energy_sword")
	# Load after autoloads are ready; then inspect the real in-level controls.
	var picker = load("res://scripts/ui/peak_skill_control.gd").new()
	root.add_child(picker); await process_frame
	var world_script = load("res://scripts/game/peak_skill_visuals.gd")
	var visual_constants: Dictionary = world_script.get_script_constant_map()
	check((picker.grenade_button.get_node("ChoiceIcon") as TextureRect).texture == GRENADE and visual_constants.get("GRENADE") == GRENADE, "HUD and flying grenade reuse weapon-screen artwork")
	check((picker.smoke_button.get_node("ChoiceIcon") as TextureRect).texture == SMOKE and visual_constants.get("SMOKE") == SMOKE, "HUD and thrown smoke reuse weapon-screen artwork")
	picker.queue_free(); await process_frame
	var home: Control = load("res://scenes/home/home.tscn").instantiate()
	root.add_child(home); current_scene = home
	await process_frame; await process_frame
	for screen: Vector2i in [Vector2i(320,568), Vector2i(360,640), Vector2i(720,1280), Vector2i(720,1600), Vector2i(900,500)]:
		root.size = screen; await process_frame; await process_frame; await process_frame
		for category in ["standard", "superior"]:
			home._open_assassins(category); await process_frame; await process_frame; await process_frame
			inspect_frame(home, screen, true)
			await inspect_mock_safe_area(home, screen, category)
			var roster: Array = Choice.ACTIVE_STANDARDS if category == "standard" else Choice.SUPERIOR_LOOKS
			for id in roster:
				var card := home.find_child("LookCard_" + id, true, false) as Control
				var name_label := card.get_node("CharacterName") as Label
				inspect_name(name_label, 26, category + "/" + id)
				var badge := card.find_child("SelectedLookBadge", true, false) as Control
				if badge == null: badge = card.find_child("StandardLock" if category == "standard" else "SuperiorLock", true, false) as Control
				check((badge == null and Choice.FREE_ADDED_LOOKS.has(id)) or (badge != null and not badge.get_global_rect().intersects(name_label.get_global_rect())), category + "/" + id + " shows no unnecessary lock and name stays clear of any badge")
				var button := card.get_node("EquipLook") as Button
				if id != "standard" and not Choice.FREE_ADDED_LOOKS.has(id):
					var cost := int(Choice.STANDARD_COSTS[id] if category == "standard" else Choice.SUPERIOR_COSTS[id])
					inspect_price(button, cost, "cash" if category == "standard" else "diamonds", category + "/" + id)
				elif Choice.FREE_ADDED_LOOKS.has(id):
					check(button.text == "Equip" and button.get_node_or_null("CompactPrice") == null, category + "/" + id + " is immediately equippable without a price")
		home._open_knives(); await process_frame; await process_frame; await process_frame
		inspect_frame(home, screen, false)
		await inspect_mock_safe_area(home, screen, "weapon")
		for kind in ["grenade", "smoke"]:
			var panel := home.find_child("GrenadeSkillCard" if kind == "grenade" else "SmokeSkillCard", true, false) as Control
			var label := panel.get_node("PeakSkillName") as Label
			var art := panel.get_node("SkillArtwork") as TextureRect
			var button := panel.get_node("BuyGrenade" if kind == "grenade" else "BuySmoke") as Button
			check(label.get_theme_font_size("font_size") == 20, kind + " Peak Skill name stays at previous size")
			check(art.texture == (GRENADE if kind == "grenade" else SMOKE), kind + " weapon card uses the shared skill art")
			inspect_price(button, int(gs.PEAK_SKILL_PRICES[kind]), "cash", kind + " refill")
		for id in Choice.WEAPONS:
			var card := home.find_child("WeaponCard_" + id, true, false) as Control
			var label := card.get_node("WeaponName") as Label
			inspect_name(label, 24, "weapon/" + id)
			var button := card.get_node("EquipWeapon") as Button
			check(not label.get_global_rect().intersects(button.get_global_rect()), "weapon/" + id + " name stays clear of button")
			if id != "energy_sword":
				var price: Dictionary = Choice.WEAPON_PRICES[id]
				inspect_price(button, int(price.amount), String(price.currency), "weapon/" + id)
		home._close_overlay(); await process_frame
	check(gs.cash == 10000 and gs.gems == 1000 and gs.peak_skill_count("grenade") == 3 and gs.peak_skill_count("smoke") == 3 and Choice.read_selection() == {"look":"standard", "weapon":"energy_sword"}, "inspection does not change currencies, inventory or selections")
	print("FULLSCREEN SELECTION 5: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
