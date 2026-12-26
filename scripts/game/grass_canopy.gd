extends Node2D
## A retained, non-colliding canopy above both player and guards. Each complete
## 32-unit tile uses the whole source texture; local footsteps briefly rustle it.
const GRASS := preload("res://assets/environment/stealth-grass-seamless.png")
const TILE := 32.0
const MAX_RIPPLES := 12
const DURATION := 0.60
var level: Node2D
var ripples: Array[Dictionary] = []
var last_point := Vector2(INF, INF)
var since_last := 1.0
var draw_count := 0
var visible_tiles: Array[Dictionary] = []
var cached_tile_count := -1

func setup(owner_level: Node2D) -> void:
	level = owner_level
	name = "GrassCanopy"
	z_index = 10
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_rebuild_visible_tiles()
	set_process(false)
	queue_redraw()

func _subtract_cover(rect: Rect2, cover: Rect2) -> Array[Rect2]:
	var cut := rect.intersection(cover)
	var out: Array[Rect2] = []
	if cut.size.x < 0.01 or cut.size.y < 0.01:
		out.append(rect)
		return out
	var candidates: Array[Rect2] = [
		Rect2(rect.position, Vector2(rect.size.x, cut.position.y - rect.position.y)),
		Rect2(Vector2(rect.position.x, cut.end.y), Vector2(rect.size.x, rect.end.y - cut.end.y)),
		Rect2(Vector2(rect.position.x, cut.position.y), Vector2(cut.position.x - rect.position.x, cut.size.y)),
		Rect2(Vector2(cut.end.x, cut.position.y), Vector2(rect.end.x - cut.end.x, cut.size.y)),
	]
	for part in candidates:
		if part.size.x > 0.01 and part.size.y > 0.01: out.append(part)
	return out

func _rebuild_visible_tiles() -> void:
	visible_tiles.clear()
	if level == null:
		cached_tile_count = -1
		return
	cached_tile_count = level.grass_rects.size()
	for tile: Rect2 in level.grass_rects:
		if not is_equal_approx(tile.size.x, TILE) or not is_equal_approx(tile.size.y, TILE): continue
		var expanded := tile.grow(0.35)
		var parts: Array[Rect2] = [expanded]
		var may_expand := true
		for cover: Rect2 in level.wall_rects + level.crate_rects:
			if tile.grow(9.0).intersects(cover, false): may_expand = false
			if not expanded.intersects(cover, false): continue
			var remaining: Array[Rect2] = []
			for part in parts: remaining.append_array(_subtract_cover(part, cover))
			parts = remaining
			if parts.is_empty(): break
		if not parts.is_empty():
			visible_tiles.append({"tile":tile, "expanded":expanded, "parts":parts, "may_expand":may_expand})

func disturb(point: Vector2, movement: Vector2) -> void:
	if level == null or movement.length_squared() < 0.0001 or not level.in_grass(point):
		return
	# A short trail rather than a new allocation for every actor on every frame.
	if since_last < 0.085 and point.distance_squared_to(last_point) < 100.0:
		return
	if ripples.size() >= MAX_RIPPLES:
		ripples.pop_front()
	ripples.append({"pos": point, "age": 0.0, "direction": movement.normalized()})
	last_point = point
	since_last = 0.0
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	since_last += delta
	for i in range(ripples.size() - 1, -1, -1):
		ripples[i].age = float(ripples[i].age) + delta
		if float(ripples[i].age) >= DURATION:
			ripples.remove_at(i)
	queue_redraw()
	if ripples.is_empty():
		set_process(false)

func _draw() -> void:
	draw_count += 1
	if level == null:
		return
	if cached_tile_count != level.grass_rects.size(): _rebuild_visible_tiles()
	for entry: Dictionary in visible_tiles:
		var tile: Rect2 = entry.tile
		var center := tile.get_center()
		var bounce := 0.0
		var shift := Vector2.ZERO
		for ripple in ripples:
			var distance := center.distance_to(Vector2(ripple.pos))
			if distance > 72.0:
				continue
			var age := float(ripple.age)
			var influence := (1.0 - distance / 72.0) * (1.0 - age / DURATION)
			var oscillation := sin(age * 27.0 - distance * 0.07) * influence
			bounce += oscillation
			shift += Vector2(ripple.direction) * oscillation * 3.0
		bounce = clampf(bounce, -1.0, 1.0)
		# The patch continues underneath cover, but the canopy above the actors
		# is clipped to the floor so it never paints across a prop or wall.
		var expanded: Rect2 = entry.expanded
		var scale_to_texture := GRASS.get_size() / expanded.size
		for part: Rect2 in entry.parts:
			var source := Rect2((part.position - expanded.position) * scale_to_texture, part.size * scale_to_texture)
			draw_rect(part, Color(0.18, 0.30, 0.035, 0.38), true)
			draw_texture_rect_region(GRASS, part, source, Color(1, 1, 1, 0.80))
			if absf(bounce) > 0.005 and not bool(entry.may_expand):
				draw_texture_rect_region(GRASS, part, source, Color(1, 1, 1, 0.45 * absf(bounce)))
		if absf(bounce) > 0.005 and bool(entry.may_expand):
			var puff := 1.0 + absf(bounce) * 0.18
			draw_set_transform(center + shift, bounce * 0.07, Vector2.ONE * puff)
			draw_texture_rect(GRASS, Rect2(-Vector2.ONE * TILE * 0.5, Vector2.ONE * TILE), false, Color(1, 1, 1, 0.70 * absf(bounce)))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
