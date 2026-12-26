extends SceneTree
const WholeGrass := preload("res://tests/whole_grass_helper.gd")
## GRASS-GAP-1: check every real patch against every real prop, including
## other props near a patch originally placed against a different prop.
const World := preload("res://scripts/game/world_backplate.gd")
var checks := 0
var failures := 0
func _init() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",message)
func gap(a: Rect2, b: Rect2) -> Vector2:
	return Vector2(maxf(maxf(a.position.x-b.end.x,b.position.x-a.end.x),0.0), maxf(maxf(a.position.y-b.end.y,b.position.y-a.end.y),0.0))
func shared_edge(a: Rect2, b: Rect2) -> bool:
	var ox := minf(a.end.x,b.end.x)-maxf(a.position.x,b.position.x)
	var oy := minf(a.end.y,b.end.y)-maxf(a.position.y,b.position.y)
	return (ox > 0.01 and (is_equal_approx(a.end.y,b.position.y) or is_equal_approx(b.end.y,a.position.y))) or (oy > 0.01 and (is_equal_approx(a.end.x,b.position.x) or is_equal_approx(b.end.x,a.position.x)))
func run() -> void:
	var Level = load("res://scripts/game/level.gd")
	var world := World.new()
	check(Level.GRASS_TILE == 32.0 and Level.GRASS_TILE * 2.0 == 64.0, "four individual tiles form one 2x2, 64-unit grass block")
	var synthetic = Level.new()
	synthetic.crate_rects.clear()
	synthetic.crate_rects.append(Rect2(100,100,64,64))
	for a in [Rect2(68,100,32,64),Rect2(164,100,32,64),Rect2(100,68,64,32),Rect2(100,164,64,32)]:
		check(not synthetic._grass_has_narrow_prop_gap(a) and world._grass_prop_underlay(a,synthetic.crate_rects[0]).has_area(), "a genuinely flush patch is accepted and its prop edge is underlaid")
	for a in [Rect2(52,100,32,64),Rect2(180,100,32,64),Rect2(100,52,64,32),Rect2(100,180,64,32)]:
		check(synthetic._grass_has_narrow_prop_gap(a), "a half-tile strip between prop and grass is rejected")
	for a in [Rect2(36,100,32,64),Rect2(196,100,32,64),Rect2(100,36,64,32),Rect2(100,196,64,32)]:
		check(synthetic._grass_has_narrow_prop_gap(a), "a full-tile strip between prop and grass is rejected")
	for a in [Rect2(20,100,32,64),Rect2(212,100,32,64),Rect2(100,20,64,32),Rect2(100,212,64,32)]:
		check(synthetic._grass_has_narrow_prop_gap(a), "a one-and-a-half-tile strip between prop and grass is rejected")
	for a in [Rect2(4,100,32,64),Rect2(228,100,32,64),Rect2(100,4,64,32),Rect2(100,228,64,32)]:
		check(not synthetic._grass_has_narrow_prop_gap(a), "an open patch deliberately separated by two tiles is allowed")
	for a in [Rect2(52,52,32,32),Rect2(180,52,32,32),Rect2(52,180,32,32),Rect2(180,180,32,32),Rect2(68,68,32,32),Rect2(68.0001,68.0001,32,32)]:
		check(synthetic._grass_has_narrow_prop_gap(a), "a short diagonal gap or point-only corner contact is rejected")
	check(not synthetic._grass_has_narrow_prop_gap(Rect2(4,4,32,32)), "clearly separated diagonal open grass remains allowed")
	# A patch may contact props on opposite sides; both transparent margins
	# receive underlay rather than only the prop that seeded the placement.
	var middle := Rect2(64,64,32,64)
	var left := Rect2(0,64,64,64)
	var right := Rect2(96,64,64,64)
	check(world._grass_prop_underlay(middle,left).has_area() and world._grass_prop_underlay(middle,right).has_area(), "both contacted props get visual underlays")
	synthetic.free()
	var attached := 0; var open := 0; var pairs := 0; var contacts := 0
	for n in range(1,101):
		var lv = Level.new(); lv._load_level(n); lv._build_grid(); lv._build_walkable_regions()
		var blockers: Array = lv.blocking_rects.duplicate(); var guard_blockers: Array = lv.guard_blocking_rects.duplicate()
		lv._build_grass()
		var original: Array = lv.grass_rects.duplicate()
		var have_prop := false; var have_open := false; var shapes := {}
		check(lv.grass_groups.size() in [2,3], "level %d retains two or three grass patches" % n)
		for group: Dictionary in lv.grass_groups:
			var patch: Rect2 = group.bounds
			shapes[str(group.shape)] = true
			if int(group.prop_index) >= 0:
				have_prop = true; attached += 1
				var target: Rect2 = lv.crate_rects[int(group.prop_index)]
				check(shared_edge(patch,target) and not patch.intersects(target,false), "level %d attached grass is flush with its prop" % n)
			else:
				have_open = true; open += 1
				check(bool(group.gallery) and lv._gallery_clear_of_props(patch), "level %d open grass is not a prop-side patch" % n)
			check(not lv._grass_has_narrow_prop_gap(patch), "level %d patch has no narrow gap to any prop" % n)
			for prop: Rect2 in lv.crate_rects:
				pairs += 1
				var d := gap(patch,prop)
				var ox := minf(patch.end.x,prop.end.x)-maxf(patch.position.x,prop.position.x)
				var oy := minf(patch.end.y,prop.end.y)-maxf(patch.position.y,prop.position.y)
				var distance := d.length()
				var narrow := distance > 0.01 and distance < 64.0 - 0.01
				var corner_only := distance <= 0.01 and ox <= 0.01 and oy <= 0.01 and not patch.intersects(prop,false)
				if narrow or corner_only: check(false, "level %d has a short side/diagonal gap or point-only prop contact" % n)
				if shared_edge(patch,prop):
					contacts += 1
					var bridge := world._grass_prop_underlay(patch,prop)
					check(bridge.has_area() and prop.encloses(bridge), "level %d contacted prop has a visual underlay" % n)
		check(have_prop and shapes.size() <= 2, "level %d keeps a flush prop patch and at most two sizes" % n)
		check(blockers == lv.blocking_rects and guard_blockers == lv.guard_blocking_rects, "level %d does not move props or change collision" % n)
		lv._build_grass()
		check(original == lv.grass_rects, "level %d grass placement remains deterministic" % n)
		lv.free()
	check(open >= 20, "intentional open-floor grass remains where sampled whole-unit locations fit")
	world.free()
	print("GRASS-GAP-1 / GRASS-RESULTS-2: ",checks," checks, ",failures," failures; ",pairs," patch/prop pairs, ",contacts," contacts, ",attached," attached and ",open," open patches")
	quit(1 if failures else 0)
