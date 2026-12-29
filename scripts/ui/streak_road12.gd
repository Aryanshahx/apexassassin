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
const ROW_HEIGHT := 133.0
const HIT_SIZE := 108.0
var current_streak := 0
var cycle_length := 7
var milestones: Array = []
var pending: Dictionary = {}
var claimable: Dictionary = {}
var clock := 0.0
var hit_targets: Dictionary = {}
var burst_win := -1
var burst_age := 1.0
var _paint_wait := 0.0

func celebrate(win: int) -> void:
	burst_win = win
	burst_age = 0.0
	queue_redraw()

func configure(value: int, rewards: Array, cycle: int, counts: Dictionary = {}, available: Dictionary = {}) -> void:
	current_streak = maxi(0, value)
	milestones = rewards.duplicate(true)
	cycle_length = maxi(1, cycle)
	pending = counts.duplicate(true)
	claimable = available.duplicate(true)
	if is_inside_tree(): _sync_hit_targets()
	queue_redraw()

# Save slots 1..28 repeat every four seven-win cycles. Slot 30 is
# independent and pays only once per continuous streak.
func displayed_win(slot: int) -> int:
	if current_streak <= LAST_WIN or slot >= 29: return slot
	return slot + ((current_streak - 1) / 28) * 28

func reward_at(win: int) -> Dictionary:
	if win <= 0 or win > LAST_WIN: return {}
	if win == LAST_WIN: return {"wins": 30, "kind": "key", "amount": 9}
	var phase := ((win - 1) % cycle_length) + 1
	for reward in milestones:
		if int(reward.wins) == phase: return reward
	return {}

func _ready() -> void:
	name = "WinStreakRoad"
	custom_minimum_size = Vector2(0, ROW_HEIGHT * 6.0)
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
		button.tooltip_text = "Win %d: %d %s — tap the number" % [displayed_win(win), int(reward.amount), String(reward.kind)]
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
	burst_age += delta
	_paint_wait -= delta
	if _paint_wait <= 0.0:
		_paint_wait = 1.0 / 30.0
		queue_redraw()

func point_for(win: int) -> Vector2:
	if win == 0: return Vector2(12, 12)
	var row := (win - 1) / COLUMNS
	var col := (win - 1) % COLUMNS
	if row % 2 == 1: col = COLUMNS - 1 - col
	var edge := 60.0
	return Vector2(edge + (size.x - 2.0 * edge) * col / (COLUMNS - 1), (row + 0.5) * ROW_HEIGHT)

func _text(text: String, center: Vector2, width: float, font_size: int, color: Color, outline: int = 3) -> void:
	var baseline := Vector2(center.x - width * 0.5, center.y + float(font_size) * 0.35)
	draw_string_outline(FONT, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, outline, Color("082046"))
	draw_string(FONT, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)

# Cache the few tile styles instead of allocating per milestone per frame.
var _tiles := {}
func _tile(edge: Color, fill: Color) -> StyleBoxFlat:
	var key := edge.to_rgba32()
	if not _tiles.has(key):
		var style := StyleBoxFlat.new()
		style.bg_color = fill
		style.border_color = edge
		style.set_corner_radius_all(20)
		style.set_border_width_all(3)
		style.shadow_color = Color("00163e")
		style.shadow_offset = Vector2(0, 4)
		style.shadow_size = 1
		_tiles[key] = style
	return _tiles[key]

func _draw() -> void:
	var reached := current_streak if current_streak <= LAST_WIN else ((current_streak - 1) % 28) + 1
	var pulse := 0.5 + 0.5 * sin(clock * 4.2)
	for n in range(1, 28 if current_streak > LAST_WIN else LAST_WIN):
		var a := point_for(n)
		var b := point_for(n + 1)
		draw_line(a, b, Color("021e53"), 15, true)
		draw_line(a, b, Color("ffca44") if n < reached else Color("2165ae"), 8, true)
	for n in range(1, LAST_WIN + 1):
		var pos := point_for(n)
		if n == 29 and current_streak > LAST_WIN:
			_text("BONUS", pos, 100, 19, Color("ffda59"))
			continue
		var reward := reward_at(n)
		var count := int(pending.get(str(n), 0))
		var ready := count > 0 and bool(claimable.get(str(n), false))
		var here := n == reached
		var passed := n <= reached or (n == LAST_WIN and current_streak >= LAST_WIN)
		var gold := Color("ffda59")
		if reward.is_empty():
			if here: draw_circle(pos, 31 + pulse * 4, Color(1, 0.8, 0.2, 0.22), true, -1, true)
			draw_circle(pos + Vector2(0, 3), 24, Color("001843"), true, -1, true)
			draw_circle(pos, 24, gold if passed else Color("4287ca"), true, -1, true)
			draw_circle(pos, 20, Color("c77409") if passed else Color("123f83"), true, -1, true)
			_text(str(displayed_win(n)), pos, 46, 22, Color.WHITE, 2)
			continue
		var edge := Color("96ff8a") if ready else (gold if passed or count > 0 else Color("4b9ee7"))
		var fill := Color("087854") if ready else (Color("164797") if edge == gold else Color("103c80"))
		if n == LAST_WIN and not ready:
			edge = Color("ffb842")
			fill = Color("643184")
		var tile := Rect2(pos - Vector2(51, 55), Vector2(102, 110))
		if ready or here:
			draw_style_box(_tile(Color("94ff7366") if ready else Color("ffda5955"), Color("092753")), tile.grow(3 + 3 * pulse))
		draw_style_box(_tile(edge, fill), tile)
		var target: Button = hit_targets[n]
		if target.has_focus() or target.is_pressed():
			draw_arc(pos, 58, 0, TAU, 40, Color.WHITE, 2, true)
		_text(str(displayed_win(n)), pos + Vector2(0, -38), 90, 22, Color.WHITE, 2)
		var kind := String(reward.kind)
		var icon: Texture2D = CASH if kind == "cash" else (DIAMOND if kind == "diamonds" else KEY)
		var icon_size := icon.get_size() * (47.0 / maxf(icon.get_width(), icon.get_height()))
		var lift := 4.0 * pulse if ready else 0.0
		draw_texture_rect(icon, Rect2(pos - icon_size * 0.5 - Vector2(0, lift), icon_size), false)
		var suffix := "CASH" if kind == "cash" else ("GEMS" if kind == "diamonds" else ("KEYS" if int(reward.amount) != 1 else "KEY"))
		_text("%d %s" % [int(reward.amount), suffix], pos + Vector2(0, 36), 98, 17, gold if n == LAST_WIN else Color.WHITE, 2)
		if passed and count == 0:
			var done := pos + Vector2(36, -39)
			draw_circle(done, 12, Color("108a56"), true, -1, true)
			draw_polyline(PackedVector2Array([done + Vector2(-6, 0), done + Vector2(-2, 4), done + Vector2(6, -5)]), Color.WHITE, 3, true)
		if count > 0:
			var badge := pos + Vector2(38, -42)
			draw_circle(badge, 15, Color("062548"), true, -1, true)
			draw_circle(badge, 13, Color("32ba5c") if ready else Color("d97916"), true, -1, true)
			_text("!" if count == 1 else ("9+" if count > 9 else str(count)), badge, 28, 15, Color.WHITE, 1)
	if burst_age < 0.45:
		var t := burst_age / 0.45
		for i in 10:
			var dir := Vector2.from_angle(TAU * i / 10)
			var p := point_for(burst_win) + dir * (26 + 44 * t)
			draw_circle(p, 4 * (1 - t), Color(1, 0.95, 0.48, 1 - t))
