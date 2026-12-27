extends Control
## Mission-result artwork follows the player's supplied references. The shell
## is decorative only: selected portraits, player statistics, balances and
## button labels/actions are live controls. GameState commits all progress and
## currency before this display is constructed; this screen never pays rewards.
const FONT := preload("res://assets/fonts/LilitaOne-Regular.ttf")
const WIN_SHELL := preload("res://assets/ui/shop_settings9/win_shell_no_banner.png")
const LOSS_SHELL := preload("res://assets/ui/shop_settings9/loss_shell_no_banner.png")
const RESULT_HALO := preload("res://scripts/ui/result_halo9.gdshader")
const PORTRAIT_MASK := preload("res://scripts/ui/result_portrait_mask9.gdshader")
const PERFORMANCE_CAPTION := preload("res://assets/ui/shop_settings9/performance_caption.png")
const ENEMIES_CAPTION := preload("res://assets/ui/shop_settings9/enemies_caption.png")
const STAR_ON := preload("res://assets/ui/result_reference8/star_on.png")
const STAR_OFF := preload("res://assets/ui/result_reference8/star_off.png")
const HOME_ICON := preload("res://assets/ui/result_reference8/home_icon.png")
const BONUS_TITLE_PATCH := preload("res://assets/ui/result_reference8/bonus_title_patch.png")
const BONUS_PERFORMANCE_PATCH := preload("res://assets/ui/result_reference8/bonus_performance_patch.png")
const RewardCollection := preload("res://scripts/ui/reward_collection.gd")
const Choice := preload("res://scripts/game/ten_character_selection.gd")
# Coordinates remain in the original reference space. The removed banners
# are trimmed away, and the remaining blue panels get a clean reconstructed
# top rim so they can use the available safe area without a huge empty gap.
const ORIGINAL_CARD_HEIGHT := 1465.0
const CARD_WIDTH := 896.0
const REFERENCE_LEFT := 64.0
var _card_top := 348.0

class Stars extends Control:
	var earned := 3
	var star_on: Texture2D
	var star_off: Texture2D
	func _draw() -> void:
		for i in range(3):
			var texture := star_on if i < earned else star_off
			if texture != null:
				draw_texture_rect(texture, Rect2(float(i) * 110.0, 0, 106, 90), false)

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

