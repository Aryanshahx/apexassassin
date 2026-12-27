extends Control
## One free daily spin. The chosen prize is saved before the animation so
## closing the overlay or stopping the app cannot lose or duplicate a reward.

signal closed

const FONT := preload("res://assets/fonts/LilitaOne-Regular.ttf")
const BACKGROUND := preload("res://assets/ui/reference_selection4/blue_skull_background.png")
const MATCHING_TITLE := preload("res://assets/ui/reference_selection4/title_wheel_character_style.png")
const GOLD_BUTTON := preload("res://assets/ui/reference_selection4/button_gold.png")
const CLOSE_BUTTON := preload("res://assets/ui/reference_selection4/close_red.png")
const CASH_ICON := preload("res://assets/ui/cash.png")
const GEM_ICON := preload("res://assets/ui/gem.png")
const SPIN_SOUND := preload("res://assets/audio/wheel_spin.mp3")
const SEG_COLORS := [
	Color("e52375"), Color("0787d4"), Color("ff7900"), Color("9b38dc"),
	Color("25c82f"), Color("16b9a8"), Color("ffa900"), Color("df00ca"),
]
const RADIUS := 275.0
# Screen-upright prize stacks: icon first, amount below, regardless of angle.
# The compact dimensions fit inside every 45-degree wedge while it rotates.
const PRIZE_FONT_SIZE := 38
const PRIZE_ICON_SIZE := 50.0
const PRIZE_GAP := 3.0
const PRIZE_OUTLINE := 5
const PRIZE_RADIAL_POSITION := RADIUS * 0.68
# Matches the supplied 3.683-second recording without changing its pitch.
const SPIN_SECONDS := 3.68

var safe_center: Control
var dial: Control
var pointer: Control
var spin_btn: Button
var result_lbl: Label
var note_lbl: Label
var spin_audio: AudioStreamPlayer
var angle := 0.0 # Fresh wheel matches the reference; saved results snap to their centres.
var spinning := false
var win_index := 0
var prize_gems := 0
var prize_cash := 0
var pending_prize: Dictionary = {}
var dial_font: FontVariation

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Artwork covers the viewport; controls are fitted inside the safe area.
	var background := TextureRect.new()
	background.name = "WheelBlueSkullBackground"
	background.texture = BACKGROUND
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	spin_audio = AudioStreamPlayer.new()
	spin_audio.name = "WheelSpinAudio"
	spin_audio.stream = SPIN_SOUND
	spin_audio.volume_db = -6.0
	add_child(spin_audio)
	dial_font = FontVariation.new()
	dial_font.base_font = FONT
	dial_font.variation_embolden = 0.1

	var center := Control.new()
	safe_center = center
	center.custom_minimum_size = Vector2(720, 1280)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var stage := Control.new()
	stage.name = "WheelPortraitStage"
	stage.custom_minimum_size = Vector2(720, 1280)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(stage)
	center.resized.connect(_layout_safe_stage.bind(stage))

	# Use the same glossy blue title treatment as Choose Character.
	var plaque := TextureRect.new()
	plaque.name = "WheelTitlePlaque"
	plaque.tooltip_text = "Lucky Wheel"
	plaque.texture = MATCHING_TITLE
	plaque.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plaque.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	plaque.position = Vector2(22, 45); plaque.size = Vector2(480, 94)
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(plaque)

	var close := Button.new()
	close.name = "CloseWheelButton"
	close.tooltip_text = "Close lucky wheel"
	close.position = Vector2(616, 48); close.size = Vector2(78, 78)
	_texture_button(close, CLOSE_BUTTON)
	close.pressed.connect(_close)
	stage.add_child(close)

	var wheel_wrap := Control.new()
	wheel_wrap.name = "WheelArtwork"
	wheel_wrap.size = Vector2(720, 950)
	wheel_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wheel_wrap.draw.connect(_draw_sparkles.bind(wheel_wrap))
	stage.add_child(wheel_wrap)
	dial = Control.new()
	dial.position = Vector2(360, 555)
	dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dial.draw.connect(_draw_dial)
	wheel_wrap.add_child(dial)
	pointer = Control.new()
	pointer.position = dial.position
	pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pointer.draw.connect(_draw_pointer)
	wheel_wrap.add_child(pointer)

	result_lbl = _label(31, 5)
	result_lbl.name = "WheelResult"
	result_lbl.position = Vector2(32, 901); result_lbl.size = Vector2(656, 62)
	result_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result_lbl.add_theme_color_override("font_color", Color("ffe369"))
	stage.add_child(result_lbl)

	spin_btn = Button.new()
	spin_btn.name = "SpinButton"
	spin_btn.text = "SPIN"
	spin_btn.position = Vector2(157, 985); spin_btn.size = Vector2(406, 150)
	_texture_button(spin_btn, GOLD_BUTTON)
	spin_btn.add_theme_font_override("font", FONT)
	spin_btn.add_theme_font_size_override("font_size", 79)
	spin_btn.add_theme_constant_override("outline_size", 7)
	spin_btn.add_theme_color_override("font_color", Color.WHITE)
	spin_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	spin_btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	spin_btn.add_theme_color_override("font_disabled_color", Color("f2e4c0"))
	spin_btn.add_theme_color_override("font_outline_color", Color("542500"))
	spin_btn.tooltip_text = "Use your one free daily spin"
	spin_btn.pressed.connect(_spin)
	stage.add_child(spin_btn)

	note_lbl = _label(28, 5)
	note_lbl.name = "DailySpinNote"
	note_lbl.position = Vector2(25, 1166); note_lbl.size = Vector2(670, 76)
	note_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stage.add_child(note_lbl)

	# On tall phones keep the title near the safe top and distribute the wheel,
	# action and daily note down the extra height rather than centering a short
	# fixed panel in a large blank frame. Width and aspect stay unchanged.
	stage.resized.connect(_layout_wheel_stage.bind(stage))
	_layout_wheel_stage(stage)
	safe_center.minimum_size_changed.connect(func(): call_deferred("_fit"))
	get_viewport().size_changed.connect(_fit)
	ScreenUtil.watch(self, _fit)
	_fit()
	_layout_safe_stage(stage)
	_refresh_state()

