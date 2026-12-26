extends Control
## Bottom-left control. Hold/drag to a choice or tap a choice, then aim on map.
signal skill_chosen(kind: String)
signal skill_cancelled

const FONT := preload("res://assets/fonts/Baloo2.ttf")
const GRENADE := preload("res://assets/ui/peak_grenade.svg")
const SMOKE := preload("res://assets/ui/peak_smoke.svg")
const CONTROL_SIZE := Vector2(250, 286)
const BUTTON_POS := Vector2(0, 198)

var main_button: Button
var grenade_button: Button
var smoke_button: Button
var menu_open := false
var armed := ""
var _held_touch := -1
var _mouse_held := false

func _ready() -> void:
	name = "PeakSkillsControl"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = CONTROL_SIZE
	main_button = Button.new()
	main_button.name = "PeakSkillsButton"
	main_button.text = "PEAK\nSKILLS"
	main_button.tooltip_text = "Hold to choose a skill; then drag the red target"
	main_button.position = BUTTON_POS
	main_button.size = Vector2(124, 88)
	main_button.focus_mode = Control.FOCUS_NONE
	_style(main_button, Color("1c6d6d"), 20)
	main_button.button_down.connect(_main_down)
	add_child(main_button)
	grenade_button = _choice("grenade", GRENADE, Vector2(0, 10))
	smoke_button = _choice("smoke", SMOKE, Vector2(0, 102))
	refresh()

func _style(button: Button, color: Color, font_size: int) -> void:
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color("bdc6c6"))
	for state in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = color if state == "normal" else (color.lightened(0.15) if state == "hover" else (color.darkened(0.18) if state == "pressed" else Color("46555a")))
		box.border_color = Color("102c32")
		box.set_border_width_all(3)
		box.set_corner_radius_all(16)
		button.add_theme_stylebox_override(state, box)

func _choice(kind: String, texture: Texture2D, pos: Vector2) -> Button:
	var button := Button.new()
	button.name = "ChooseGrenade" if kind == "grenade" else "ChooseSmoke"
	button.position = pos
	button.size = Vector2(216, 80)
	button.focus_mode = Control.FOCUS_NONE
	button.text = ""
	_style(button, Color("547844") if kind == "grenade" else Color("496f7e"), 19)
	button.pressed.connect(_choose.bind(kind))
	add_child(button)
	var icon := TextureRect.new()
	icon.texture = texture
	icon.position = Vector2(8, 6)
	icon.size = Vector2(67, 67)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(icon)
	var label := Label.new()
	label.name = "ChoiceLabel"
	label.position = Vector2(78, 5)
	label.size = Vector2(130, 70)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(label)
	return button

func refresh() -> void:
	if not is_instance_valid(main_button):
		return
	for item in [[grenade_button, "grenade", "GRENADE"], [smoke_button, "smoke", "SMOKE"]]:
		var button: Button = item[0]
		var count: int = GameState.peak_skill_count(item[1])
		button.visible = menu_open
		button.disabled = count <= 0
		var label := button.get_node("ChoiceLabel") as Label
		label.text = "%s\nx%d" % [item[2], count]
	main_button.text = "CANCEL\nAIM" if not armed.is_empty() else "PEAK\nSKILLS"

func _main_down() -> void:
	if not armed.is_empty():
		armed = ""
		menu_open = false
		refresh()
		skill_cancelled.emit()
		return
	menu_open = not menu_open
	refresh()

func _choose(kind: String) -> void:
	if GameState.peak_skill_count(kind) <= 0:
		return
	armed = kind
	menu_open = false
	refresh()
	skill_chosen.emit(kind)

func clear_aim() -> void:
	armed = ""
	menu_open = false
	_held_touch = -1
	_mouse_held = false
	refresh()

# GUI buttons allow a tap; this additional path supports the requested single
# hold-and-slide gesture. Starting on the main button never steers the player.
func _input(event: InputEvent) -> void:
	if not is_instance_valid(main_button) or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed and _held_touch < 0 and main_button.get_global_rect().has_point(event.position):
			_held_touch = event.index
		elif not event.pressed and event.index == _held_touch:
			_held_touch = -1
			_choose_at(event.position)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and main_button.get_global_rect().has_point(event.position):
			_mouse_held = true
		elif not event.pressed and _mouse_held:
			_mouse_held = false
			_choose_at(event.position)

func _choose_at(screen_point: Vector2) -> void:
	if not menu_open:
		return
	if grenade_button.get_global_rect().has_point(screen_point):
		_choose("grenade")
	elif smoke_button.get_global_rect().has_point(screen_point):
		_choose("smoke")
