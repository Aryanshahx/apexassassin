extends Control
## Responsive portrait results. Values and actions are live; decoration never
## credits currency. Every animation and the revive clock use unscaled time.
signal victory_finished
signal revive_requested(attempt: int, paid: bool)
signal home_requested

const ActionSkin := preload("res://scripts/ui/action_skin.gd")
const DESIGN := Vector2(720, 1280)
const FONT := preload("res://assets/fonts/LilitaOne-Regular.ttf")
const BG := preload("res://assets/ui/reference_selection4/blue_skull_background.png")
const RIBBON_WIN := preload("res://assets/ui/outcome15/ribbon_green.svg")
const RIBBON_LOSS := preload("res://assets/ui/outcome15/ribbon_red.svg")
const GREEN_BUTTON := Color("17c677")
const GOLD_BUTTON := Color("ffca38")
const BLUE_BUTTON := Color("167edf")
const CASH := preload("res://assets/ui/shop_settings9/cash_foreground.png")
const DIAMOND := preload("res://assets/ui/shop_settings9/diamond_foreground.png")
const KEY := preload("res://assets/ui/v72/key.png")
const TARGET := preload("res://assets/ui/target.png")
const PLAY := preload("res://assets/ui/shop/shop_play.svg")
const RAYS := preload("res://scripts/ui/outcome_rays15.gdshader")
const SILHOUETTE := preload("res://scripts/ui/outcome_silhouette15.gdshader")
const MULTIPLIERS := [2, 4, 6, 4, 2]
const SECTION_COLORS := [Color("ff7800"), Color("ffc600"), Color("37e600"), Color("ffc600"), Color("ff7800")]

class Confetti extends Control:
	var pieces: Array[Dictionary] = []
	var alive := false
	var age := 0.0
	func start() -> void:
		if pieces.is_empty():
			var rng := RandomNumberGenerator.new()
			rng.seed = 15029
			for i in range(28):
				pieces.append({"x": rng.randf_range(15.0, 705.0), "y": rng.randf_range(-180.0, 80.0),
					"speed": rng.randf_range(220.0, 460.0), "drift": rng.randf_range(-38.0, 38.0),
					"rot": rng.randf_range(-PI, PI), "spin": rng.randf_range(-4.0, 4.0),
					"color": [Color("ffd930"), Color("52f876"), Color("5beaff"), Color("ff719b")][i % 4]})
		age = 0.0
		alive = true
		visible = true
	func advance(dt: float) -> void:
		if not alive: return
		age += dt
		for part in pieces:
			part.x = float(part.x) + float(part.drift) * dt
			part.y = float(part.y) + float(part.speed) * dt
			part.rot = float(part.rot) + float(part.spin) * dt
		if age >= 2.0:
			alive = false
			visible = false
		queue_redraw()
	func _draw() -> void:
		if not alive: return
		for part in pieces:
			draw_set_transform(Vector2(float(part.x), float(part.y)), float(part.rot))
			draw_rect(Rect2(-4, -7, 8, 14), part.color)
		draw_set_transform(Vector2.ZERO)

class Pointer extends Control:
	func _draw() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(0, 32), Vector2(19, 1), Vector2(38, 32)]), Color("061632"))
		draw_colored_polygon(PackedVector2Array([Vector2(7, 28), Vector2(19, 7), Vector2(31, 28)]), Color.WHITE)

class Sparkles extends Control:
	var tick := 0.0
	func advance(dt: float) -> void:
		tick += dt
		queue_redraw()
	func _draw() -> void:
		for i in range(3):
			var centers := [Vector2(18, 30), Vector2(290, 95), Vector2(250, 198)]
			var c: Vector2 = centers[i]
			var r := 8.0 + 3.0 * sin(tick * 3.0 + float(i) * 2.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 1.7), c + Vector2(r * 0.35, -r * 0.35),
				c + Vector2(r, 0), c + Vector2(r * 0.35, r * 0.35), c + Vector2(0, r * 1.7),
				c + Vector2(-r * 0.35, r * 0.35), c + Vector2(-r, 0), c + Vector2(-r * 0.35, -r * 0.35)]), Color(1, 1, 1, 0.90))

class Shine extends Control:
	var phase := 0.0
	func advance(dt: float) -> void:
		phase = fposmod(phase + dt * 0.32, 1.0)
		queue_redraw()
	func _draw() -> void:
		var x := lerpf(-size.y * 1.5, size.x + size.y, phase)
		draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 21, 0),
			Vector2(x - size.y * 0.4 + 21, size.y), Vector2(x - size.y * 0.4, size.y)]), Color(1, 1, 1, 0.11))