func _layout_safe_stage(stage: Control) -> void:
	if not is_instance_valid(stage) or not is_instance_valid(safe_center): return
	stage.position = Vector2((safe_center.size.x - 720.0) * 0.5, 0.0)
	stage.size = Vector2(720.0, safe_center.size.y)
	_layout_wheel_stage(stage)

func _layout_wheel_stage(stage: Control) -> void:
	if not is_instance_valid(stage): return
	var extra := maxf(0.0, stage.size.y - 1280.0)
	var artwork := stage.get_node_or_null("WheelArtwork") as Control
	if is_instance_valid(artwork): artwork.position.y = extra * 0.40
	if is_instance_valid(result_lbl): result_lbl.position.y = 901.0 + extra * 0.56
	if is_instance_valid(spin_btn): spin_btn.position.y = 985.0 + extra * 0.75
	if is_instance_valid(note_lbl): note_lbl.position.y = 1166.0 + extra * 0.90

func _texture_button(button: Button, texture: Texture2D) -> void:
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := StyleBoxTexture.new()
		style.texture = texture
		style.content_margin_left = 8; style.content_margin_right = 8
		style.content_margin_top = 0; style.content_margin_bottom = 12
		if state == "pressed": style.modulate_color = Color(0.85, 0.85, 0.85, 1.0)
		if state == "disabled": style.modulate_color = Color(0.72, 0.72, 0.72, 1.0)
		button.add_theme_stylebox_override(state, style)
	var focus := _box(Color(0, 0, 0, 0), Color.WHITE, 15, 3)
	button.add_theme_stylebox_override("focus", focus)

