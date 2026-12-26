extends Control
## Mission result overlay. Pure presentation: rewards and progress have already
## been committed by GameState before this node is constructed.
const FONT := preload("res://assets/fonts/Baloo2.ttf")
const CASH := preload("res://assets/ui/cash.png")
const GEM := preload("res://assets/ui/gem.png")
const RewardCollection := preload("res://scripts/ui/reward_collection.gd")
const Choice := preload("res://scripts/game/ten_character_selection.gd")
const CARD_SIZE := Vector2(560, 770)

# A restrained, vector-drawn tactical frame uses the same warehouse palette
# as the live HUD and home, without baking any reward text into an image.
class TacticalFrame extends Control:
	var accent := Color.WHITE
	func _draw() -> void:
		var ink := Color(accent.r, accent.g, accent.b, 0.10)
		for i in range(7):
			var x := 24.0 + float(i) * 73.0
			draw_line(Vector2(x, 14), Vector2(x + 26, 14), ink, 3.0)
			draw_line(Vector2(x, 749), Vector2(x + 26, 749), ink, 3.0)
		draw_line(Vector2(18, 145), Vector2(18, 314), ink, 2.0)
		draw_line(Vector2(542, 145), Vector2(542, 314), ink, 2.0)
		for pt in [Vector2(17, 17), Vector2(543, 17), Vector2(17, 752), Vector2(543, 752)]:
			draw_circle(pt, 4.0, Color("10211f"))
			draw_circle(pt, 2.0, Color(accent.r, accent.g, accent.b, 0.65))

class Halo extends Control:
	var accent := Color.WHITE
	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c, 105, Color(accent.r, accent.g, accent.b, 0.07))
		draw_circle(c, 91, Color("162927"))
		draw_arc(c, 94, 0.0, TAU, 96, Color(accent.r, accent.g, accent.b, 0.95), 4.0, true)
		draw_arc(c, 105, 0.35, PI - 0.35, 48, Color(accent.r, accent.g, accent.b, 0.28), 2.0, true)
		draw_arc(c, 105, PI + 0.35, TAU - 0.35, 48, Color(accent.r, accent.g, accent.b, 0.28), 2.0, true)
		draw_line(Vector2(0, c.y), Vector2(21, c.y), Color(accent.r, accent.g, accent.b, 0.55), 2.0, true)
		draw_line(Vector2(size.x - 21, c.y), Vector2(size.x, c.y), Color(accent.r, accent.g, accent.b, 0.55), 2.0, true)

class Stars extends Control:
	var earned := 3
	func _draw() -> void:
		for i in range(3):
			var points := PackedVector2Array()
			var center := Vector2(32 + i * 64, 28)
			for tip in range(10):
				var r := 23.0 if tip % 2 == 0 else 10.0
				var a := -PI * 0.5 + float(tip) * PI / 5.0
				points.append(center + Vector2(cos(a), sin(a)) * r)
			var fill := Color("ffd65b") if i < earned else Color("36424b")
			var stroke := Color("fff0a2") if i < earned else Color("72808b")
			draw_colored_polygon(points, fill)
			var border := points.duplicate(); border.append(points[0])
			draw_polyline(border, stroke, 2.5, true)

var safe_center: CenterContainer
var reward_source: Control
var cash_reward_label: Label
var diamond_reward_label: Label
var cash_balance_label: Label
var diamond_balance_label: Label
var cash_reward_icon: Control
var diamond_reward_icon: Control
var _reward_started := false
var _reward_progress := 0.0
var _cash_total := 0
var _diamond_total := 0
var title_label: Label
var primary_action: Button
var secondary_action: Button
var result_data := {}
var _action_taken := false

func _activate(callback: Callable) -> void:
	# A second tap while a scene change is pending must not start it twice.
	if _action_taken: return
	_action_taken = true
	if is_instance_valid(primary_action): primary_action.disabled = true
	if is_instance_valid(secondary_action): secondary_action.disabled = true
	if callback.is_valid(): callback.call()