class CountdownRing extends Control:
	var fraction := 1.0
	var number := 10
	var pulse := 0.0
	func ring_color() -> Color:
		if number >= 6: return Color("62fa00")
		if number >= 4: return Color("ffd600")
		if number >= 2: return Color("ff9200")
		return Color("ff2735")
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 7.0
		var warning := 0.12 + 0.14 * (0.5 + 0.5 * sin(pulse * 7.0)) if number <= 3 else 0.0
		draw_circle(c, r + 6.0, Color(0.1, 0.86, 1.0, 0.22 + warning))
		draw_circle(c, r, Color("06152f"))
		draw_circle(c, r - 7.0, Color("12c9f4"))
		draw_circle(c, r - 15.0, Color("00174c"))
		draw_circle(c, r - 58.0, Color("001237"))
		if fraction > 0.0001:
			draw_arc(c, r - 37.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(fraction, 0.0, 1.0), 96, Color("06152f"), 43.0, true)
			draw_arc(c, r - 37.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(fraction, 0.0, 1.0), 96, ring_color(), 32.0, true)
			var start := c + Vector2.from_angle(-PI / 2.0) * (r - 37.0)
			var finish := c + Vector2.from_angle(-PI / 2.0 + TAU * clampf(fraction, 0.0, 1.0)) * (r - 37.0)
			draw_circle(start, 16.0, ring_color())
			draw_circle(finish, 16.0, ring_color())

var mode := "win"
var data := {}
var ads: Node
var stage: Control
var safe_center: Control
var backdrop: TextureRect
var banner: Control
var target_panel: Control
var target_icon: Control
var target_text: Label
var cash_wallet: Control
var cash_value: Label
var diamond_value: Label
var key_value: Label
var primary_action: Button
var secondary_action: Button
var no_thanks: Button
var status: Label
var cash_bundle: TextureRect
var ad_cash_icon: TextureRect
var cash_amount: Label
var key_icons: Array[TextureRect] = []
var rays: Array[ColorRect] = []
var sparkles: Sparkles
var confetti: Confetti
var bar: Control
var sections: Array[Panel] = []
var pointer: Pointer
var ring: CountdownRing
var ring_number: Label
var revive_title: Label
var shines: Array[Shine] = []
var cash_pool: Array[Dictionary] = []
var phase := "intro"
var remaining := 10.0
var last_second := 10
var pointer_fraction := 0.0
var selected_multiplier := 2
var locked_multiplier := 0
var _pointer_phase := 0.0
var _last_section := -1
var _clock := 0.0
var _intro_clock := -1.0
var _last_ticks := 0
var _app_focused := true
var _app_paused := false
var _victory_saved := false
var _revive_paid := false
var _revive_allowed := true
var _cash_flight_time := -1.0
var _wallet_from := 0
var _wallet_to := 0
var _wallet_bounced := false
var _resume_started := false
var _closed := false

func setup_victory(result: Dictionary, ads_source: Node = null) -> void:
	mode = "win"
	data = result.duplicate(true)
	ads = ads_source

func setup_failure(result: Dictionary, allow_revive: bool, ads_source: Node = null) -> void:
	mode = "loss"
	data = result.duplicate(true)
	_revive_allowed = allow_revive
	ads = ads_source

func _ready() -> void:
	name = "VictoryScreen" if mode == "win" else "DefeatScreen"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if ads == null: ads = Ads
	ads.outcome_reward_saved.connect(_on_ad_reward)
	ads.outcome_ad_closed.connect(_on_ad_closed)
	ads.outcome_save_failed.connect(_on_ad_save_failed)
	ads.changed.connect(_on_ads_changed)
	_build()
	get_viewport().size_changed.connect(_fit)
	ScreenUtil.watch(self, _fit)
	_fit()
	ads.prepare_outcome_ads15()
	_last_ticks = Time.get_ticks_msec()
	modulate.a = 0.0
	var fade := create_tween().set_ignore_time_scale(true)
	fade.tween_property(self, "modulate:a", 1.0, 0.35)
	fade.tween_callback(_start_intro)

func _panel(fill: Color, edge: Color, radius: int = 20, width: int = 4, shadow: int = 3) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	box.shadow_color = Color(0.0, 0.02, 0.10, 0.75)
	box.shadow_size = shadow
	box.shadow_offset = Vector2(0, 3)
	return box

func _label(parent: Control, node_name: String, text: String, pos: Vector2, extent: Vector2, font_size: int, outline := 5) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = text
	label.position = pos
	label.size = extent
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.clip_text = true
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", outline)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color("06132c"))
	label.add_theme_color_override("font_shadow_color", Color("06132c"))
	label.add_theme_constant_override("shadow_offset_y", 3)
	parent.add_child(label)
	return label

func _fit_text(label: Label, max_size: int, min_size: int = 15) -> void:
	var font_size := max_size
	while font_size > min_size and FONT.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 12.0 > label.size.x:
		font_size -= 1
	label.add_theme_font_size_override("font_size", font_size)

func _texture(parent: Control, node_name: String, texture: Texture2D, pos: Vector2, extent: Vector2) -> TextureRect:
	var node := TextureRect.new()
	node.name = node_name
	node.texture = texture
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.position = pos
	node.size = extent
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node

func _cropped(texture: Texture2D, area: Rect2) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = area
	return atlas

func _add_rays(pos: Vector2, extent: Vector2, opacity: float) -> void:
	var rect := ColorRect.new()
	rect.name = "RotatingRays"
	rect.position = pos
	rect.size = extent
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = RAYS
	mat.set_shader_parameter("ray_color", Color(0.12, 0.75, 1.0, opacity))
	rect.material = mat
	stage.add_child(rect)
	rays.append(rect)

