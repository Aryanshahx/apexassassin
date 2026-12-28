extends Control
## A single press, slide and release chooses and uses one skill. No map aim.
signal gesture_started
signal gesture_cancelled
signal skill_chosen(kind: String)

const FONT := preload("res://assets/fonts/Baloo2.ttf")
# Use the same artwork shown on the weapon selection screen.
const GRENADE := preload("res://assets/ui/reference_selection4/grenade_reference.png")
const SMOKE := preload("res://assets/ui/reference_selection4/smoke_reference.png")
const LOGO := preload("res://assets/ui/peak_skills_logo.svg")
const CONTROL_SIZE := Vector2(240, 244)
const NO_POINTER := -999
const MOUSE_POINTER := -2

var main_button: Button
var main_logo: TextureRect
var grenade_button: Button
var smoke_button: Button
var menu_open := false
var selected := ""
var input_allowed := Callable()
# Level provides its remaining equipped count; inventory remains global.
var available_count := Callable()
var _pointer := NO_POINTER

func _ready() -> void:
	name = "PeakSkillsControl"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = CONTROL_SIZE
	main_button = Button.new()
	main_button.name = "PeakSkillsButton"
	main_button.position = Vector2(0, 126)
	main_button.size = Vector2(118, 118)
	main_button.focus_mode = Control.FOCUS_NONE
	main_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_button.tooltip_text = "Hold, slide to a skill, then release to use it"
	main_button.add_theme_font_override("font", FONT)
	main_button.add_theme_font_size_override("font_size", 21)
	main_button.add_theme_color_override("font_color", Color.WHITE)
	add_child(main_button)
	main_logo = TextureRect.new()
	main_logo.name = "PeakSkillsLogo"
	main_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	main_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	main_logo.texture = LOGO
	main_logo.position = Vector2(20, 20)
	main_logo.size = Vector2(78, 78)
	main_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_button.add_child(main_logo)
	main_button.draw.connect(_draw_skill_rim)
	grenade_button = _choice("grenade", GRENADE, Vector2(0, 2))
	smoke_button = _choice("smoke", SMOKE, Vector2(128, 2))
	refresh()

func _draw_skill_rim() -> void:
	var center := main_button.size * 0.5
	main_button.draw_arc(center, 51, PI * 1.09, PI * 1.91, 32, Color("ffffff80"), 3, true)
	main_button.draw_arc(center, 51, 0.25, PI - 0.25, 32, Color("031c6499"), 4, true)
	# The small upward chevron hints at the slide gesture.
	var ink := Color("ffe65b") if menu_open else Color.WHITE
	main_button.draw_polyline(PackedVector2Array([Vector2(50, 98), Vector2(59, 92), Vector2(68, 98)]), ink, 4, true)

func _style(button: Button, color: Color, selected_now: bool, empty: bool = false) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("46565a") if empty else (color.lightened(0.15) if selected_now else color)
	box.border_color = Color("ffe27b") if selected_now else Color("4adaff")
	box.set_border_width_all(5 if selected_now or button == main_button else 3)
	box.shadow_color = Color("071733bc")
	box.shadow_offset = Vector2(0, 4)
	box.shadow_size = 3
	# These square controls use a half-width radius: the visible button is round.
	box.set_corner_radius_all(64)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, box)

func _choice(kind: String, texture: Texture2D, pos: Vector2) -> Button:
	var button := Button.new()
	button.name = "ChooseGrenade" if kind == "grenade" else "ChooseSmoke"
	button.position = pos
	button.size = Vector2(112, 112)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(button)
	var icon := TextureRect.new()
	icon.name = "ChoiceIcon"
	# Set the expansion mode first: otherwise the 128px source texture can
	# clamp the intended 56px size and spill outside its circular choice.
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = texture
	icon.position = Vector2(28, 13)
	icon.size = Vector2(56, 56)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(icon)
	var label := Label.new()
	label.name = "ChoiceLabel"
	label.position = Vector2(2, 68)
	label.clip_text = true
	label.size = Vector2(108, 30)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(label)
	return button

