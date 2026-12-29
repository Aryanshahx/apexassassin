extends SceneTree
## Four-tile grass, actual prop-alpha contacts and exposed-floor accessibility.
## Runs against the 100 real authored maps with isolated synthetic user data.
const Grass := preload("res://tests/whole_grass_helper.gd")
const World := preload("res://scripts/game/world_backplate.gd")
var checks := 0
var failures := 0
func _init() -> void: call_deferred("_run")
func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: ", message)

func guard_can_enter(lv: Node2D, group: Dictionary) -> bool:
	var patch: Rect2 = group.bounds
	for side in range(4):
		var dir: Vector2 = [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT][side]
		for fraction: float in [0.25,0.5,0.75]:
			var edge := patch.get_center()
			match side:
				0: edge = Vector2(lerpf(patch.position.x,patch.end.x,fraction),patch.end.y)
				1: edge = Vector2(lerpf(patch.position.x,patch.end.x,fraction),patch.position.y)
				2: edge = Vector2(patch.end.x,lerpf(patch.position.y,patch.end.y,fraction))
				3: edge = Vector2(patch.position.x,lerpf(patch.position.y,patch.end.y,fraction))
			var outside := edge - dir * 18.0
			if lv._guard_solid(outside) or lv._guard_solid(edge + dir * 5.0): continue
			var probe: Vector2 = lv._grass_probe_for_guard({"pos":outside},edge+dir*5.0,dir)
			if is_finite(probe.x): return true
	return false

func exposed_has_player_route(lv: Node2D, point: Vector2, region: int) -> bool:
	# The AStar grid uses cell centres. A physically free sample near an edge
	# can share a blocked grid cell, so also accept a clear straight segment to
	# a nearby cell in the player's real connected region.
	var cell: Vector2i = lv._to_cell(point)
	if int(lv.region_by_cell.get(cell,-2)) == region: return true
	for dy in range(-2,3):
		for dx in range(-2,3):
			var other := cell + Vector2i(dx,dy)
			if int(lv.region_by_cell.get(other,-2)) == region and lv._smooth_segment_clear(point,lv._cell_center(other.x,other.y)):
				return true
	return false

func _check_alpha_profile(world: Node2D, tex: Texture2D, side: int) -> void:
	var image := tex.get_image()
	if image == null:
		check(false,"prop texture pixels can be read: " + tex.resource_path)
		return
	if image.is_compressed(): image.decompress()
	var vertical := side in [0,1]
	var width := image.get_width(); var height := image.get_height()
	var cross_size := height if vertical else width
	var depth_size := width if vertical else height
	var profile: PackedInt32Array = world._grass_edge_profile(tex,side)
	var covers_silhouette := profile.size() == ceili(float(cross_size)/float(world.EDGE_BUCKET))
	if covers_silhouette:
		for cross in range(cross_size):
			var first := -1
			for depth in range(depth_size):
				var x := depth if side == 0 else (width - 1 - depth if side == 1 else cross)
				var y := cross if vertical else (depth if side == 2 else height - 1 - depth)
				if image.get_pixel(x,y).a >= 0.95:
					first = depth
					break
			if first >= 0 and profile[int(cross / world.EDGE_BUCKET)] < mini(first + 1,depth_size):
				covers_silhouette = false
				break
	check(covers_silhouette, "alpha bridge reaches the visible silhouette on side %d of %s" % [side,tex.resource_path])

func _check_seam_fixtures(world: Node2D) -> void:
	var art := Rect2(160,160,160,160)
	var cases := [
		["left flush",Rect2(40,160,120,160),0], ["left overlap",Rect2(40,160,136,160),0],
		["right flush",Rect2(320,160,120,160),1], ["right overlap",Rect2(304,160,136,160),1],
		["top flush",Rect2(160,40,160,120),2], ["top overlap",Rect2(160,40,160,136),2],
		["bottom flush",Rect2(160,320,160,120),3], ["bottom overlap",Rect2(160,304,160,136),3],
	]
	for item: Array in cases:
		var patch: Rect2 = item[1]; var side: int = item[2]
		var envelope: Rect2 = world._grass_seam_envelope(patch,art,side)
		check(world._grass_seam_sides(patch,art).has(side) and envelope.has_area() and art.encloses(envelope), "alpha seam handles " + str(item[0]))
	var corner := Rect2(40,40,136,136)
	var corner_sides: Array = world._grass_seam_sides(corner,art)
	check(corner_sides.has(0) and corner_sides.has(2), "a partially overlapping corner receives both needed seam directions")
	check(world._grass_seam_sides(Rect2(0,0,40,40),art).is_empty(), "a clearly separate patch gets no alpha seam")
	check(world._grass_seam_sides(Rect2(140,140,200,200),art).is_empty(), "an art part already fully under grass needs no extra seam")

