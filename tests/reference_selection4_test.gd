extends SceneTree
## Selection presentation and real-rig regression; disposable saves only.
## No ad requests, live network use, or changes to a player's project data.
const Choice := preload("res://scripts/game/ten_character_selection.gd")
const ART := "res://assets/ui/reference_selection4/"
var checks := 0
var failures := 0

func _init() -> void: call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", message)

func sprite_bounds(view: CanvasItem, sprite: Sprite2D) -> Rect2:
	var used: Rect2i = sprite.texture.get_image().get_used_rect()
	var start := Vector2(used.position) + sprite.offset
	if sprite.centered: start -= sprite.texture.get_size() * 0.5
	var transform: Transform2D = view.get_global_transform().affine_inverse() * sprite.get_global_transform()
	var points := [transform * start, transform * (start + Vector2(used.size.x, 0)), transform * (start + Vector2(0, used.size.y)), transform * (start + Vector2(used.size))]
	var result := Rect2(points[0], Vector2.ZERO)
	for point in points: result = result.expand(point)
	return result

func wheel(home: Control, index: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = index
	event.pressed = true
	event.position = home.collection_scroll.get_global_rect().get_center()
	home._input(event)

func _run() -> void:
	Choice.free_roster = true # Explicit free-preview fixture.
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing selection test outside disposable user data"); quit(1); return
	var gs = root.get_node("GameState")
	gs.sound_enabled = false; gs.haptics_enabled = false; gs.locker_board = {}
	gs.cash = 10000; gs.gems = 1000
	gs.standard_unlocks = {"standard":true}; gs.superior_unlocks = {}; gs.weapon_unlocks = {"energy_sword":true}
	gs.save_game(); Choice.save_selection("standard", "energy_sword")
	for name in ["blue_skull_background.png", "button_gold.png", "button_green.png", "character_card.png", "character_card_selected.png", "close_red.png", "crossed_swords.png", "grenade_reference.png", "lock_blue.png", "peak_card_grenade.png", "peak_card_smoke.png", "selected_badge.png", "smoke_reference.png", "tab_crown.png", "tab_dark.png", "tab_gold.png", "tab_star.png", "title_character_full.png", "title_weapon_full.png", "weapon_card.png", "weapon_card_selected.png", "white_check.png"]:
		check(ResourceLoader.exists(ART + name) and load(ART + name) is Texture2D, name + " is an importable selection texture")
	check(load("res://assets/fonts/LilitaOne-Regular.ttf") is Font and FileAccess.file_exists("res://assets/fonts/OFL-LilitaOne.txt"), "reference font and its license are present")
	root.size = Vector2i(720, 1280)
	var home: Control = load("res://scenes/home/home.tscn").instantiate()
	root.add_child(home); current_scene = home
	await process_frame; await process_frame
	for category in ["standard", "superior"]:
		home._open_assassins(category)
		await process_frame; await process_frame; await process_frame
		var background := home.find_child("ReferenceBlueSkullPattern",true,false) as TextureRect
		var title := home.find_child("GlossySelectionTitle",true,false) as TextureRect
		check(background != null and background.texture.resource_path == ART + "blue_skull_background.png", category + " uses the reference-style patterned background")
		check(title != null and title.texture.resource_path == ART + "title_character_full.png", category + " has the character heading")
		check(home.find_child("CollectionScrollUp",true,false) == null and home.find_child("CollectionScrollDown",true,false) == null and home.collection_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER, category + " has no scroll arrows")
		var scroll: ScrollContainer = home.collection_scroll
		var original := Choice.read_selection(); var cash_before: int = gs.cash; var gems_before: int = gs.gems
		wheel(home, MOUSE_BUTTON_WHEEL_DOWN); await process_frame
		check((scroll.get_v_scroll_bar().max_value <= scroll.get_v_scroll_bar().page or scroll.scroll_vertical > 0) and Choice.read_selection() == original and gs.cash == cash_before and gs.gems == gems_before, category + " mouse wheel scrolls without buying")
		wheel(home, MOUSE_BUTTON_WHEEL_UP); await process_frame
		check(scroll.scroll_vertical == 0, category + " mouse wheel scrolls back up")
		var roster: Array = Choice.ACTIVE_STANDARDS if category == "standard" else Choice.gallery_superiors()
		var grid := home.find_child("TenCharacterGrid" if category == "standard" else "SuperiorCharacterGrid",true,false)
		check(grid != null and grid.get_child_count() == roster.size(), category + " contains every character")
		for id in roster:
			var card := home.find_child("LookCard_" + id,true,false) as Panel
			var preview = card.find_child("RunningCharacterWithEquippedWeapon",true,false)
			check(preview != null and preview.rig.current_look == id and preview.rig.current_weapon == "energy_sword" and preview.rig.moving and not preview.preview_idle and preview.clip_contents, id + " is the live walking game rig, not a reference portrait")
			var before: float = preview.rig.pose16.stride_phase
			preview.rig._process(0.18)
			check(not is_equal_approx(preview.rig.pose16.stride_phase, before), id + " walking stride animation advances")
			var name_label := card.get_node("CharacterName") as Label
			var name_font := name_label.get_theme_font("font")
			var name_size := name_label.get_theme_font_size("font_size")
			var line_count := name_label.get_line_count()
			var line_spacing := maxi(0, name_label.get_theme_constant("line_spacing"))
			check(name_size >= 26 and line_count * name_font.get_height(name_size) + maxi(0, line_count - 1) * line_spacing <= name_label.size.y + 1.0, id + " larger name fits vertically, including wrapped lines")
			check(name_label.get_visible_line_count() == line_count, id + " displays every wrapped name line")
			for word in name_label.text.split(" "):
				check(name_font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x <= name_label.size.x + 1.0, id + " name word fits horizontally")
			var bonus := card.get_node("CharacterBonus") as Label
			check(bonus.text == Choice.bonus_label(id), id + " shows its live bonus")
			var action := card.get_node("EquipLook") as Button
			check(action.text in ["Equip", "Equipped"] and action.get_node_or_null("CompactPrice") == null, id + " has no price in free mode")
			var action_width := action.get_theme_font("font").get_string_size(action.text,HORIZONTAL_ALIGNMENT_LEFT,-1,action.get_theme_font_size("font_size")).x
			check(action_width <= action.size.x + 1.0, id + " displays the full action and price")
			for phase in range(4):
				preview.rig._process(0.19)
				for piece: Sprite2D in preview.rig.find_children("*", "Sprite2D", true, false):
					if piece.is_visible_in_tree() and piece.texture != null and piece != preview.rig.weapon_art:
						check(Rect2(Vector2.ZERO,preview.size).grow(0.25).encloses(sprite_bounds(preview,piece)), id + " animated body piece " + piece.name + " fits, gait phase " + str(phase))
				for weapon in Choice.WEAPONS:
					preview.rig.set_knife(weapon)
					var bounds := sprite_bounds(preview, preview.rig.weapon_art)
					check(Rect2(Vector2.ZERO,preview.size).grow(0.25).encloses(bounds), id + " displays the complete " + weapon + " art inside the animated portrait, gait phase " + str(phase))
		if category == "standard":
			check(home.find_child("SelectedLookBadge",true,false) != null, "equipped character has the reference-style check badge")
		else:
			check(home.find_child("SuperiorLock",true,false) == null, "free Superior cards have no locks")
		home._close_overlay(); await process_frame
	home._open_knives(); await process_frame; await process_frame; await process_frame
	var weapon_title := home.find_child("GlossySelectionTitle",true,false) as TextureRect
	check(weapon_title != null and weapon_title.texture.resource_path == ART + "title_weapon_character_style.png", "weapon title uses the Choose Character header treatment")
	check(home.find_child("PeakSkillsHeading",true,false) != null and home.find_child("BuyGrenade",true,false) != null and home.find_child("BuySmoke",true,false) != null, "both real Peak Skills purchase controls remain")
	check(home.find_child("CollectionScrollUp",true,false) == null and home.find_child("CollectionScrollDown",true,false) == null and home.collection_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER, "weapon screen has no scroll arrows")
	wheel(home, MOUSE_BUTTON_WHEEL_DOWN); await process_frame
	check(home.collection_scroll.scroll_vertical > 0, "weapon mouse wheel scrolls")
	wheel(home, MOUSE_BUTTON_WHEEL_UP); await process_frame
	check(home.collection_scroll.scroll_vertical == 0, "weapon mouse wheel scrolls up")
	var weapon_grid := home.find_child("TwentyWeaponGrid",true,false)
	check(weapon_grid != null and weapon_grid.get_child_count() == Choice.WEAPONS.size(), "all weapons remain available")
	for id in Choice.WEAPONS:
		var card := home.find_child("WeaponCard_" + id,true,false) as Panel
		var art := card.find_child("WeaponArtwork",true,false) as TextureRect
		check(art != null and art.texture == Choice.weapon_icon(id), id + " uses the game's weapon artwork")
		var action := card.get_node("EquipWeapon") as Button
		var price: Dictionary = Choice.WEAPON_PRICES[id]
		var expected := "Equipped" if id == "energy_sword" else str(int(price.amount))
		check(action.text == expected, id + " shows its actual ownership and price amount")
		if id != "energy_sword":
			var art_path := "res://assets/ui/shop/shop_foreground_cash.png" if String(price.currency) == "cash" else "res://assets/ui/shop/shop_foreground_diamond.png"
			var icon := action.get_node_or_null("CompactPrice/PriceCurrencyIcon") as TextureRect
			check(icon != null and icon.texture != null and icon.texture.resource_path == art_path, id + " uses the corresponding Shop currency image")
	check(gs.cash == 10000 and gs.gems == 1000 and Choice.read_selection() == {"look":"standard", "weapon":"energy_sword"}, "inspection and wheel movement do not change player progress")
	print("REFERENCE SELECTION: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