func _draw_sparkles(target: Control) -> void:
	for p: Vector2 in [Vector2(84, 234), Vector2(164, 200), Vector2(279, 190), Vector2(491, 191), Vector2(598, 218), Vector2(664, 274), Vector2(52, 751), Vector2(680, 704), Vector2(108, 855), Vector2(218, 902), Vector2(492, 909), Vector2(640, 860)]:
		var r := 8.0 if int(p.x) % 2 == 0 else 5.0
		target.draw_colored_polygon(PackedVector2Array([p + Vector2(0,-r*1.5), p + Vector2(r*0.3,-r*0.3), p + Vector2(r,0), p + Vector2(r*0.3,r*0.3), p + Vector2(0,r*1.5), p + Vector2(-r*0.3,r*0.3), p + Vector2(-r,0), p + Vector2(-r*0.3,-r*0.3)]), Color("ffe77a"))

func _process(_delta: float) -> void:
	# Also honor a setting changed while the overlay is already open.
	if is_instance_valid(spin_audio) and spin_audio.playing and (not Sfx.enabled or not GameState.sound_enabled):
		spin_audio.stop()

func _exit_tree() -> void:
	if is_instance_valid(spin_audio):
		spin_audio.stop()

func _close() -> void:
	# The reward, if any, is already saved. Freeing the child stops its sound
	# and kills the node-bound tween even when the user closes mid-animation.
	if is_instance_valid(spin_audio): spin_audio.stop()
	closed.emit()
	queue_free()

func _fit() -> void:
	var safe := ScreenUtil.safe_rect(get_viewport())
	if is_instance_valid(safe_center):
		ScreenUtil.fit_container(safe_center, safe)

func _segment_angle(index: int) -> float:
	return fposmod(-(float(index) + 0.5) * TAU / float(GameState.WHEEL_PRIZES.size()), TAU)

func _segment_under_pointer(value: float) -> int:
	var count := GameState.WHEEL_PRIZES.size()
	return mini(count - 1, int(floor(fposmod(-value, TAU) / (TAU / float(count)))))

func _prize_text(prize: Dictionary) -> String:
	return "+%d %s!" % [int(prize.amount), "DIAMONDS" if String(prize.kind) == "gems" else "CASH"]

func _refresh_state() -> void:
	if GameState.can_spin_wheel():
		spin_btn.disabled = false
		spin_btn.text = "SPIN"
		spin_btn.add_theme_font_size_override("font_size", 79)
		note_lbl.text = "ONE FREE SPIN EVERY DAY"
		result_lbl.text = ""
		pointer.visible = true
	else:
		spin_btn.disabled = true
		spin_btn.text = "SPIN"
		spin_btn.add_theme_font_size_override("font_size", 79)
		var saved: Dictionary = GameState.today_wheel_result()
		if saved.is_empty():
			# Earlier releases never saved the segment. Do not display a random
			# position and imply it was the old reward.
			pointer.visible = false
			result_lbl.text = "TODAY'S SPIN USED"
			note_lbl.text = "The previous result was not recorded. New spin tomorrow."
		else:
			win_index = int(saved.index)
			angle = _segment_angle(win_index)
			pointer.visible = true
			result_lbl.text = _prize_text(saved)
			note_lbl.text = "Today's prize was saved. New spin tomorrow!"
	if is_instance_valid(dial): dial.queue_redraw()

func _spin() -> void:
	if spinning or not GameState.can_spin_wheel():
		return
	var rolled := GameState.roll_wheel()
	var prize := GameState.claim_wheel(rolled)
	if prize.is_empty():
		_refresh_state()
		note_lbl.text = "Could not save your spin. Please try again."
		return
	win_index = rolled
	pending_prize = prize.duplicate(true)
	spinning = true
	spin_btn.disabled = true
	result_lbl.text = ""
	note_lbl.text = "Spinning..."
	# The committed segment ends with its centre exactly under the pointer,
	# including when a wheel control is reused with a nonzero starting angle.
	pointer.visible = true
	var delta := TAU * 4.0 + fposmod(_segment_angle(win_index) - angle, TAU)
	var start := angle
	if Sfx.enabled and GameState.sound_enabled:
		spin_audio.play()
	var tw := create_tween()
	tw.tween_method(func(v: float):
		angle = v
		dial.queue_redraw(), start, start + delta, SPIN_SECONDS)\
		.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_landed)

