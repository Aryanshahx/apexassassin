extends RefCounted
## Shared assertions for the updated four-tiles-per-grass map contract.
const UNIT := 64.0
const ALLOWED := [Vector2i(4,4), Vector2i(1,3), Vector2i(2,3)]
static func valid_group(group: Dictionary) -> bool:
	if not group.has("shape") or not group.has("bounds") or not group.has("tiles"): return false
	var shape := Vector2i(group.shape)
	if shape not in ALLOWED: return false
	var dims := Vector2i(shape.y,shape.x) if bool(group.get("rotated",false)) else shape
	var bounds: Rect2 = group.bounds
	return bounds.size.is_equal_approx(Vector2(dims) * UNIT) and group.tiles.size() == shape.x * shape.y * 4
static func shares_edge(a: Rect2, b: Rect2) -> bool:
	var ox := minf(a.end.x,b.end.x) - maxf(a.position.x,b.position.x)
	var oy := minf(a.end.y,b.end.y) - maxf(a.position.y,b.position.y)
	return (ox > 0.01 and (absf(a.end.y-b.position.y) < 0.01 or absf(b.end.y-a.position.y) < 0.01)) or (oy > 0.01 and (absf(a.end.x-b.position.x) < 0.01 or absf(b.end.x-a.position.x) < 0.01))
static func wall_free(lv: Node2D, patch: Rect2) -> bool:
	for wall: Rect2 in lv.wall_rects:
		if patch.intersects(wall,false): return false
	return true
static func covered_by_prop(lv: Node2D, p: Vector2) -> bool:
	for prop: Rect2 in lv.crate_rects:
		if prop.has_point(p): return true
	return false