func _real_overlap_seams(world: Node2D, lv: Node2D, patch: Rect2) -> Dictionary:
	# Independently derive every partially-overlapping approach, then require
	# the actual drawing helper to provide a clipped envelope for it. The
	# synthetic GPU test checks that these envelopes really paint the seam.
	var result := {"ok":true, "approaches":0}
	for index in range(lv.crate_rects.size()):
		if not patch.intersects(lv.crate_rects[index],false): continue
		for part: Dictionary in world._prop_art_parts(index):
			var art: Rect2 = part.rect
			var hit := patch.intersection(art)
			if hit.size.x <= 0.01 or hit.size.y <= 0.01: continue
			var expected: Array[int] = []
			if patch.position.x < art.position.x - 0.01 and patch.end.x < art.end.x - 0.01: expected.append(0)
			if patch.end.x > art.end.x + 0.01 and patch.position.x > art.position.x + 0.01: expected.append(1)
			if patch.position.y < art.position.y - 0.01 and patch.end.y < art.end.y - 0.01: expected.append(2)
			if patch.end.y > art.end.y + 0.01 and patch.position.y > art.position.y + 0.01: expected.append(3)
			var actual: Array[int] = world._grass_seam_sides(patch,art)
			for side: int in expected:
				result.approaches = int(result.approaches) + 1
				var envelope: Rect2 = world._grass_seam_envelope(patch,art,side)
				if not actual.has(side) or not envelope.has_area() or not art.encloses(envelope): result.ok = false
				if side in [0,1] and (absf(envelope.position.y-hit.position.y) > 0.01 or absf(envelope.size.y-hit.size.y) > 0.01): result.ok = false
				if side in [2,3] and (absf(envelope.position.x-hit.position.x) > 0.01 or absf(envelope.size.x-hit.size.x) > 0.01): result.ok = false
	return result

