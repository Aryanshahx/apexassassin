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
	_sync_blend()
	queue_redraw()

func _ready() -> void:
	show_behind_parent = true
	material = CanvasItemMaterial.new()
	_sync_blend()

func _sync_blend() -> void:
	if material is CanvasItemMaterial:
		# The staff retains its bright glow. Shadow mist uses translucent dark
		# purple rather than additive sparks or particles.
		(material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_MIX if weapon_id == "shadow_blade" else CanvasItemMaterial.BLEND_MODE_ADD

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
	# Continuous, softly fading ribbons hug the blade on both sides. All
	# motion is periodic and smooth: no scattered circles, sparks or popping.
	for i in range(4):
		var side := -1.0 if i % 2 == 0 else 1.0
		var layer := float(i / 2)
		var previous := Vector2.ZERO
		for step in range(25):
			var t := float(step) / 24.0
			var x := art_size.x * (0.10 + 0.51 * t)
			var sway := 0.022 * sin(t * TAU * 1.25 - time * 1.05 + float(i) * 0.8)
			var y := art_size.y * (0.50 + side * (0.245 + layer * 0.028 + sway))
			var point := Vector2(x, y)
			if step > 0:
				var fade := sin(PI * (t - 0.5 / 24.0))
				var pulse := 0.78 + 0.22 * sin(time * 0.85 + float(i))
				draw_line(previous, point, Color(0.20, 0.035, 0.30, 0.16 * fade * pulse), maxf(0.5, unit * 0.040 * fade), true)
				draw_line(previous, point, Color(0.36, 0.09, 0.45, 0.15 * fade * pulse), maxf(0.35, unit * 0.012 * fade), true)
			previous = point