func _landed() -> void:
	if not spinning:
		return
	spinning = false
	# Snap to the centre of the committed segment, not an independently
	# calculated display result. This is also the angle restored on reopen.
	angle = _segment_angle(win_index)
	if is_instance_valid(dial): dial.queue_redraw()
	if is_instance_valid(spin_audio): spin_audio.stop()
	var prize := pending_prize
	pending_prize = {}
	if prize.is_empty():
		_refresh_state()
		return
	var amount := int(prize.amount)
	if String(prize.kind) == "gems":
		prize_gems = amount
		result_lbl.text = _prize_text(prize)
	else:
		prize_cash = amount
		result_lbl.text = _prize_text(prize)
	Sfx.play("win")
	GameState.vibrate(30)
	spin_btn.text = "SPIN"
	spin_btn.add_theme_font_size_override("font_size", 79)
	spin_btn.disabled = true
	note_lbl.text = "Prize added to your balance. New spin tomorrow!"

func _prize_layout(mid: float, amount: int) -> Dictionary:
	# Keep each whole prize attached to its segment's centre, but counter the
	# dial rotation so both the icon and number stay upright on screen. Unlike
	# flipping just the text, the ordering can never reverse halfway round.
	var text := str(amount)
	var width := dial_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, PRIZE_FONT_SIZE).x
	var height := dial_font.get_height(PRIZE_FONT_SIZE)
	var top := -(PRIZE_ICON_SIZE + PRIZE_GAP + height) * 0.5
	var icon_rect := Rect2(-PRIZE_ICON_SIZE * 0.5, top, PRIZE_ICON_SIZE, PRIZE_ICON_SIZE)
	var text_rect := Rect2(-width * 0.5, top + PRIZE_ICON_SIZE + PRIZE_GAP, width, height)
	return {
		"center": Vector2.from_angle(mid) * PRIZE_RADIAL_POSITION,
		"rotation": 0.0,
		"icon_rect": icon_rect,
		"text_rect": text_rect,
		"baseline": text_rect.position + Vector2(0, dial_font.get_ascent(PRIZE_FONT_SIZE)),
	}

