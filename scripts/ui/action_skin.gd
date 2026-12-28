extends RefCounted
## Draw at the actual control size so short and wide actions share the same rim.
static func face(color: Color, state: String, radius := 26) -> StyleBoxFlat:
	var skin := StyleBoxFlat.new()
	var pressed := state == "pressed"
	var face_color := color.lightened(0.09) if state == "hover" else color
	if pressed: face_color = color.darkened(0.11)
	if state == "disabled": face_color = color.darkened(0.18)
	skin.bg_color = face_color
	skin.border_color = face_color.darkened(0.38)
	skin.set_border_width_all(3)
	skin.border_width_bottom = 4 if pressed else 10
	skin.set_corner_radius_all(radius)
	skin.corner_detail = 12
	skin.shadow_color = Color("02163cb0")
	skin.shadow_size = 2
	skin.shadow_offset = Vector2(0, 2 if pressed else 5)
	skin.content_margin_left = 8.0
	skin.content_margin_right = 8.0
	skin.content_margin_top = 6.0 if pressed else 3.0
	skin.content_margin_bottom = 6.0 if pressed else 10.0
	return skin

static func apply(button: Button, color: Color, radius := 26) -> void:
	for state in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, face(color, state, radius))
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.set_corner_radius_all(radius)
	ring.border_color = Color("fff7be")
	ring.set_border_width_all(3)
	button.add_theme_stylebox_override("focus", ring)
