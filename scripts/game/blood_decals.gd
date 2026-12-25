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

func _draw() -> void:
	draw_count += 1
	if level == null:
		return
	for splat in level.blood_splats:
		var side := float(splat.get("size", level.BLOOD_DECAL_SIZE))
		draw_texture_rect(level.BLOOD_TEX, Rect2(Vector2(splat.pos) - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)
	for print_data in level.blood_footprints:
		var mirror := -1.0 if bool(print_data.left) else 1.0
		draw_set_transform(Vector2(print_data.pos), float(print_data.angle), Vector2(mirror, 1.0))
		draw_texture_rect(level.BLOOD_FOOTPRINT_TEX, Rect2(Vector2(-7.0, -13.0), Vector2(14.0, 26.0)), false, Color(1, 1, 1, float(print_data.opacity)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