func _wallet(name_: String, pos: Vector2, extent: Vector2, icon: Texture2D, value: String) -> Array:
	var box := Panel.new()
	box.name = name_
	# Keep totals above the intro ribbon, confetti and reward flights.
	box.z_index = 32
	box.position = pos
	box.size = extent
	box.pivot_offset = extent * 0.5
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", _panel(Color("0047a9"), Color("08cfff"), 20, 5, 4))
	stage.add_child(box)
	_texture(box, name_ + "Icon", icon, Vector2(3, 19), Vector2(60, 60))
	var label := _label(box, name_ + "Value", value, Vector2(66, 3), Vector2(extent.x - 118, extent.y - 6), 30, 4)
	_fit_text(label, 30, 13)
	# Decorative resource mark, not a shop/upgrade action on a result screen.
	var plus := Panel.new()
	plus.position = Vector2(extent.x - 46, 30)
	plus.size = Vector2(38, 38)
	plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plus.add_theme_stylebox_override("panel", _panel(Color("ffcc50"), Color("6c4319"), 10, 2, 1))
	box.add_child(plus)
	# A single flat cross avoids the offset font shadow on small symbols.
	plus.name = "ResourceMark"
	plus.draw.connect(func():
		var ink := Color("063878")
		plus.draw_rect(Rect2(9, 16, 20, 6), ink)
		plus.draw_rect(Rect2(16, 9, 6, 20), ink)
	)
	return [box, label]

func _button(parent: Control, node_name: String, text: String, pos: Vector2, extent: Vector2, fill: Color, callback: Callable, font_size: int) -> Button:
	# Pulse a parent independently of the real button's 94% press animation.
	var pulse_group := Control.new()
	pulse_group.name = node_name + "Pulse"
	pulse_group.size = DESIGN
	pulse_group.pivot_offset = pos + extent * 0.5
	pulse_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(pulse_group)
	var button := Button.new()
	button.name = node_name
	button.set_meta("outcome_pulse_group", pulse_group)
	button.text = text
	button.position = pos
	button.size = extent
	button.pivot_offset = extent * 0.5
	button.focus_mode = Control.FOCUS_ALL
	button.clip_contents = true
	button.clip_text = true
	button.set_meta("apex_press_scale", 0.94)
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_constant_override("outline_size", 4)
	button.add_theme_color_override("font_outline_color", Color("06132c"))
	for item in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		button.add_theme_color_override(item, Color.WHITE)
	ActionSkin.apply(button, fill)
	if fill == GOLD_BUTTON:
		button.add_theme_constant_override("outline_size", 0)
		for key in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_focus_color", "font_hover_pressed_color"]:
			button.add_theme_color_override(key, Color("412200"))
	button.pressed.connect(callback)
	pulse_group.add_child(button)
	return button

func _icon_margin(button: Button) -> void:
	for key in ["normal", "hover", "pressed", "disabled"]:
		var style := button.get_theme_stylebox(key) as StyleBoxFlat
		if style != null: style.content_margin_left = 85.0

func _shine(button: Button) -> void:
	var shine := Shine.new()
	shine.name = "ButtonShine"
	shine.size = button.size
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(shine)
	shines.append(shine)

# The 720 x 174 ribbon is fitted into a 704 x 160 banner. Its centreline
# rises about 15 design pixels at the middle of the 520-pixel writing area.
class RibbonTitle extends Control:
	var text: String
	var face: Font
	func _draw() -> void:
		var fs := 64
		var widths := PackedFloat32Array()
		var total := 0.0
		while fs >= 32:
			widths.clear()
			total = 0.0
			for letter in text:
				var advance := face.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				widths.append(advance)
				total += advance
			if total <= 505.0: break
			fs -= 1
		# Draw outlines first so adjacent strokes never cover the white fill.
		for outline in [true, false]:
			var cursor := -total * 0.5
			for i in text.length():
				var x := cursor + widths[i] * 0.5
				cursor += widths[i]
				if text[i] == " ": continue
				var y := 63.0 + 15.0 * x * x / (260.0 * 260.0)
				draw_set_transform(Vector2(size.x*0.5+x,y),atan(30.0*x/(260.0*260.0)))
				var base := Vector2(-widths[i]*0.5,fs*0.35)
				if outline:
					draw_string_outline(face,base,text[i],HORIZONTAL_ALIGNMENT_LEFT,-1,fs,6,Color("06132c"))
				else:
					draw_string(face,base,text[i],HORIZONTAL_ALIGNMENT_LEFT,-1,fs,Color.WHITE)
		draw_set_transform(Vector2.ZERO)

