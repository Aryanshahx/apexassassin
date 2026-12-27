extends Control
## Road nodes are the claim controls. GameState remains the sole authority for
## entitlement, wallet, locker routing and the atomic save.
signal node_pressed(win: int)

const FONT := preload("res://assets/fonts/LilitaOne-Regular.ttf")
const CASH := preload("res://assets/ui/shop/shop_foreground_cash.png")
const DIAMOND := preload("res://assets/ui/shop/shop_foreground_diamond.png")
const KEY := preload("res://assets/ui/v72/key.png")
const LAST_WIN := 30
const COLUMNS := 5
const ROW_HEIGHT := 137.0
const HIT_SIZE := 108.0
var current_streak := 0
var cycle_length := 7
var milestones: Array = []
var pending: Dictionary = {}
var claimable: Dictionary = {}
var clock := 0.0
var hit_targets: Dictionary = {}

func configure(value: int, rewards: Array, cycle: int, counts: Dictionary = {}, available: Dictionary = {}) -> void:
	current_streak = maxi(0, value)
	milestones = rewards.duplicate(true)
	cycle_length = maxi(1, cycle)
	pending = counts.duplicate(true)
	claimable = available.duplicate(true)
	if is_inside_tree(): _sync_hit_targets()
	queue_redraw()

func reward_at(win: int) -> Dictionary:
	if win <= 0 or win > LAST_WIN: return {}
	if win == LAST_WIN: return {"wins": 30, "kind": "key", "amount": 9}
	var phase := ((win - 1) % cycle_length) + 1
	for reward in milestones:
		if int(reward.wins) == phase: return reward
	return {}

func _ready() -> void:
	name = "WinStreakRoad"
	custom_minimum_size = Vector2(0, 1014)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_PASS
	resized.connect(_layout_hit_targets)
	_sync_hit_targets()

func _sync_hit_targets() -> void:
	for win in range(1, LAST_WIN + 1):
		if reward_at(win).is_empty(): continue
		if not hit_targets.has(win):
			var target := Button.new()
			target.name = "StreakNode%d" % win
			target.flat = true
			target.focus_mode = Control.FOCUS_ALL
			target.mouse_filter = Control.MOUSE_FILTER_STOP
			for state in ["normal", "hover", "pressed", "focus", "disabled"]:
				target.add_theme_stylebox_override(state, StyleBoxEmpty.new())
			target.pressed.connect(_node_selected.bind(win))
			add_child(target)
			hit_targets[win] = target
		var button: Button = hit_targets[win]
		var reward := reward_at(win)
		button.tooltip_text = "Win %d: %d %s — tap the number" % [win, int(reward.amount), String(reward.kind)]
	_layout_hit_targets()

func _layout_hit_targets() -> void:
	for win in hit_targets:
		var button: Button = hit_targets[win]
		button.position = point_for(int(win)) - Vector2.ONE * HIT_SIZE * 0.5
		button.size = Vector2.ONE * HIT_SIZE

func _node_selected(win: int) -> void:
	node_pressed.emit(win)

func _process(delta: float) -> void:
	if delta < 0.0 or not is_visible_in_tree(): return
	clock = fposmod(clock + delta, 1000.0)
	queue_redraw()

func point_for(win: int) -> Vector2:
	var row := win / COLUMNS
	var column := win % COLUMNS
	if row % 2 == 1: column = COLUMNS - 1 - column
	if win == LAST_WIN: column = 2
	var edge := 52.0
	var usable := maxf(1.0, size.x - edge * 2.0)
	return Vector2(edge + usable * float(column) / float(COLUMNS - 1), 76.0 + float(row) * ROW_HEIGHT)

func _text(text: String, center: Vector2, width: float, font_size: int, color: Color, outline: int = 3) -> void:
	var baseline := Vector2(center.x - width * 0.5, center.y + float(font_size) * 0.35)
	draw_string_outline(FONT, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, outline, Color("082046"))
	draw_string(FONT, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)

func _draw() -> void:
	var reached := mini(current_streak, LAST_WIN)
	for n in range(LAST_WIN):
		var a := point_for(n); var b := point_for(n + 1)
		draw_line(a + Vector2(0, 4), b + Vector2(0, 4), Color("001c52"), 21.0, true)
		draw_line(a, b, Color("ffbe31") if n < reached else Color("29649d"), 12.0, true)
		draw_line(a, b, Color("fff1a5") if n < reached else Color("5a9dcc"), 3.0, true)
	for n in range(LAST_WIN + 1):
		var center := point_for(n)
		var reward := reward_at(n)
		var count := int(pending.get(str(n), 0))
		var complete := n <= reached
		if count > 0:
			var glow := 33.0 + 2.0 * sin(clock * 3.4)
			draw_circle(center, glow, Color(0.36, 1.0, 0.35, 0.24), true, -1.0, true)
			draw_arc(center, 29.0, 0.0, TAU, 36, Color("92ff6c") if bool(claimable.get(str(n), false)) else Color("ffd45e"), 3.0, true)
		elif n == reached:
			draw_circle(center, 31.0, Color(1.0, 0.67, 0.10, 0.20), true, -1.0, true)
		draw_circle(center + Vector2(0, 4), 25.0, Color("001b49"), true, -1.0, true)
		draw_circle(center, 25.0, Color("ffde62") if complete or count > 0 else Color("71bdec"), true, -1.0, true)
		draw_circle(center, 20.0, Color("b95e08") if complete or count > 0 else Color("124780"), true, -1.0, true)
		_text(str(n), center, 46, 22, Color.WHITE)
		if count > 1:
			_text("x%d" % count, center + Vector2(31, -23), 54, 15, Color("e8ff9c"), 2)
		if not reward.is_empty():
			var kind := String(reward.kind)
			var icon: Texture2D = CASH if kind == "cash" else (DIAMOND if kind == "diamonds" else KEY)
			# Home's portrait-shaped key is also used on this road, without
			# stretching it into a square.
			var height := 50.0
			var width := height * float(icon.get_width()) / maxf(1.0, float(icon.get_height()))
			width = minf(width, 50.0)
			draw_texture_rect(icon, Rect2(center + Vector2(-width * 0.5, -74), Vector2(width, height)), false, Color.WHITE if complete or count > 0 else Color(0.68, 0.75, 0.88))
			var suffix := "CASH" if kind == "cash" else ("GEMS" if kind == "diamonds" else ("KEYS" if int(reward.amount) > 1 else "KEY"))
			_text("%d %s" % [int(reward.amount), suffix], center + Vector2(0, 43), 104, 15, Color("ffed88") if complete or count > 0 else Color("c8e4ff"), 2)
		elif n == 0:
			_text("START", center + Vector2(0, 43), 95, 15, Color("bdeeff"), 2)
