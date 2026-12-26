extends Control
## One free daily spin. The chosen prize is saved before the animation so
## closing the overlay or stopping the app cannot lose or duplicate a reward.

signal closed

const FONT := preload("res://assets/fonts/Baloo2.ttf")
const CASH_ICON := preload("res://assets/ui/cash.png")
const GEM_ICON := preload("res://assets/ui/gem.png")
const SPIN_SOUND := preload("res://assets/audio/wheel_spin.mp3")
const SEG_COLORS := [
	Color("c64b56"), Color("327eb5"), Color("dc9133"), Color("784bb2"),
	Color("479b65"), Color("279ba6"), Color("bf8741"), Color("9853b9"),
]
const RADIUS := 232.0
# Matches the supplied 3.683-second recording without changing its pitch.
const SPIN_SECONDS := 3.68

var safe_center: CenterContainer
var dial: Control
var pointer: Control
var spin_btn: Button
var result_lbl: Label
var note_lbl: Label
var spin_audio: AudioStreamPlayer
var angle := -PI / 8.0 # Start in a segment centre, never on a boundary.
var spinning := false
var win_index := 0
var prize_gems := 0
var prize_cash := 0
var pending_prize: Dictionary = {}
var dial_font: FontVariation

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.08, 0.88)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	spin_audio = AudioStreamPlayer.new()
	spin_audio.name = "WheelSpinAudio"
	spin_audio.stream = SPIN_SOUND
	spin_audio.volume_db = -6.0
	add_child(spin_audio)
	dial_font = FontVariation.new()
	dial_font.base_font = FONT
	dial_font.variation_embolden = 0.8

	var safe := ScreenUtil.safe_rect(get_viewport())
	var center := CenterContainer.new()
	safe_center = center
	center.position = safe.position
	center.size = safe.size
	add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _box(Color("263846"), Color("e4ac4c"), 28, 5))
	center.add_child(panel)
	var m := MarginContainer.new()
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 20)
	m.add_theme_constant_override("margin_top", 15)
	m.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(m)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	m.add_child(box)

	var title := _label(40, 5)
	title.text = "LUCKY WHEEL"
	title.add_theme_color_override("font_color", Color("ffdc80"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var wheel_wrap := Control.new()
	wheel_wrap.name = "WheelArtwork"
	wheel_wrap.custom_minimum_size = Vector2.ONE * (RADIUS * 2.0 + 80.0)
	wheel_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(wheel_wrap)
	dial = Control.new()
	dial.position = wheel_wrap.custom_minimum_size * 0.5
	dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dial.draw.connect(_draw_dial)
	wheel_wrap.add_child(dial)
	pointer = Control.new()
	pointer.position = wheel_wrap.custom_minimum_size * 0.5
	pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pointer.draw.connect(_draw_pointer)
	wheel_wrap.add_child(pointer)

	result_lbl = _label(32, 5)
	result_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_lbl.custom_minimum_size = Vector2(0, 46)
	result_lbl.add_theme_color_override("font_color", Color("ffdc80"))
	box.add_child(result_lbl)

	spin_btn = Button.new()
	spin_btn.name = "SpinButton"
	spin_btn.text = "SPIN"
	spin_btn.custom_minimum_size = Vector2(300, 68)
	spin_btn.add_theme_stylebox_override("normal", _box(Color("ffcb56"), Color("70431d"), 16, 4))
	spin_btn.add_theme_stylebox_override("hover", _box(Color("ffe18a"), Color("70431d"), 16, 4))
	spin_btn.add_theme_stylebox_override("pressed", _box(Color("d99b36"), Color("70431d"), 16, 4))
	spin_btn.add_theme_stylebox_override("disabled", _box(Color("697780"), Color("303f49"), 16, 4))
	spin_btn.add_theme_font_override("font", FONT)
	spin_btn.add_theme_font_size_override("font_size", 32)
	spin_btn.add_theme_color_override("font_color", Color("26323a"))
	spin_btn.add_theme_color_override("font_disabled_color", Color("e8eceb"))
	spin_btn.pressed.connect(_spin)
	box.add_child(spin_btn)

	note_lbl = _label(22, 3)
	note_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_lbl.custom_minimum_size = Vector2(420, 44)
	box.add_child(note_lbl)

	var close := Button.new()
	close.name = "CloseWheelButton"
	close.text = "CLOSE"
	close.custom_minimum_size = Vector2(300, 56)
	close.add_theme_stylebox_override("normal", _box(Color("b64d52"), Color("612e34"), 14, 3))
	close.add_theme_stylebox_override("hover", _box(Color("d86666"), Color("612e34"), 14, 3))
	close.add_theme_stylebox_override("pressed", _box(Color("963b40"), Color("612e34"), 14, 3))
	close.add_theme_font_override("font", FONT)
	close.add_theme_font_size_override("font_size", 26)
	close.pressed.connect(_close)
	box.add_child(close)

	safe_center.minimum_size_changed.connect(func(): call_deferred("_fit"))
	get_viewport().size_changed.connect(_fit)
	ScreenUtil.watch(self, _fit)
	_fit()
	_refresh_state()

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
		note_lbl.text = "One free spin every day."
		result_lbl.text = ""
		pointer.visible = true
	else:
		spin_btn.disabled = true
		spin_btn.text = "COME BACK TOMORROW"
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
	spin_btn.text = "COME BACK TOMORROW"
	spin_btn.disabled = true
	note_lbl.text = "Prize added to your balance. New spin tomorrow!"

func _draw_dial() -> void:
	var n := GameState.WHEEL_PRIZES.size()
	var seg := TAU / float(n)
	# A layered physical rim and small rivets make the segments easier to read.
	dial.draw_circle(Vector2(0, 7), RADIUS + 25, Color("15232d"))
	dial.draw_circle(Vector2.ZERO, RADIUS + 24, Color("603f2d"))
	dial.draw_circle(Vector2.ZERO, RADIUS + 18, Color("f4c45e"))
	dial.draw_circle(Vector2.ZERO, RADIUS + 11, Color("b66d2f"))
	dial.draw_circle(Vector2.ZERO, RADIUS + 5, Color("27323e"))
	for i in range(n):
		var a0 := angle + i * seg - PI / 2.0
		var a1 := a0 + seg
		var pts := PackedVector2Array([Vector2.ZERO])
		for s in range(21):
			pts.append(Vector2.from_angle(a0 + (a1 - a0) * float(s) / 20.0) * RADIUS)
		dial.draw_colored_polygon(pts, SEG_COLORS[i % SEG_COLORS.size()])
		var inner := PackedVector2Array([Vector2.ZERO])
		for s in range(21):
			inner.append(Vector2.from_angle(a0 + (a1 - a0) * float(s) / 20.0) * (RADIUS - 34.0))
		dial.draw_colored_polygon(inner, Color(1, 1, 1, 0.08))
		dial.draw_line(Vector2.ZERO, Vector2.from_angle(a0) * RADIUS, Color("293440"), 4.0, true)
		var mid := a0 + seg * 0.5
		var p: Dictionary = GameState.WHEEL_PRIZES[i]
		var txt := str(int(p.amount))
		var fs := 30
		var width := dial_font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var text_pos := Vector2.from_angle(mid) * (RADIUS * 0.65)
		var text_rot := mid + PI / 2.0
		var wrapped := fposmod(text_rot, TAU)
		if wrapped > PI / 2.0 and wrapped < PI * 1.5:
			text_rot += PI
		dial.draw_set_transform(text_pos, text_rot, Vector2.ONE)
		dial.draw_string_outline(dial_font, Vector2(-width * 0.5, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color("1b2731"))
		dial.draw_string(dial_font, Vector2(-width * 0.5, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
		var icon: Texture2D = GEM_ICON if String(p.kind) == "gems" else CASH_ICON
		dial.draw_texture_rect(icon, Rect2(-17, 4, 34, 34), false)
		dial.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	for i in range(24):
		var rivet := Vector2.from_angle(float(i) * TAU / 24.0) * (RADIUS + 14.0)
		dial.draw_circle(rivet, 4.0, Color("fff0a9") if i % 2 == 0 else Color("73451f"))
	dial.draw_circle(Vector2.ZERO, 44, Color("27323e"))
	dial.draw_circle(Vector2.ZERO, 36, Color("f6c75e"))
	dial.draw_circle(Vector2.ZERO, 30, Color("d78b35"))
	var star := PackedVector2Array()
	for i in range(10):
		var r := 22.0 if i % 2 == 0 else 9.5
		star.append(Vector2.from_angle(-PI / 2.0 + float(i) * PI / 5.0) * r)
	dial.draw_colored_polygon(star, Color("fff0ad"))

func _draw_pointer() -> void:
	var top := -RADIUS - 36.0
	var tip := Vector2(0, -RADIUS + 13.0)
	var pts := PackedVector2Array([Vector2(-24, top), Vector2(24, top), Vector2(19, -RADIUS - 8), tip, Vector2(-19, -RADIUS - 8)])
	pointer.draw_colored_polygon(pts, Color("26323e"))
	var inner := PackedVector2Array([Vector2(-17, top + 6), Vector2(17, top + 6), Vector2(13, -RADIUS - 10), Vector2(0, -RADIUS + 3), Vector2(-13, -RADIUS - 10)])
	pointer.draw_colored_polygon(inner, Color("e95958"))
	pointer.draw_polyline(inner + PackedVector2Array([inner[0]]), Color("f6c75e"), 3.0, true)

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