func _build() -> void:
	backdrop = TextureRect.new()
	backdrop.name = "BlueSkullBackground"
	backdrop.texture = BG
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	stage = Control.new()
	stage.name = "OutcomeSafeStage"
	stage.size = DESIGN
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	safe_center = stage
	_add_rays(Vector2(10, 78), Vector2(700, 465), 0.46)
	_add_rays(Vector2(25, 420), Vector2(670, 650), 0.56)
	var cash_icon := _cropped(CASH, Rect2(64, 59, 384, 325))
	var diamond_icon := _cropped(DIAMOND, Rect2(80, 80, 388, 318))
	# Use the same uncropped resource art, pill style and order as Home.
	var a := _wallet("CashWallet", Vector2(24, 20), Vector2(220, 98), preload("res://assets/ui/cash.png"), str(GameState.cash))
	cash_wallet = a[0]; cash_value = a[1]
	a = _wallet("DiamondWallet", Vector2(250, 20), Vector2(220, 98), preload("res://assets/ui/gem.png"), str(GameState.gems))
	diamond_value = a[1]
	a = _wallet("KeyWallet", Vector2(476, 20), Vector2(220, 98), KEY, str(GameState.displayed_key_count()))
	key_value = a[1]

	banner = Control.new()
	banner.name = "OutcomeBanner"
	banner.position = Vector2(8, 145)
	banner.size = Vector2(704, 160)
	banner.pivot_offset = banner.size * 0.5
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(banner)
	_texture(banner, "BannerArt", RIBBON_WIN if mode == "win" else RIBBON_LOSS, Vector2.ZERO, banner.size)
	var title := RibbonTitle.new()
	title.name = "ResultTitle"
	title.text = "LEVEL COMPLETED!" if mode == "win" else "LEVEL FAILED!"
	title.face = FONT
	title.size = banner.size
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(title)

	target_panel = Panel.new()
	target_panel.name = "TargetProgress"
	target_panel.position = Vector2(140, 315); target_panel.size = Vector2(440, 86)
	target_panel.pivot_offset = target_panel.size * 0.5
	target_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(target_panel as Panel).add_theme_stylebox_override("panel", _panel(Color("001d53"), Color("0fcdf7"), 38, 5, 4))
	stage.add_child(target_panel)
	target_icon = _texture(target_panel, "TargetCrosshair", TARGET, Vector2(27, 11), Vector2(66, 66))
	target_icon.pivot_offset = target_icon.size * 0.5
	target_text = _label(target_panel, "TargetCount", "0/%d TARGETS" % maxi(0, int(data.get("total", 0))), Vector2(95, 4), Vector2(327, 74), 47, 5)
	status = _label(stage, "OutcomeStatus", "", Vector2(25, 987), Vector2(670, 32), 19, 3)
	status.add_theme_color_override("font_color", Color("fff4ba"))
	if mode == "win":
		_build_win(cash_icon)
	else:
		_build_loss(diamond_icon)

func _build_win(cash_icon: Texture2D) -> void:
	for i in range(3):
		var key := _texture(stage, "KeySlot%d" % (i + 1), KEY, Vector2(179 + i * 120, 408), Vector2(92, 126))
		key.pivot_offset = key.size * 0.5
		key_icons.append(key)
		var after := clampi(int(data.get("keys_after", 0)), 0, 3)
		if i >= after:
			var material := ShaderMaterial.new()
			material.shader = SILHOUETTE
			key.material = material
	cash_bundle = _texture(stage, "CashBundle", cash_icon, Vector2(220, 557), Vector2(280, 207))
	cash_bundle.pivot_offset = cash_bundle.size * 0.5
	sparkles = Sparkles.new()
	sparkles.name = "CashSparkles"
	sparkles.position = Vector2(206, 560); sparkles.size = Vector2(310, 210)
	sparkles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(sparkles)
	cash_amount = _label(stage, "CashAmount", "0", Vector2(205, 761), Vector2(310, 96), 94, 9)
	bar = Control.new()
	bar.name = "MultiplierBar"
	bar.position = Vector2(40, 880); bar.size = Vector2(640, 100)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(bar)
	var frame := Panel.new()
	frame.size = bar.size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", _panel(Color("003d9d"), Color("21d7f7"), 31, 5, 4))
	bar.add_child(frame)
	for i in range(5):
		var segment := Panel.new()
		segment.name = "MultiplierSection%d" % i
		segment.position = Vector2(12 + i * 123, 12); segment.size = Vector2(123, 76)
		segment.mouse_filter = Control.MOUSE_FILTER_IGNORE
		segment.add_theme_stylebox_override("panel", _panel(SECTION_COLORS[i], Color("062047"), 7, 3, 0))
		bar.add_child(segment)
		_label(segment, "MultiplierLabel", "%dx" % MULTIPLIERS[i], Vector2.ZERO, segment.size, 50, 5)
		sections.append(segment)
	pointer = Pointer.new()
	pointer.name = "MultiplierPointer"
	pointer.position = Vector2(5, 80); pointer.size = Vector2(38, 34)
	pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(pointer)
	primary_action = _button(stage, "RewardedCollect", "COLLECT 2x", Vector2(26, 1023), Vector2(668, 118), GOLD_BUTTON, _on_collect_ad, 47)
	_texture(primary_action, "PlayIcon", PLAY, Vector2(29, 26), Vector2(58, 58))
	ad_cash_icon = _texture(primary_action, "RewardCashIcon", cash_icon, Vector2(420, 26), Vector2(52, 59))
	_icon_margin(primary_action)
	_shine(primary_action)
	secondary_action = _button(stage, "NormalCollect", "Collect %d" % int(data.get("base_cash", 0)), Vector2(137, 1151), Vector2(446, 91), BLUE_BUTTON, _on_collect_normal, 42)
	for i in range(16):
		var item := _texture(stage, "PooledCash%02d" % i, cash_icon, Vector2.ZERO, Vector2(40, 36))
		item.visible = false
		item.z_index = 30
		cash_pool.append({"node": item, "delay": float(i) * 0.018, "index": i})
	confetti = Confetti.new()
	confetti.name = "PooledConfetti"
	confetti.size = DESIGN
	confetti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	confetti.z_index = 20
	stage.add_child(confetti)
	primary_action.disabled = true; secondary_action.disabled = true
	_update_multiplier(0, false)

