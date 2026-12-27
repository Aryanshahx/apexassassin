extends Node2D
## Decorative only: the equipped sprite, hitboxes, weapon IDs and saves are
## untouched. Normalized coordinates let the same emission follow both the
## held sprite and its selection-card artwork.
var weapon_id := ""
var art_size := Vector2.ONE
var time := 0.0

func configure(id: String, dimensions: Vector2) -> void:
	weapon_id = id
	art_size = dimensions.max(Vector2.ONE)
	visible = id in ["magic_staff", "shadow_blade"]
	set_process(visible)
	queue_redraw()

func _ready() -> void:
	show_behind_parent = true
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = additive

func _process(delta: float) -> void:
	if not visible or delta < 0.0: return
	time = fposmod(time + delta, 1000.0)
	queue_redraw()

func _draw() -> void:
	if weapon_id == "magic_staff":
		_draw_staff()
	elif weapon_id == "shadow_blade":
		_draw_shadow()

func _draw_staff() -> void:
	var center := Vector2(art_size.x * 0.24, art_size.y * 0.46)
	var unit := minf(art_size.x, art_size.y)
	var pulse := 0.88 + 0.12 * sin(time * 3.1)
	for layer in range(4, 0, -1):
		var radius := unit * (0.16 + 0.055 * layer) * pulse
		draw_circle(center, radius, Color(0.05, 0.58, 1.0, 0.025 + 0.012 * (4 - layer)), true, -1.0, true)
	for i in range(9):
		var phase := fposmod(time * 0.48 + float(i) / 9.0, 1.0)
		var angle := float(i) * 2.399963 + 0.16 * sin(time * 1.4 + float(i))
		var direction := Vector2.from_angle(angle)
		var distance := unit * (0.19 + 0.25 * phase)
		var point := center + direction * distance
		var alpha := 0.85 * sin(PI * phase)
		var r := unit * (0.018 + 0.010 * (1.0 - phase))
		draw_circle(point, r * 2.3, Color(0.02, 0.62, 1.0, alpha * 0.18), true, -1.0, true)
		draw_circle(point, r, Color(0.54, 0.94, 1.0, alpha), true, -1.0, true)
		if i % 3 == 0:
			draw_line(point - direction * r * 2.4, point + direction * r * 2.4, Color(0.55, 0.96, 1.0, alpha * 0.8), maxf(1.0, unit * 0.009), true)

func _draw_shadow() -> void:
	var unit := minf(art_size.x, art_size.y)
	# Wisps radiate from along the blade, never from the handle.
	for i in range(11):
		var slot := float(i) / 10.0
		var phase := fposmod(time * 0.38 + slot, 1.0)
		var x := art_size.x * (0.13 + 0.48 * fposmod(slot * 2.73, 1.0))
		var side := -1.0 if i % 2 == 0 else 1.0
		var y := art_size.y * (0.51 + side * (0.08 + phase * 0.25))
		var point := Vector2(x, y)
		var alpha := 0.70 * sin(PI * phase)
		var radius := unit * (0.012 + 0.018 * (1.0 - phase))
		draw_circle(point, radius * 3.0, Color(0.56, 0.08, 1.0, alpha * 0.16), true, -1.0, true)
		draw_circle(point, radius, Color(0.82, 0.41, 1.0, alpha), true, -1.0, true)
		if i % 2 == 0:
			draw_line(point, point + Vector2(-unit * 0.045, side * unit * 0.045), Color(0.82, 0.34, 1.0, alpha * 0.8), maxf(1.0, unit * 0.008), true)