func _style(bg: Color, border: Color, radius: int, width: int = 2, shadow: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	if shadow > 0:
		s.shadow_color = Color(0, 0, 0, 0.48)
		s.shadow_size = shadow
		s.shadow_offset = Vector2(0, 7)
	return s

func _label(parent: Control, node_name: String, text: String, at: Vector2, extent: Vector2, font_size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.name = node_name
	l.text = text
	l.position = at
	l.size = extent
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font := FontVariation.new()
	font.base_font = FONT
	font.variation_embolden = 1.0
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l

func _icon(parent: Control, node_name: String, texture: Texture2D, at: Vector2, extent: Vector2) -> TextureRect:
	var icon := TextureRect.new()
	icon.name = node_name
	# Set the expand mode before assigning a large portrait; otherwise its
	# native minimum size prevents it shrinking into the result medallion.
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = texture
	icon.position = at
	icon.size = extent
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	return icon

func _button(parent: Control, node_name: String, text: String, callback: Callable, at: Vector2, accent: Color, primary: bool) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.position = at
	button.size = Vector2(468, 74)
	button.custom_minimum_size = Vector2(468, 74)
	button.focus_mode = Control.FOCUS_ALL
	var font := FontVariation.new()
	font.base_font = FONT
	font.variation_embolden = 1.1
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", 29)
	var bg := accent if primary else Color("202e38")
	var border := accent.lightened(0.20) if primary else Color("6b7e86")
	button.add_theme_stylebox_override("normal", _style(bg, border, 15, 3, 3))
	button.add_theme_stylebox_override("hover", _style(bg.lightened(0.12), border.lightened(0.10), 15, 3, 3))
	button.add_theme_stylebox_override("pressed", _style(bg.darkened(0.16), border, 15, 3, 0))
	button.add_theme_stylebox_override("focus", _style(Color(0,0,0,0), Color("ffffff"), 15, 3))
	button.add_theme_color_override("font_color", Color("10221c") if primary and accent.g > accent.r else Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color("10221c") if primary and accent.g > accent.r else Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.pressed.connect(func(): _activate(callback))
	parent.add_child(button)
	return button

func setup(data: Dictionary, actions: Array) -> void:
	result_data = data.duplicate(true)
	var won := bool(data.get("won", false))
	var bonus := bool(data.get("bonus", false))
	var accent := Color("6ddf88") if won else Color("f27570")
	var accent_bright := Color("a8f3a5") if won else Color("ffb0a6")
	name = "VictoryScreen" if won else "DefeatScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.name = "ResultBackdrop"
	dim.color = Color(0.015, 0.035, 0.035, 0.88)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	safe_center = CenterContainer.new()
	safe_center.name = "ResultSafeArea"
	add_child(safe_center)
	var card := Panel.new()
	card.name = "ResultCard"
	card.custom_minimum_size = CARD_SIZE
	card.size = CARD_SIZE
	card.clip_contents = true
	card.add_theme_stylebox_override("panel", _style(Color("203433"), Color("557765") if won else Color("7b4e4a"), 26, 4, 12))
	safe_center.add_child(card)
	var tactical_frame := TacticalFrame.new()
	tactical_frame.name = "TacticalFrame"
	tactical_frame.accent = accent
	tactical_frame.size = CARD_SIZE
	tactical_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(tactical_frame)
	var top_line := ColorRect.new()
	top_line.name = "AccentLine"
	top_line.position = Vector2(30, 19); top_line.size = Vector2(500, 5)
	top_line.color = accent
	top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(top_line)

	var stage := "BONUS LEVEL %d" % int(data.get("level", 1)) if bonus else "LEVEL %02d" % int(data.get("level", 1))
	_label(card, "ResultLevel", stage, Vector2(30, 29), Vector2(500, 31), 20, Color("a4bac4"))
	var title := "BONUS COMPLETE" if won and bonus else ("MISSION COMPLETE" if won else "MISSION FAILED")
	title_label = _label(card, "ResultTitle", title, Vector2(25, 57), Vector2(510, 63), 42, accent_bright)
	_label(card, "ResultSubtitle", "OBJECTIVE SECURED" if won else "YOU WERE DEFEATED", Vector2(30, 116), Vector2(500, 29), 18, Color("c5d3d7"))

	var halo := Halo.new()
	halo.name = "CharacterHalo"
	halo.accent = accent
	halo.position = Vector2(170, 150); halo.size = Vector2(220, 220)
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(halo)
	var portrait := _icon(card, "SelectedCharacter", Choice.portrait(str(data.get("look", "standard"))), Vector2(192, 170), Vector2(176, 176))
	if not won: portrait.modulate = Color(0.72, 0.66, 0.69)

	if won and not bonus:
		_label(card, "PerformanceLabel", "PERFORMANCE", Vector2(40, 365), Vector2(480, 25), 16, Color("a9c0c5"))
		var stars := Stars.new()
		stars.name = "EarnedStars"
		stars.earned = clampi(int(data.get("stars", 0)), 0, 3)
		stars.position = Vector2(184, 386); stars.size = Vector2(192, 56)
		stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(stars)
	elif won:
		_label(card, "BonusStatus", "BONUS MISSION CLEARED", Vector2(35, 376), Vector2(490, 51), 25, Color("ffe49b"))
	else:
		_label(card, "EliminationsLabel", "ENEMIES DEFEATED", Vector2(40, 365), Vector2(480, 25), 16, Color("a9c0c5"))
		_label(card, "EliminationsValue", "%d / %d" % [int(data.get("kills", 0)), int(data.get("total", 0))], Vector2(40, 390), Vector2(480, 49), 36, Color.WHITE)

	var info := Panel.new()
	info.name = "ResultInfo"
	info.position = Vector2(35, 448); info.size = Vector2(490, 91)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_theme_stylebox_override("panel", _style(Color("142624"), Color("4b6b5c"), 15, 2))
	card.add_child(info)
	if won and not bool(data.get("already_claimed", false)):
		cash_reward_icon = _icon(info, "CashIcon", CASH, Vector2(15, 21), Vector2(48, 48))
		diamond_reward_icon = _icon(info, "DiamondIcon", GEM, Vector2(255, 21), Vector2(48, 48))
		_label(info, "CashCaption", "CASH", Vector2(70, 3), Vector2(160, 23), 15, Color("9eafb4"), HORIZONTAL_ALIGNMENT_LEFT)
		cash_reward_label = _label(info, "CashAmount", "+0", Vector2(70, 23), Vector2(160, 33), 27, Color("b4f1a3"), HORIZONTAL_ALIGNMENT_LEFT)
		cash_balance_label = _label(info, "CashBalance", "", Vector2(70, 57), Vector2(160, 24), 16, Color("cbded6"), HORIZONTAL_ALIGNMENT_LEFT)
		_label(info, "GemCaption", "DIAMONDS", Vector2(310, 3), Vector2(164, 23), 15, Color("9eafb4"), HORIZONTAL_ALIGNMENT_LEFT)
		diamond_reward_label = _label(info, "GemAmount", "+0", Vector2(310, 23), Vector2(164, 33), 27, Color("9feafa"), HORIZONTAL_ALIGNMENT_LEFT)
		diamond_balance_label = _label(info, "GemBalance", "", Vector2(310, 57), Vector2(164, 24), 16, Color("cbded6"), HORIZONTAL_ALIGNMENT_LEFT)
		_cash_total = maxi(0, int(data.get("cash_balance", data.get("cash", 0))))
		_diamond_total = maxi(0, int(data.get("diamond_balance", data.get("diamonds", 0))))
		_render_reward_progress(0.0)
		reward_source = portrait
	elif won:
		_label(info, "AlreadyClaimed", "REWARD ALREADY CLAIMED", Vector2(16, 15), Vector2(458, 61), 23, Color("ffe3a1"))
	else:
		_label(info, "RetryTip", "Use cover and grass. Strike from behind.", Vector2(18, 15), Vector2(454, 61), 21, Color("d9e1e1"))

	if actions.size() > 0:
		primary_action = _button(card, "PrimaryAction", str(actions[0][0]), actions[0][1], Vector2(46, 562), accent, true)
	if actions.size() > 1:
		secondary_action = _button(card, "SecondaryAction", str(actions[1][0]), actions[1][1], Vector2(46, 650), accent, false)
	_label(card, "ResultFooter", "PROGRESS SAVED" if won else "REGROUP AND TRY AGAIN", Vector2(40, 730), Vector2(480, 25), 15, Color("8ca3aa"))

func _balance_text(label: Label, amount: int) -> void:
	if not is_instance_valid(label): return
	label.text = "TOTAL %d" % maxi(0, amount)
	var font := label.get_theme_font("font")
	var font_size := 16
	while font_size > 9 and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > label.size.x:
		font_size -= 1
	label.add_theme_font_size_override("font_size", font_size)

func _render_reward_progress(progress: float) -> void:
	_reward_progress = clampf(progress, 0.0, 1.0)
	var cash := maxi(0, int(result_data.get("cash", 0)))
	var diamonds := maxi(0, int(result_data.get("diamonds", 0)))
	var gained_cash := int(round(float(cash) * _reward_progress))
	var gained_diamonds := int(round(float(diamonds) * _reward_progress))
	if is_instance_valid(cash_reward_label): cash_reward_label.text = "+%d" % gained_cash
	if is_instance_valid(diamond_reward_label): diamond_reward_label.text = "+%d" % gained_diamonds
	_balance_text(cash_balance_label, maxi(0, _cash_total - cash) + gained_cash)
	_balance_text(diamond_balance_label, maxi(0, _diamond_total - diamonds) + gained_diamonds)

func update_wallet_totals(cash: int, diamonds: int) -> void:
	# Late saved ad credits or locker prizes can arrive after the win; they
	# update the visible total but never restart the reward or credit it again.
	_cash_total = maxi(0, cash)
	_diamond_total = maxi(0, diamonds)
	_render_reward_progress(_reward_progress)

func begin_reward_presentation(layer: Control) -> void:
	# The data and balances were saved before this screen was built. This is
	# display-only and can never add currency, even if invoked repeatedly.
	if _reward_started or not is_instance_valid(cash_reward_label) or not is_instance_valid(diamond_reward_label): return
	_reward_started = true
	var cash := maxi(0, int(result_data.get("cash", 0)))
	var diamonds := maxi(0, int(result_data.get("diamonds", 0)))
	if cash > 0:
		RewardCollection.show_reward(layer, reward_source, cash_reward_icon, cash)
	if diamonds > 0:
		RewardCollection.show_diamond_reward(layer, reward_source, diamond_reward_icon, diamonds, cash <= 0)
	if cash <= 0 and diamonds <= 0:
		_render_reward_progress(1.0)
		return
	var tween := create_tween()
	tween.tween_method(_render_reward_progress, 0.0, 1.0, 1.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