func _build_loss(diamond_icon: Texture2D) -> void:
	revive_title = _label(stage, "ReviveTitle", "REVIVE?", Vector2(80, 420), Vector2(560, 103), 95, 9)
	revive_title.pivot_offset = revive_title.size * 0.5
	ring = CountdownRing.new()
	ring.name = "ReviveCountdownRing"
	ring.position = Vector2(174, 557); ring.size = Vector2(372, 372)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(ring)
	ring_number = _label(ring, "ReviveSeconds", "10", Vector2(50, 63), Vector2(272, 240), 162, 10)
	ring_number.pivot_offset = ring_number.size * 0.5
	primary_action = _button(stage, "DiamondRevive", str(GameState.REVIVE_DIAMOND_COST), Vector2(22, 1014), Vector2(331, 132), GREEN_BUTTON, _on_diamond_revive, 64)
	_texture(primary_action, "DiamondIcon", diamond_icon, Vector2(45, 26), Vector2(72, 72))
	_icon_margin(primary_action)
	_shine(primary_action)
	secondary_action = _button(stage, "RewardedRevive", "FREE", Vector2(367, 1014), Vector2(331, 132), GOLD_BUTTON, _on_free_revive, 61)
	_texture(secondary_action, "PlayIcon", PLAY, Vector2(32, 30), Vector2(65, 65))
	_icon_margin(secondary_action)
	_shine(secondary_action)
	no_thanks = Button.new()
	no_thanks.name = "NoThanks"
	no_thanks.text = "No Thanks"
	no_thanks.position = Vector2(210, 1160); no_thanks.size = Vector2(300, 69)
	no_thanks.focus_mode = Control.FOCUS_ALL
	no_thanks.set_meta("apex_press_scale", 0.94)
	no_thanks.add_theme_font_override("font", FONT)
	no_thanks.add_theme_font_size_override("font_size", 34)
	no_thanks.add_theme_constant_override("outline_size", 3)
	no_thanks.add_theme_color_override("font_outline_color", Color("06132c"))
	ActionSkin.apply(no_thanks, Color("205298"), 22)
	for item in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		no_thanks.add_theme_color_override(item, Color.WHITE)
	no_thanks.pressed.connect(_request_final_defeat)
	stage.add_child(no_thanks)
	primary_action.disabled = true; secondary_action.disabled = true; no_thanks.disabled = true
	if not _revive_allowed or int(data.get("attempt", 0)) <= 0:
		revive_title.visible = false; ring.visible = false
		primary_action.visible = false; secondary_action.visible = false; no_thanks.visible = false
	status.position = Vector2(25, 963)

func _fit() -> void:
	_layout_in_safe_rect(ScreenUtil.safe_rect(get_viewport()))

func _layout_in_safe_rect(safe: Rect2) -> void:
	if not is_instance_valid(stage): return
	var factor := maxf(0.001, minf(safe.size.x / DESIGN.x, safe.size.y / DESIGN.y))
	stage.scale = Vector2.ONE * factor
	stage.position = safe.position + (safe.size - DESIGN * factor) * 0.5
	# The main artwork stays centered on tall phones. Pin the wallets to
	# the safe top edge in stage coordinates so cash still flies to them.
	for wallet in [cash_wallet, diamond_value.get_parent(), key_value.get_parent()]:
		wallet.position.y = 20.0 + (safe.position.y - stage.position.y) / factor