func _draw_dial() -> void:
	var n := GameState.WHEEL_PRIZES.size()
	var seg := TAU / float(n)
	# Heavy black-and-gold case, then eight actual independently rotating prizes.
	dial.draw_circle(Vector2(0, 9), RADIUS + 48, Color("061c4b"))
	dial.draw_circle(Vector2.ZERO, RADIUS + 48, Color("542b05"))
	dial.draw_circle(Vector2.ZERO, RADIUS + 42, Color("ffd46b"))
	dial.draw_circle(Vector2.ZERO, RADIUS + 37, Color("b6640a"))
	dial.draw_circle(Vector2.ZERO, RADIUS + 30, Color("ffbd30"))
	dial.draw_circle(Vector2.ZERO, RADIUS + 18, Color("ffc755"))
	dial.draw_circle(Vector2.ZERO, RADIUS + 10, Color("663008"))
	dial.draw_circle(Vector2.ZERO, RADIUS + 5, Color("160b22"))
	for i in range(n):
		var a0 := angle + i * seg - PI / 2.0
		var a1 := a0 + seg
		var pts := PackedVector2Array([Vector2.ZERO])
		for j in range(25):
			pts.append(Vector2.from_angle(a0 + (a1 - a0) * float(j) / 24.0) * RADIUS)
		dial.draw_colored_polygon(pts, SEG_COLORS[i % SEG_COLORS.size()])
		# Dark perimeter band and bright inner face match the illustrated wheel.
		var inner := PackedVector2Array([Vector2.ZERO])
		for j in range(25):
			inner.append(Vector2.from_angle(a0 + (a1 - a0) * float(j) / 24.0) * (RADIUS - 25.0))
		dial.draw_colored_polygon(inner, Color(1, 1, 1, 0.08))
		dial.draw_line(Vector2.ZERO, Vector2.from_angle(a0) * RADIUS, Color("2a0e24"), 7.0, true)
		var mid := a0 + seg * 0.5
		var prize: Dictionary = GameState.WHEEL_PRIZES[i]
		var text := str(int(prize.amount))
		var layout := _prize_layout(mid, int(prize.amount))
		var icon: Texture2D = GEM_ICON if String(prize.kind) == "gems" else CASH_ICON
		# Do not rotate the local stack: the icon remains ABOVE its amount
		# throughout animation and at every saved/reopened wheel position.
		dial.draw_set_transform(layout.center, layout.rotation, Vector2.ONE)
		dial.draw_texture_rect(icon, layout.icon_rect, false)
		dial.draw_string_outline(dial_font, layout.baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, PRIZE_FONT_SIZE, PRIZE_OUTLINE, Color("160b1b"))
		dial.draw_string(dial_font, layout.baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, PRIZE_FONT_SIZE, Color.WHITE)
		dial.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in range(24):
		var light := Vector2.from_angle(float(i) * TAU / 24.0) * (RADIUS + 29.0)
		dial.draw_circle(light, 12, Color(1, 0.91, 0.36, 0.30))
		dial.draw_circle(light, 8, Color("fff28f"))
		dial.draw_circle(light + Vector2(-2, -2), 4, Color("fffbd1"))
	dial.draw_circle(Vector2(0, 4), 70, Color("602b08"))
	dial.draw_circle(Vector2.ZERO, 67, Color("ffe17b"))
	dial.draw_circle(Vector2.ZERO, 59, Color("aa570f"))
	dial.draw_circle(Vector2.ZERO, 52, Color("f9a72d"))
	dial.draw_circle(Vector2(0, -3), 44, Color("ffc94a"))
	var star := PackedVector2Array()
	for i in range(10):
		var r := 39.0 if i % 2 == 0 else 16.5
		star.append(Vector2.from_angle(-PI / 2.0 + float(i) * PI / 5.0) * r)
	dial.draw_colored_polygon(star, Color("fff1a2"))
	dial.draw_polyline(star + PackedVector2Array([star[0]]), Color("ffb839"), 3.0, true)

func _draw_pointer() -> void:
	var top := -RADIUS - 60.0
	var outside := PackedVector2Array([Vector2(-34, top), Vector2(34, top), Vector2(28, -RADIUS - 5), Vector2(45, -RADIUS - 5), Vector2(0, -RADIUS + 38), Vector2(-45, -RADIUS - 5), Vector2(-28, -RADIUS - 5)])
	pointer.draw_colored_polygon(outside, Color("682b09"))
	var gold := PackedVector2Array([Vector2(-27, top + 6), Vector2(27, top + 6), Vector2(22, -RADIUS + 1), Vector2(35, -RADIUS + 1), Vector2(0, -RADIUS + 30), Vector2(-35, -RADIUS + 1), Vector2(-22, -RADIUS + 1)])
	pointer.draw_colored_polygon(gold, Color("ffd368"))
	var red := PackedVector2Array([Vector2(-20, top + 13), Vector2(20, top + 13), Vector2(16, -RADIUS + 8), Vector2(25, -RADIUS + 8), Vector2(0, -RADIUS + 22), Vector2(-25, -RADIUS + 8), Vector2(-16, -RADIUS + 8)])
	pointer.draw_colored_polygon(red, Color("e63c3b"))

func _label(size: int, outline: int) -> Label:
	var l := Label.new()
	var fv := FontVariation.new()
	fv.base_font = FONT
	fv.variation_embolden = 0.7
	l.add_theme_font_override("font", fv)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", outline)
	l.add_theme_color_override("font_outline_color", Color("101218"))
	l.add_theme_color_override("font_color", Color.WHITE)
	return l

func _box(bg: Color, border: Color, radius: int, bw: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	return s
