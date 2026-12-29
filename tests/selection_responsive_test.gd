extends SceneTree
## Layout-only tests with disposable saves and no network/ad interaction.
const Choice := preload("res://scripts/game/ten_character_selection.gd")
var checks := 0
var failures := 0
func _init() -> void: call_deferred("_run")
func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: ", message)

func inspect_button(home: Node, button: Button, card: Control, safe: Rect2, name: String) -> void:
	var scroll: ScrollContainer = home.collection_scroll
	scroll.ensure_control_visible(button)
	await process_frame; await process_frame
	var target := button.get_global_rect()
	check(safe.grow(1).encloses(target) and scroll.get_global_rect().grow(1).encloses(target), name + " is reachable inside the safe scroll region")
	check(card.get_global_rect().grow(1).encloses(target), name + " button remains inside its card rather than clipping price text")
	check(target.size.x >= 25 and target.size.y >= 14, name + " has a nonzero usable scaled target")
	var font := button.get_theme_font("font")
	var text_width := font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size")).x
	var style := button.get_theme_stylebox("disabled" if button.disabled else "normal")
	check(text_width + style.get_minimum_size().x <= button.size.x + 1.0, name + " shows its complete action and currency")

func _run() -> void:
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing responsive selection test outside disposable data"); quit(1); return
	var gs = root.get_node("GameState")
	gs.sound_enabled = false; gs.haptics_enabled = false; gs.locker_board = {}
	gs.cash = 10000; gs.gems = 1000; gs.standard_unlocks = {"standard":true}
	gs.superior_unlocks = {}; gs.weapon_unlocks = {"energy_sword":true}
	gs.save_game(); Choice.save_selection("standard", "energy_sword")
	var home = load("res://scenes/home/home.tscn").instantiate()
	root.add_child(home); current_scene = home
	await process_frame; await process_frame
	for screen: Vector2i in [Vector2i(320,568), Vector2i(360,640), Vector2i(400,860), Vector2i(720,1280), Vector2i(900,500)]:
		root.size = screen; await process_frame; await process_frame; await process_frame
		var safe := ScreenUtil.safe_rect(root)
		for category in ["standard", "superior"]:
			home._open_assassins(category); await process_frame; await process_frame; await process_frame
			check(safe.grow(1).encloses(home.overlay_safe.get_global_rect()), category + " frame respects safe viewport " + str(screen))
			var bar: VScrollBar = home.collection_scroll.get_v_scroll_bar()
			var last: Control = home.find_child("LookCard_" + (str(Choice.ACTIVE_STANDARDS.back()) if category == "standard" else str(Choice.CHAMPIONS.back())),true,false)
			var accessible: bool = bar.max_value > bar.page or home.collection_scroll.get_global_rect().grow(1).encloses(last.get_global_rect())
			check(home.collection_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER and accessible, category + " has no visible arrow and its last card fits or can be scrolled to " + str(screen))
			var roster: Array = Choice.ACTIVE_STANDARDS if category == "standard" else Choice.gallery_superiors()
			for id in roster:
				var card = home.find_child("LookCard_" + id,true,false)
				var button = card.get_node("EquipLook") as Button
				await inspect_button(home, button, card, safe, str(screen) + "/" + id)
		home._open_knives(); await process_frame; await process_frame; await process_frame
		check(safe.grow(1).encloses(home.overlay_safe.get_global_rect()), "weapon frame respects safe viewport " + str(screen))
		check(home.collection_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER and home.collection_scroll.get_v_scroll_bar().max_value > home.collection_scroll.get_v_scroll_bar().page, "weapon scrollbar is hidden but has a range " + str(screen))
		for id in Choice.WEAPONS:
			var card = home.find_child("WeaponCard_" + id,true,false)
			var button = card.get_node("EquipWeapon") as Button
			await inspect_button(home, button, card, safe, str(screen) + "/" + id)
		home._close_overlay(); await process_frame
	check(gs.cash == 10000 and gs.gems == 1000 and Choice.read_selection().weapon == "energy_sword", "layout inspection never spends or changes the loadout")
	print("SELECTION RESPONSIVE: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