func _start_intro() -> void:
	if not is_inside_tree(): return
	_intro_clock = 0.0
	if mode == "win": Sfx.play("win")
	if confetti != null: confetti.start()
	var final_y := banner.position.y
	banner.position.y = final_y - 115.0
	banner.scale = Vector2.ONE * 0.70
	var drop := create_tween().set_ignore_time_scale(true).set_parallel(true)
	drop.tween_property(banner, "position:y", final_y, 0.45 if mode == "win" else 0.40).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	drop.tween_property(banner, "scale", Vector2.ONE * 1.10, 0.31).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var settle := create_tween().set_ignore_time_scale(true)
	settle.tween_interval(0.31)
	settle.tween_property(banner, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	target_panel.modulate.a = 0.0
	target_panel.position.y += 24.0
	target_icon.scale = Vector2.ONE * 0.5
	var target_anim := create_tween().set_ignore_time_scale(true).set_parallel(true)
	target_anim.tween_property(target_panel, "modulate:a", 1.0, 0.26).set_delay(0.30)
	target_anim.tween_property(target_panel, "position:y", 315.0, 0.30).set_delay(0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	target_anim.tween_property(target_icon, "scale", Vector2.ONE, 0.28).set_delay(0.46).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if mode == "win":
		cash_bundle.scale = Vector2.ZERO
		var cash_pop := create_tween().set_ignore_time_scale(true)
		cash_pop.tween_interval(0.40)
		cash_pop.tween_property(cash_bundle, "scale", Vector2.ONE * 1.20, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		cash_pop.tween_property(cash_bundle, "scale", Vector2.ONE, 0.15)
		var after := clampi(int(data.get("keys_after", 0)), 0, 3)
		var newly := mini(after, clampi(int(data.get("new_keys", 0)), 0, 3))
		for i in range(after - newly, after):
			var key := key_icons[i]
			var final_pos := key.position
			key.position += Vector2(-70, -100)
			key.rotation = -0.7
			key.scale = Vector2.ONE * 0.45
			var flight := create_tween().set_ignore_time_scale(true).set_parallel(true)
			var delay := 0.48 + 0.20 * float(i - (after - newly))
			flight.tween_property(key, "position", final_pos, 0.42).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			flight.tween_property(key, "rotation", 0.0, 0.42).set_delay(delay)
			flight.tween_property(key, "scale", Vector2.ONE, 0.42).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			var key_sound := create_tween().set_ignore_time_scale(true)
			key_sound.tween_interval(delay + 0.32)
			key_sound.tween_callback(func(): Sfx.play("pickkey", -8.0))
	else:
		revive_title.modulate.a = 0.0
		revive_title.scale = Vector2.ONE * 0.75
		var reveal := create_tween().set_ignore_time_scale(true).set_parallel(true)
		reveal.tween_property(revive_title, "modulate:a", 1.0, 0.28).set_delay(0.42)
		reveal.tween_property(revive_title, "scale", Vector2.ONE, 0.34).set_delay(0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var ready := create_tween().set_ignore_time_scale(true)
	ready.tween_interval(0.92)
	ready.tween_callback(_make_interactive)

func _make_interactive() -> void:
	if phase != "intro": return
	if mode == "win":
		phase = "win_ready"
		primary_action.disabled = false; secondary_action.disabled = false
	elif _revive_allowed and int(data.get("attempt", 0)) > 0:
		phase = "revive_ready"
		remaining = 10.0
		last_second = 10
		primary_action.disabled = false; secondary_action.disabled = false; no_thanks.disabled = false
	else:
		_request_final_defeat()

func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if _last_ticks == 0: _last_ticks = now
	var dt := maxf(0.0, float(now - _last_ticks) / 1000.0)
	_last_ticks = now
	if not _app_focused or _app_paused: return
	_advance(dt)

# Separated for deterministic, offline tests. Called with unscaled seconds.
func _advance(dt: float) -> void:
	if dt <= 0.0: return
	_clock += dt
	if _intro_clock >= 0.0:
		_intro_clock += dt
		var progress := clampf((_intro_clock - 0.30) / 0.50, 0.0, 1.0)
		var shown := roundi(float(int(data.get("kills", 0))) * progress)
		target_text.text = "%d/%d TARGETS" % [shown, maxi(0, int(data.get("total", 0)))]
		_fit_text(target_text, 47, 20)
	if phase in ["win_ready", "revive_ready"]:
		for button in [primary_action, secondary_action]:
			var group: Control = button.get_meta("outcome_pulse_group")
			group.scale = Vector2.ONE * (1.0 + 0.009 * sin(_clock * TAU / 1.8))
	for rect in rays:
		(rect.material as ShaderMaterial).set_shader_parameter("rotation_angle", _clock * 0.22)
	for shine in shines: shine.advance(dt)
	if confetti != null: confetti.advance(dt)
	if sparkles != null: sparkles.advance(dt)
	if mode == "win":
		if cash_bundle != null and _intro_clock >= 0.0:
			cash_bundle.position.y = 557.0 + sin(_clock * TAU / 1.8) * 3.0
			var amount := int(round(float(int(data.get("base_cash", 0))) * clampf(_intro_clock / 0.8, 0.0, 1.0)))
			cash_amount.text = str(amount)
			_fit_text(cash_amount, 94, 30)
		if phase == "win_ready":
			_pointer_phase = fposmod(_pointer_phase + dt / 1.2, 2.0)
			pointer_fraction = _pointer_phase if _pointer_phase <= 1.0 else 2.0 - _pointer_phase
			_update_multiplier(mini(4, int(pointer_fraction * 5.0)), true)
		if _cash_flight_time >= 0.0: _advance_cash_flight(dt)
	else:
		if ring != null:
			ring.pulse += dt
			ring.queue_redraw()
		if phase == "revive_ready" and not bool(ads.get("_showing")):
			remaining = maxf(0.0, remaining - dt)
			var second := ceili(remaining)
			if second != last_second:
				last_second = second
				ring.number = second
				ring_number.text = str(second)
				Sfx.play("outcome_tick", -13.0)
				var pop := create_tween().set_ignore_time_scale(true)
				ring_number.scale = Vector2.ONE * 1.09
				pop.tween_property(ring_number, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			ring.fraction = remaining / 10.0
			if remaining <= 0.0: _request_final_defeat()

func _update_multiplier(index: int, tick: bool) -> void:
	index = clampi(index, 0, 4)
	selected_multiplier = MULTIPLIERS[index]
	pointer.position.x = 12.0 + pointer_fraction * 616.0 - 19.0
	for i in range(sections.size()): sections[i].modulate = Color(1.20, 1.20, 1.20) if i == index else Color.WHITE
	if index != _last_section:
		if tick and _last_section >= 0: Sfx.play("outcome_tick", -18.0)
		_last_section = index
	var amount := int(data.get("base_cash", 0)) * selected_multiplier
	var prefix := "COLLECT %dx" % selected_multiplier
	var spacer := " ".repeat(7)
	primary_action.text = prefix + spacer + str(amount)
	var fs := 47
	while fs > 22 and FONT.get_string_size(primary_action.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > primary_action.size.x - 125.0: fs -= 1
	primary_action.add_theme_font_size_override("font_size", fs)
	var width := FONT.get_string_size(primary_action.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var gap_width := FONT.get_string_size(spacer, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var left := (primary_action.size.x + 85.0 - 8.0 - width) * 0.5
	var icon_side := clampf(gap_width - 10.0, 22.0, 51.0)
	ad_cash_icon.size = Vector2.ONE * icon_side
	ad_cash_icon.position.y = (primary_action.size.y - 7.0 - icon_side) * 0.5
	ad_cash_icon.position.x = left + FONT.get_string_size(prefix, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + (gap_width - ad_cash_icon.size.x) * 0.5
	ad_cash_icon.visible = true

func _set_message(message: String) -> void:
	status.text = message
	_fit_text(status, 20, 13)

func _on_collect_normal() -> void:
	if phase != "win_ready": return
	phase = "win_commit"
	primary_action.disabled = true; secondary_action.disabled = true
	if not GameState.collect_victory15(int(data.id), 1):
		phase = "win_ready"
		primary_action.disabled = false; secondary_action.disabled = false
		_set_message("Could not save. Please try Collect again.")
		return
	_victory_saved = true
	_begin_cash_collection()

func _on_collect_ad() -> void:
	if phase == "win_save_retry":
		primary_action.disabled = true
		ads.retry_outcome_save15()
		if phase == "win_save_retry": primary_action.disabled = false
		return
	if phase != "win_ready": return
	locked_multiplier = selected_multiplier
	phase = "win_ad"
	primary_action.disabled = true; secondary_action.disabled = true
	_set_message("Loading rewarded ad…")
	if not ads.request_outcome_ad15("victory", {"id": int(data.id), "multiplier": locked_multiplier}):
		phase = "win_ready"
		primary_action.disabled = false; secondary_action.disabled = false
		_set_message("Ad unavailable or loading. Collect normally or retry.")

func _on_diamond_revive() -> void:
	if phase == "loss_save_retry":
		_request_final_defeat()
		return
	if phase != "revive_ready" or remaining <= 0.0: return
	phase = "revive_committing"
	primary_action.disabled = true; secondary_action.disabled = true; no_thanks.disabled = true
	var result: String = GameState.charge_revive15(int(data.attempt))
	if result != "saved":
		phase = "revive_ready"
		primary_action.disabled = false; secondary_action.disabled = false; no_thanks.disabled = false
		_set_message("Not enough diamonds." if result == "insufficient" else "Could not save. Please try again.")
		return
	_revive_paid = true
	_begin_revive()

func _on_free_revive() -> void:
	if phase != "revive_ready" or remaining <= 0.0: return
	phase = "revive_ad"
	primary_action.disabled = true; secondary_action.disabled = true; no_thanks.disabled = true
	_set_message("Loading rewarded ad…")
	if not ads.request_outcome_ad15("revive", {"attempt": int(data.attempt)}):
		phase = "revive_ready"
		primary_action.disabled = false; secondary_action.disabled = false; no_thanks.disabled = false
		_set_message("Ad unavailable or loading. Please try again.")

func _on_ad_reward(kind: String, context: Dictionary) -> void:
	if mode == "win" and kind == "victory" and int(context.get("id", 0)) == int(data.get("id", -1)):
		if phase in ["win_collecting", "done"]:
			_wallet_to = GameState.cash
			return
		_victory_saved = true
		phase = "win_earned"
		primary_action.disabled = true; secondary_action.disabled = true
		_set_message("")
		if not bool(ads.get("_showing")): _begin_cash_collection()
	elif mode == "loss" and kind == "revive" and int(context.get("attempt", 0)) == int(data.get("attempt", -1)):
		if phase not in ["revive_ad", "revive_ready"] or remaining <= 0.0: return
		phase = "revive_earned"
		primary_action.disabled = true; secondary_action.disabled = true; no_thanks.disabled = true
		_revive_paid = false
		_set_message("")
		if not bool(ads.get("_showing")): _begin_revive()

func _on_ad_closed(kind: String, context: Dictionary, earned: bool, _reason: String) -> void:
	if mode == "win" and kind == "victory" and int(context.get("id", 0)) == int(data.get("id", -1)):
		if _victory_saved:
			_begin_cash_collection()
		elif phase == "win_save_retry":
			primary_action.disabled = false
		elif phase == "win_ad" and not earned:
			phase = "win_ready"
			primary_action.disabled = false; secondary_action.disabled = false
			_set_message("No reward earned. Collect normally or retry.")
	elif mode == "loss" and kind == "revive" and int(context.get("attempt", 0)) == int(data.get("attempt", -1)):
		if phase == "revive_earned":
			_begin_revive()
		elif phase == "revive_ad" and not earned:
			phase = "revive_ready"
			primary_action.disabled = false; secondary_action.disabled = false; no_thanks.disabled = false
			_set_message("No reward earned. You can still revive or decline.")

func _on_ad_save_failed(kind: String, context: Dictionary) -> void:
	if mode != "win" or kind != "victory" or int(context.get("id", 0)) != int(data.get("id", -1)): return
	phase = "win_save_retry"
	primary_action.text = "RETRY SAVE"
	if is_instance_valid(ad_cash_icon): ad_cash_icon.visible = false
	primary_action.disabled = bool(ads.get("_showing"))
	secondary_action.disabled = true
	_set_message("Reward earned. Please retry saving it.")

func _on_ads_changed() -> void:
	if phase == "win_collecting": _wallet_to = GameState.cash
	elif phase not in ["win_ad", "win_earned", "win_save_retry", "win_commit"]:
		update_wallet_totals(GameState.cash, GameState.gems)

func update_wallet_totals(cash: int, diamonds: int) -> void:
	if is_instance_valid(cash_value):
		cash_value.text = str(maxi(0, cash)); _fit_text(cash_value, 30, 13)
	if is_instance_valid(diamond_value):
		diamond_value.text = str(maxi(0, diamonds)); _fit_text(diamond_value, 30, 13)
	if is_instance_valid(key_value):
		key_value.text = str(GameState.displayed_key_count()); _fit_text(key_value, 30, 13)

func _begin_cash_collection() -> void:
	if phase in ["win_collecting", "done"] or not _victory_saved: return
	phase = "win_collecting"
	primary_action.disabled = true; secondary_action.disabled = true
	_cash_flight_time = 0.0
	_wallet_from = cash_value.text.to_int()
	_wallet_to = GameState.cash
	_wallet_bounced = false
	Sfx.play("money_collection", -3.0)
	for part in cash_pool: (part.node as TextureRect).visible = false

func _advance_cash_flight(dt: float) -> void:
	_cash_flight_time += dt
	var source := cash_bundle.position + cash_bundle.size * 0.5
	var destination := cash_wallet.position + cash_wallet.size * 0.5
	for part in cash_pool:
		var node: TextureRect = part.node
		var progress := clampf((_cash_flight_time - float(part.delay)) / 0.82, 0.0, 1.0)
		node.visible = _cash_flight_time >= float(part.delay) and progress < 1.0
		var index := int(part.index)
		var mid := (source + destination) * 0.5 + Vector2(float(index % 5 - 2) * 24.0, -90.0 - float(index % 3) * 13.0)
		var at := source * (1.0 - progress) * (1.0 - progress) + mid * 2.0 * (1.0 - progress) * progress + destination * progress * progress
		node.position = at - node.size * 0.5
		node.scale = Vector2.ONE * lerpf(1.0, 0.50, progress)
	cash_value.text = str(roundi(lerpf(float(_wallet_from), float(_wallet_to), clampf(_cash_flight_time / 1.08, 0.0, 1.0))))
	_fit_text(cash_value, 30, 13)
	if _cash_flight_time >= 0.82 and not _wallet_bounced:
		_wallet_bounced = true
		var bounce := create_tween().set_ignore_time_scale(true)
		var cash_art := cash_wallet.get_node("CashWalletIcon") as TextureRect
		cash_art.pivot_offset = cash_art.size * 0.5
		bounce.tween_property(cash_art, "scale", Vector2.ONE * 1.08, 0.10)
		bounce.tween_property(cash_art, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _cash_flight_time >= 1.18:
		_cash_flight_time = -1.0
		for part in cash_pool: (part.node as TextureRect).visible = false
		update_wallet_totals(GameState.cash, GameState.gems)
		phase = "done"
		victory_finished.emit()

func _begin_revive() -> void:
	if _resume_started: return
	_resume_started = true
	phase = "reviving"
	Sfx.play("revive_power", -8.0)
	var fade := create_tween().set_ignore_time_scale(true)
	fade.tween_property(self, "modulate:a", 0.0, 0.30)
	fade.tween_callback(func(): revive_requested.emit(int(data.attempt), _revive_paid))

func _request_final_defeat() -> void:
	if mode != "loss" or phase in ["finalizing", "reviving", "revive_earned", "revive_ad", "done"]: return
	phase = "finalizing"
	primary_action.disabled = true; secondary_action.disabled = true; no_thanks.disabled = true
	if not GameState.reset_win_streak_after_loss():
		phase = "loss_save_retry"
		revive_title.visible = false; ring.visible = false; no_thanks.visible = false
		secondary_action.visible = false
		primary_action.visible = true; primary_action.disabled = false
		primary_action.text = "RETRY SAVE"
		primary_action.position = Vector2(155, 1020); primary_action.size = Vector2(410, 111)
		primary_action.pivot_offset = primary_action.size * 0.5
		primary_action.add_theme_font_size_override("font_size", 46)
		for child in primary_action.get_children(): child.visible = false
		ActionSkin.apply(primary_action, BLUE_BUTTON)
		_set_message("Could not save defeat. Please retry.")
		return
	# Revive was declined, expired, or already used. Navigate only once,
	# after the loss is durable. A failed save stays on the recovery UI.
	phase = "done"
	for item in [revive_title, ring, no_thanks, primary_action, secondary_action]:
		item.visible = false
	home_requested.emit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_app_focused = false
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_app_focused = true
		_last_ticks = Time.get_ticks_msec()
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		_app_paused = true
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_app_paused = false
		_last_ticks = Time.get_ticks_msec()