func refresh() -> void:
	if not is_instance_valid(main_button):
		return
	# Logo replaces the wording in both states. The one continuous hold,
	# slide and release (including release-to-cancel) is unchanged.
	main_button.text = ""
	main_logo.modulate = Color("fff3bd") if menu_open else Color.WHITE
	_style(main_button, Color("064fbd"), menu_open)
	for item in [[grenade_button, "grenade", "GRENADE", Color("24753e")], [smoke_button, "smoke", "SMOKE", Color("473b9c")]]:
		var button: Button = item[0]
		var kind: String = item[1]
		var count: int = int(available_count.call(kind)) if available_count.is_valid() else GameState.peak_skill_count(kind)
		button.visible = menu_open
		button.disabled = count <= 0
		_style(button, item[3], selected == kind, count <= 0)
		var label := button.get_node("ChoiceLabel") as Label
		label.text = "%s x%d" % [item[2], count]
		(button.get_node("ChoiceIcon") as TextureRect).modulate = Color(1, 1, 1, 0.45 if count <= 0 else 1.0)

func _can_start() -> bool:
	return not input_allowed.is_valid() or bool(input_allowed.call())

func _local(screen_point: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * screen_point

func _inside_circle(button: Control, point: Vector2) -> bool:
	var radius := minf(button.size.x, button.size.y) * 0.5
	return point.distance_squared_to(button.position + button.size * 0.5) <= radius * radius

func _choice_at(screen_point: Vector2) -> String:
	var point := _local(screen_point)
	if _inside_circle(grenade_button, point): return "grenade"
	if _inside_circle(smoke_button, point): return "smoke"
	return ""

func _begin(pointer: int) -> void:
	_pointer = pointer
	selected = ""
	menu_open = true
	refresh()
	gesture_started.emit()

func _hover(screen_point: Vector2) -> void:
	var next := _choice_at(screen_point)
	if next != selected:
		selected = next
		refresh()
		if not selected.is_empty():
			Sfx.play("skill_select", -13.0)
			var icon := (grenade_button if selected == "grenade" else smoke_button).get_node("ChoiceIcon") as TextureRect
			icon.pivot_offset = icon.size * 0.5
			if icon.has_meta("pulse"):
				var previous: Tween = icon.get_meta("pulse")
				if previous.is_valid(): previous.kill()
			var pulse := icon.create_tween()
			icon.set_meta("pulse", pulse)
			pulse.tween_property(icon, "scale", Vector2.ONE * 1.09, 0.07)
			pulse.tween_property(icon, "scale", Vector2.ONE, 0.10)

func _release(screen_point: Vector2) -> void:
	var kind := _choice_at(screen_point)
	_pointer = NO_POINTER
	selected = ""
	menu_open = false
	refresh()
	if kind.is_empty():
		gesture_cancelled.emit()
	else:
		skill_chosen.emit(kind)

func cancel_gesture(notify := true) -> void:
	var had_gesture := _pointer != NO_POINTER
	_pointer = NO_POINTER
	selected = ""
	menu_open = false
	refresh()
	if had_gesture and notify:
		gesture_cancelled.emit()

func _notification(what: int) -> void:
	# A cancelled OS touch or backgrounded app must never spend an item later.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		cancel_gesture()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and is_inside_tree() and not is_visible_in_tree():
		cancel_gesture()

func _input(event: InputEvent) -> void:
	if not is_instance_valid(main_button) or not is_visible_in_tree():
		return
	if _pointer != NO_POINTER and not _can_start():
		cancel_gesture()
		return
	if _pointer != NO_POINTER and event.is_action_pressed("ui_cancel"):
		cancel_gesture()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch and event.device != InputEvent.DEVICE_ID_EMULATION:
		if _pointer == NO_POINTER:
			if event.pressed and not event.canceled and _can_start() and _inside_circle(main_button, _local(event.position)):
				_begin(event.index)
				get_viewport().set_input_as_handled()
		else:
			if _pointer == event.index and not event.pressed:
				if event.canceled: cancel_gesture()
				else: _release(event.position)
			# Do not let a second finger steer while the skill gesture is active.
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.device != InputEvent.DEVICE_ID_EMULATION:
		if _pointer != NO_POINTER:
			if _pointer == event.index: _hover(event.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT:
		if _pointer == NO_POINTER:
			if event.pressed and _can_start() and _inside_circle(main_button, _local(event.position)):
				_begin(MOUSE_POINTER)
				get_viewport().set_input_as_handled()
		else:
			if _pointer == MOUSE_POINTER and not event.pressed:
				_release(event.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION and _pointer != NO_POINTER:
		if _pointer == MOUSE_POINTER: _hover(event.position)
		get_viewport().set_input_as_handled()