func _run() -> void:
	var Level = load("res://scripts/game/level.gd")
	var world := World.new()
	_check_seam_fixtures(world)
	var unique := {}; var profiles := 0
	for catalogue: Dictionary in [World.PROPS,World.NEW_PROPS,World.PIER_PROPS]:
		for texture: Texture2D in catalogue.values():
			if unique.has(texture.resource_path): continue
			unique[texture.resource_path] = true
			for side in range(4):
				_check_alpha_profile(world,texture,side)
				profiles += 1
	var shared := {}; var environments := {}
	var shapes := {}; var attached := 0; var open := 0; var samples := 0; var patches := 0; var overlap_approaches := 0
	for n in range(1,101):
		var lv = Level.new(); lv._load_level(n); lv._build_grid(); lv._build_walkable_regions()
		var original_blockers: Array = lv.blocking_rects.duplicate()
		var original_guard_blockers: Array = lv.guard_blocking_rects.duplicate()
		lv._build_grass()
		world.setup(lv,false)
		environments[world.biome] = true
		for i in lv.crate_rects.size():
			var skin: Texture2D = world._prop_art_parts(i)[0].texture
			if skin in World.PIER_PROPS.values():
				if not shared.has(skin): shared[skin] = {}
				shared[skin][n] = true
		var player_region := int(lv.region_by_cell.get(lv._to_cell(lv.player_pos),-1))
		var seen := {}; var tile_sum := 0; var have_prop := false
		check(lv.grass_groups.size() in [2,3], "level %d keeps two or three patches" % n)
		check(world.pier and not world.has_node("EnvironmentWind") and world.biome == (n-1)%5, "level %d has campaign cover and its biome without wind" % n)
		if n <= 5: check(lv.grass_groups.size() == 2, "two grass patches in bay %d" % n)
		for group: Dictionary in lv.grass_groups:
			patches += 1
			var bounds: Rect2 = group.bounds
			var shape := Vector2i(group.shape)
			var dims := Vector2i(shape.y,shape.x) if bool(group.rotated) else shape
			seen[str(shape)] = true; shapes[str(shape)] = int(shapes.get(str(shape),0)) + 1
			check(Grass.valid_group(group) and group.tiles.size() >= 12, "level %d has only complete multi-unit rectangles, never one grass or one tile" % n)
			var occupied := {}
			for tile: Rect2 in group.tiles:
				var o := (tile.position-bounds.position)/32.0
				var ij := Vector2i(roundi(o.x),roundi(o.y))
				if tile.size == Vector2(32,32) and o.is_equal_approx(Vector2(ij)) and ij.x >= 0 and ij.y >= 0 and ij.x < dims.x*2 and ij.y < dims.y*2:
					occupied[ij] = true
			tile_sum += group.tiles.size()
			check(occupied.size() == dims.x*dims.y*4, "level %d has every distinct 32-unit tile and no internal holes" % n)
			check(Grass.wall_free(lv,bounds) and not bounds.has_point(lv.player_pos), "level %d leaves walls and spawn clear" % n)
			var no_near_gap := true
			for prop: Rect2 in lv.crate_rects:
				var dx := maxf(maxf(bounds.position.x-prop.end.x,prop.position.x-bounds.end.x),0.0)
				var dy := maxf(maxf(bounds.position.y-prop.end.y,prop.position.y-bounds.end.y),0.0)
				var ox := minf(bounds.end.x,prop.end.x)-maxf(bounds.position.x,prop.position.x)
				var oy := minf(bounds.end.y,prop.end.y)-maxf(bounds.position.y,prop.position.y)
				var distance := Vector2(dx,dy).length()
				if (distance > 0.01 and distance < 63.99) or (distance <= 0.01 and ox <= 0.01 and oy <= 0.01):
					no_near_gap = false
			check(no_near_gap and not lv._grass_has_narrow_prop_gap(bounds), "level %d has no narrow side or diagonal prop-to-grass gap" % n)
			var overlap_audit := _real_overlap_seams(world,lv,bounds)
			overlap_approaches += int(overlap_audit.approaches)
			check(bool(overlap_audit.ok), "level %d bridges every partial-overlap prop-art approach" % n)
			check(guard_can_enter(lv,group), "level %d offers a real guard entry and search tile" % n)
			if int(group.prop_index) >= 0:
				have_prop = true; attached += 1
				var target: Rect2 = lv.crate_rects[int(group.prop_index)]
				var bridge: Rect2 = world._grass_prop_underlay(bounds,target)
				check(Grass.shares_edge(bounds,target) and bridge.has_area() and target.encloses(bridge), "level %d prop patch and transparent-edge envelope are flush" % n)
			else:
				open += 1
				check(bool(group.gallery) and lv._gallery_clear_of_props(bounds), "level %d open-floor patch is not mistaken for prop-adjacent grass" % n)
			# Independently flood the visible 16-unit samples after *all* prop
			# occluders, not merely the prop used to seed the patch.
			var visible := {}; var covered := 0
			var nx := roundi(bounds.size.x/16.0); var ny := roundi(bounds.size.y/16.0)
			for y in range(ny):
				for x in range(nx):
					var point := bounds.position + Vector2(x+0.5,y+0.5)*16.0
					if Grass.covered_by_prop(lv,point): covered += 1
					else: visible[Vector2i(x,y)] = true
			var components := 0
			while not visible.is_empty():
				components += 1
				var seed: Vector2i = visible.keys()[0]; visible.erase(seed)
				var queue: Array[Vector2i] = [seed]
				while not queue.is_empty():
					var at: Vector2i = queue.pop_back()
					for direction: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
						var next := at+direction
						if visible.has(next): visible.erase(next); queue.append(next)
			check(components == 1 and float(covered)/float(nx*ny) <= 0.251, "level %d remains one visible patch with at least 75 percent exposed" % n)
			# Every sampled physically free floor point remains locally connected
			# to the player's reachable grid, including around under-prop tiles.
			var walkable := true
			for y in range(roundi(bounds.size.y/8.0)):
				for x in range(roundi(bounds.size.x/8.0)):
					var p := bounds.position + Vector2(x+0.5,y+0.5)*8.0
					var on_blocker := false
					for blocker: Rect2 in lv.blocking_rects:
						if blocker.grow(0.6).has_point(p): on_blocker = true; break
					if not on_blocker:
						samples += 1
						if not exposed_has_player_route(lv,p,player_region): walkable = false
			check(walkable, "level %d exposed grass samples remain player-reachable" % n)
		check(have_prop and seen.size() <= 2 and tile_sum == lv.grass_rects.size(), "level %d keeps a prop patch, no third size and no standalone tiles" % n)
		check(original_blockers == lv.blocking_rects and original_guard_blockers == lv.guard_blocking_rects, "level %d preserves player and guard blockers" % n)
		lv.free()
	check(open >= 20 and attached >= 100 and shapes.size() == 3, "open grass is retained where it fits and all three sizes occur")
	check(overlap_approaches >= 100, "partial prop overlaps are exercised across the real maps")
	check(environments.size() == 5, "all campaign environments are used")
	for skin in World.PIER_PROPS.values():
		check(shared.get(skin,{}).size() > 1, "equipment appears on multiple levels")
	world.free()
	print("GRASS-RESULTS-2: ",checks," checks, ",failures," failures; ",patches," patches; ",attached," attached, ",open," open; ",samples," exposed samples; ",profiles," prop-alpha profiles; ",overlap_approaches," overlap approaches; shapes ",shapes)
	quit(1 if failures else 0)