func _style(bg: Color, border: Color, radius: int, width: int = 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	return s

# Positions below use the original reference pixels. The transparent margin at
# the left was cropped, so this keeps the dimensions easy to review.
func _at(x: float, y: float) -> Vector2:
	return Vector2(x - REFERENCE_LEFT, y - _card_top)

func _font() -> FontVariation:
	var font := FontVariation.new()
	font.base_font = FONT
	font.variation_embolden = 0.15
	return font

func _fit_label(label: Label, max_size: int, min_size: int = 12) -> void:
	var size := max_size
	var font := label.get_theme_font("font")
	var outline := label.get_theme_constant("outline_size")
	while size > min_size and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + float(outline * 2) > label.size.x:
		size -= 1
	label.add_theme_font_size_override("font_size", size)

func _label(parent: Control, node_name: String, text: String, at: Vector2, extent: Vector2, font_size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, outline: int = 4, outline_color: Color = Color("061d36")) -> Label:
	var l := Label.new()
	l.name = node_name
	l.text = text
	l.position = at
	l.size = extent
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", _font())
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", outline_color)
	l.add_theme_constant_override("outline_size", outline)
	parent.add_child(l)
	_fit_label(l, font_size)
	return l

func _icon(parent: Control, node_name: String, texture: Texture2D, at: Vector2, extent: Vector2) -> TextureRect:
	var icon := TextureRect.new()
	icon.name = node_name
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = texture
	icon.position = at
	icon.size = extent
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	return icon

func _anchor(parent: Control, node_name: String, at: Vector2, extent: Vector2) -> Control:
	# The currency picture is already part of the fixed reference art. This
	# transparent control is the destination for the existing reward flights.
	var control := Control.new()
	control.name = node_name
	control.position = at
	control.size = extent
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(control)
	return control

func _button(parent: Control, node_name: String, text: String, callback: Callable, at: Vector2, extent: Vector2, won: bool, primary: bool) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.position = at
	button.size = extent
	button.custom_minimum_size = extent
	button.focus_mode = Control.FOCUS_ALL
	button.clip_text = true
	button.add_theme_font_override("font", _font())
	var font_size := 77
	var is_home := text.to_lower() == "home"
	var icon_width := 139.0 if is_home else 0.0
	var font: Font = button.get_theme_font("font")
	while font_size > 27 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + icon_width + 40.0 > extent.x:
		font_size -= 1
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_constant_override("outline_size", 8)
	button.add_theme_color_override("font_outline_color", Color(0,0,0,0) if is_home else (Color("102610") if won and primary else (Color("2b060a") if primary else Color("061633"))))
	for property in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		button.add_theme_color_override(property, Color(1,1,1,0) if is_home else Color.WHITE)
	if is_home:
		# Godot's native icon_alignment positions an icon at the far left of
		# a wide button. Group the real Home icon with its live label instead,
		# while retaining button.text for the action and accessibility.
		var text_width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 20.0
		var group_width := 115.0 + 22.0 + text_width
		var left := (extent.x - group_width) * 0.5
		_icon(button, "HomeActionIcon", HOME_ICON, Vector2(left, (extent.y - 100.0) * 0.5), Vector2(115, 100))
		_label(button, "HomeActionLabel", text, Vector2(left + 137.0, 0), Vector2(text_width, extent.y), font_size, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 8, Color("061633"))
	# The glossy button artwork remains visible under the actual live Button.
	# Hover/pressed/focus receive a translucent feedback overlay, not a second
	# fake button or a baked-in action label.
	button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover", _style(Color(1,1,1,0.09), Color(1,1,1,0), 42, 0))
	button.add_theme_stylebox_override("pressed", _style(Color(0,0,0,0.20), Color(0,0,0,0), 42, 0))
	button.add_theme_stylebox_override("focus", _style(Color(0,0,0,0), Color(1,1,1,0.85), 42, 4))
	button.pressed.connect(func(): _activate(callback))
	parent.add_child(button)
	return button

func setup(data: Dictionary, actions: Array) -> void:
	result_data = data.duplicate(true)
	var won := bool(data.get("won", false))
	var bonus := bool(data.get("bonus", false))
	_card_top = 348.0 if won else 381.0
	var card_size := Vector2(CARD_WIDTH, ORIGINAL_CARD_HEIGHT - _card_top)
	name = "VictoryScreen" if won else "DefeatScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.name = "ResultBackdrop"
	dim.color = Color(0.01, 0.02, 0.035, 0.88)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	safe_center = CenterContainer.new()
	safe_center.name = "ResultSafeArea"
	add_child(safe_center)
	var card := Control.new()
	card.name = "ResultCard"
	card.custom_minimum_size = card_size
	card.size = card_size
	card.clip_contents = true
	safe_center.add_child(card)
	var shell := _icon(card, "ReferenceResultArtwork", WIN_SHELL if won else LOSS_SHELL, Vector2.ZERO, card_size)
	shell.tooltip_text = "Victory" if won else "Mission failed"

	var level := int(data.get("level", 1))
	var stage := "BONUS LEVEL %d" % level if bonus else "LEVEL %02d" % level
	var level_y := 376.0 if won else 409.0
	_label(card, "ResultLevel", stage, _at(409, level_y), Vector2(205, 44), 43, Color("b9efff") if won else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 6, Color("071b3a"))
	var title := "BONUS COMPLETE" if won and bonus else ("MISSION COMPLETE" if won else "MISSION FAILED")
	if won and bonus:
		_icon(card, "BonusTitleBackground", BONUS_TITLE_PATCH, _at(198, 422), Vector2(652, 80))
		_icon(card, "BonusPerformanceBackground", BONUS_PERFORMANCE_PATCH, _at(358, 853), Vector2(313, 109))
	title_label = _label(card, "ResultTitle", title, _at(205, 422 if won else 453), Vector2(616, 80), 69, Color("c8ff18") if won else Color("ff9995"), HORIZONTAL_ALIGNMENT_CENTER, 8, Color("102704") if won else Color("2a0610"))
	# Normal and loss titles are fixed decorative artwork from the reference;
	# the variable bonus title is a live label on a clean reference background.
	title_label.visible = won and bonus

	# A new antialiased circular medallion covers the old imperfect raster
	# cutout. The shader rotates rays and glints continuously without changing
	# any reward or gameplay state. The actual selected portrait is masked to
	# the circular interior, with the original aspect ratio preserved.
	var portrait_center := _at(512, 703 if won else 752)
	var halo := ColorRect.new()
	halo.name = "PortraitRotatingLights"
	halo.position = portrait_center - Vector2(244, 244)
	halo.size = Vector2(488, 488)
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var light_material := ShaderMaterial.new()
	light_material.shader = RESULT_HALO
	light_material.set_shader_parameter("light_color", Color("12e8ff") if won else Color("ff5f63"))
	light_material.set_shader_parameter("disk_color", Color("00274e") if won else Color("002d42"))
	light_material.set_shader_parameter("spin_speed", 0.65 if won else -0.65)
	halo.material = light_material
	card.add_child(halo)
	var portrait := _icon(card, "SelectedCharacter", Choice.portrait(str(data.get("look", "standard"))), portrait_center - Vector2(142, 142), Vector2(284, 284))
	portrait.stretch_mode = TextureRect.STRETCH_SCALE
	var portrait_material := ShaderMaterial.new()
	portrait_material.shader = PORTRAIT_MASK
	portrait.material = portrait_material
	if won and not bonus:
		_icon(card, "PerformanceCaption", PERFORMANCE_CAPTION, _at(409, 853), Vector2(210, 31))
		var stars := Stars.new()
		stars.name = "EarnedStars"
		stars.earned = clampi(int(data.get("stars", 0)), 0, 3)
		stars.star_on = STAR_ON
		stars.star_off = STAR_OFF
		stars.position = _at(350, 876)
		stars.size = Vector2(326, 90)
		stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(stars)
	elif won:
		_label(card, "BonusStatus", "BONUS MISSION CLEARED", _at(350, 877), Vector2(330, 72), 34, Color("ffe889"), HORIZONTAL_ALIGNMENT_CENTER, 5)
	else:
		_icon(card, "EnemiesCaption", ENEMIES_CAPTION, _at(378, 909), Vector2(274, 34))
		_label(card, "EliminationsValue", "%d / %d" % [int(data.get("kills", 0)), int(data.get("total", 0))], _at(400, 939), Vector2(230, 65), 67, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 7, Color("08142e"))

	if won:
		var info := Control.new()
		info.name = "ResultInfo"
		info.position = _at(172, 968)
		info.size = Vector2(680, 141)
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(info)
		if not bool(data.get("already_claimed", false)):
			cash_reward_icon = _anchor(info, "CashIcon", Vector2(18, 27), Vector2(94, 87))
			diamond_reward_icon = _anchor(info, "DiamondIcon", Vector2(366, 27), Vector2(94, 87))
			cash_reward_label = _label(info, "CashAmount", "+0", Vector2(128, 43), Vector2(186, 56), 52, Color("8eff24"), HORIZONTAL_ALIGNMENT_LEFT, 3, Color("0c3009"))
			cash_balance_label = _label(info, "CashBalance", "", Vector2(128, 99), Vector2(186, 29), 27, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 3)
			diamond_reward_label = _label(info, "GemAmount", "+0", Vector2(476, 43), Vector2(180, 56), 52, Color("52ecff"), HORIZONTAL_ALIGNMENT_LEFT, 3)
			diamond_balance_label = _label(info, "GemBalance", "", Vector2(476, 99), Vector2(180, 29), 27, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 3)
			_cash_total = maxi(0, int(data.get("cash_balance", data.get("cash", 0))))
			_diamond_total = maxi(0, int(data.get("diamond_balance", data.get("diamonds", 0))))
			_render_reward_progress(0.0)
			reward_source = portrait
		else:
			var claimed := Panel.new()
			claimed.name = "ClaimedRewardBackground"
			claimed.position = Vector2(5, 5); claimed.size = Vector2(670, 131)
			claimed.mouse_filter = Control.MOUSE_FILTER_IGNORE
			claimed.add_theme_stylebox_override("panel", _style(Color("001f41"), Color("08cfff"), 25, 3))
			info.add_child(claimed)
			_label(claimed, "AlreadyClaimed", "REWARD ALREADY CLAIMED", Vector2(14, 23), Vector2(642, 80), 39, Color("ffe8a0"), HORIZONTAL_ALIGNMENT_CENTER, 4)

	if actions.size() > 0:
		var y := 1124.0 if won else 1135.0
		primary_action = _button(card, "PrimaryAction", str(actions[0][0]), actions[0][1], _at(169 if won else 156, y), Vector2(686 if won else 712, 122), won, true)
	if actions.size() > 1:
		var y := 1259.0 if won else 1268.0
		secondary_action = _button(card, "SecondaryAction", str(actions[1][0]), actions[1][1], _at(169 if won else 156, y), Vector2(686 if won else 712, 122), won, false)

func _balance_text(label: Label, amount: int) -> void:
	if not is_instance_valid(label): return
	label.text = "TOTAL %d" % maxi(0, amount)
	_fit_label(label, 27)

func _render_reward_progress(progress: float) -> void:
	_reward_progress = clampf(progress, 0.0, 1.0)
	var cash := maxi(0, int(result_data.get("cash", 0)))
	var diamonds := maxi(0, int(result_data.get("diamonds", 0)))
	var gained_cash := int(round(float(cash) * _reward_progress))
	var gained_diamonds := int(round(float(diamonds) * _reward_progress))
	if is_instance_valid(cash_reward_label):
		cash_reward_label.text = "+%d" % gained_cash
		_fit_label(cash_reward_label, 52)
	if is_instance_valid(diamond_reward_label):
		diamond_reward_label.text = "+%d" % gained_diamonds
		_fit_label(diamond_reward_label, 52)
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
