extends Node2D
## Persistent ground blood remains above the floor, below light/actors/cover.
## Redraw only when a new stain/footprint changes the level's existing arrays.
var level: Node2D
var draw_count := 0

func setup(owner_level: Node2D) -> void:
	level = owner_level
	name = "BloodDecals"
	show_behind_parent = true
	queue_redraw()

# A small shared set of soft-edged impact masks. Local randomness never
# consumes combat RNG. Cover clips the exact same mask as the floor.
static var stains := {}

static func stain_for(splat: Dictionary) -> Texture2D:
	var n := 0
	if not splat.get("drops", []).is_empty():
		n = int(absf(Vector2(splat.drops[0].offset).angle()) * 97) % 8
	if not stains.has(n):
		var random := RandomNumberGenerator.new()
		random.seed = 4937 + n
		var mask := Image.create(192, 192, false, Image.FORMAT_RGBA8)
		var center := Vector2(96, 96)
		var direction := random.randf_range(0.0, TAU)
		for i in 330:
			var angle := random.randf_range(0.0, TAU) if i < 230 else direction + random.randfn(0.0, 0.41)
			var reach := random.randf_range(0.0, 1.0)
			var distance := reach * (76 if i < 230 else 89)
			var radius := random.randf_range(0.9, 3.9) * (1.0 - 0.48 * reach)
			if i < 36:
				distance *= 0.30
				radius = random.randf_range(6.0, 16.0)
			var pos := center + Vector2.from_angle(angle) * distance
			var tint := Color("650609").lerp(Color("bc100e"), random.randf())
			for y in range(floori(pos.y - radius), ceili(pos.y + radius) + 1):
				for x in range(floori(pos.x - radius), ceili(pos.x + radius) + 1):
					var d := pos.distance_to(Vector2(x, y))
					if d >= radius: continue
					tint.a = (0.24 if i < 36 else 0.84) * (1.0 - smoothstep(radius * 0.52, radius, d))
					mask.set_pixel(x, y, mask.get_pixel(x, y).blend(tint))
		mask.generate_mipmaps()
		stains[n] = ImageTexture.create_from_image(mask)
	return stains[n]

func _draw() -> void:
	draw_count += 1
	if level == null:
		return
	for splat in level.blood_splats:
		var side := float(splat.get("size", level.BLOOD_DECAL_SIZE))
		draw_texture_rect(stain_for(splat), Rect2(Vector2(splat.pos) - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)
	for print_data in level.blood_footprints:
		var mirror := -1.0 if bool(print_data.left) else 1.0
		draw_set_transform(Vector2(print_data.pos), float(print_data.angle), Vector2(mirror, 1.0))
		draw_texture_rect(level.BLOOD_FOOTPRINT_TEX, Rect2(Vector2(-7.0, -13.0), Vector2(14.0, 26.0)), false, Color(1, 1, 1, float(print_data.opacity)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
