extends Control
## A visual 0–30 map of the already-established seven-win reward cycle. This
## node never grants rewards: the persistent claim bank remains authoritative.
const FONT := preload("res://assets/fonts/LilitaOne-Regular.ttf")
const CASH := preload("res://assets/ui/shop/shop_foreground_cash.png")
const DIAMOND := preload("res://assets/ui/shop/shop_foreground_diamond.png")
const KEY := preload("res://assets/ui/streak11/key_foreground_gold.png")
const FIRE := preload("res://assets/ui/streak12/fire.png")
const LAST_WIN := 30
const COLUMNS := 5
const ROW_HEIGHT := 137.0
var current_streak := 0
var cycle_length := 7
var milestones: Array = []
var clock := 0.0

func configure(value: int, rewards: Array, cycle: int) -> void:
	current_streak = maxi(0, value)
	milestones = rewards.duplicate(true)
	cycle_length = maxi(1, cycle)
	queue_redraw()

func reward_at(win: int) -> Dictionary:
	if win <= 0: return {}
	var phase := ((win - 1) % cycle_length) + 1
	for reward in milestones:
		if int(reward.wins) == phase:
			return reward
	return {}

func _ready() -> void:
	name = "WinStreakRoad"
	custom_minimum_size = Vector2(0, 1014)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _process(delta: float) -> void:
	if delta < 0.0 or not is_visible_in_tree(): return
	clock = fposmod(clock + delta, 1000.0)
	queue_redraw()

func point_for(win: int) -> Vector2:
	var row := win / COLUMNS
	var column := win % COLUMNS
	if row % 2 == 1: column = COLUMNS - 1 - column
	# A centered finish gives the single final node a prominent destination.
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
		var complete := n <= reached
		var current := n == reached
		if current:
			var ring := 31.0 + 2.0 * sin(clock * 3.4)
			draw_circle(center, ring, Color(1.0, 0.67, 0.10, 0.20), true, -1.0, true)
		draw_circle(center + Vector2(0, 4), 25.0, Color("001b49"), true, -1.0, true)
		draw_circle(center, 25.0, Color("ffde62") if complete else Color("71bdec"), true, -1.0, true)
		draw_circle(center, 20.0, Color("e57d0b") if complete else Color("124780"), true, -1.0, true)
		_text(str(n), center, 46, 22, Color.WHITE)
		if not reward.is_empty():
			var kind := String(reward.kind)
			var icon: Texture2D = CASH if kind == "cash" else (DIAMOND if kind == "diamonds" else KEY)
			draw_texture_rect(icon, Rect2(center + Vector2(-25, -74), Vector2(50, 50)), false, Color.WHITE if complete else Color(0.68, 0.75, 0.88))
			var suffix := "CASH" if kind == "cash" else ("GEMS" if kind == "diamonds" else "KEY")
			_text("%d %s" % [int(reward.amount), suffix], center + Vector2(0, 43), 104, 15, Color("ffed88") if complete else Color("c8e4ff"), 2)
		elif n == 0:
			_text("START", center + Vector2(0, 43), 95, 15, Color("bdeeff"), 2)
		elif n == LAST_WIN:
			draw_texture_rect(FIRE, Rect2(center + Vector2(-28, -80), Vector2(56, 56)), false)
			_text("30 WINS!", center + Vector2(0, 43), 106, 16, Color("ffed88"), 2)
