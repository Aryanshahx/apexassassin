extends SceneTree
const WholeGrass := preload("res://tests/whole_grass_helper.gd")
## Runs only with disposable user data. Verifies actual visible layers and
## Standard-equivalent joint rotations, plus all authored walkable galleries.
const Choice := preload("res://scripts/game/ten_character_selection.gd")
const Rig := preload("res://scripts/game/ten_character_player.gd")
const Meta := preload("res://scripts/game/ten_character_art_meta.gd")
const World := preload("res://scripts/game/world_backplate.gd")
var checks := 0
var failures := 0
func _init() -> void: call_deferred("_run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",message)
func rotations(actor: Node2D) -> Array:
	return [actor.knife_shoulder.rotation,actor.knife_elbow.rotation,actor.wrist.rotation,actor.free_shoulder.rotation,actor.free_pivot.rotation]
func same_pose(a: Array, b: Array) -> bool:
	for i in range(a.size()):
		if not is_equal_approx(float(a[i]),float(b[i])): return false
	return true
func detached_alpha_pixels(texture: Texture2D) -> int:
	# Inspect EACH independently moving layer, not just their composite. A
	# hidden orphan on the static torso becomes a floating hand as limbs move.
	var image := texture.get_image()
	if image == null: return -1
	if image.is_compressed(): image.decompress()
	var w := image.get_width(); var h := image.get_height()
	var seen := PackedByteArray(); seen.resize(w*h)
	var total := 0; var largest := 0
	for y in range(h):
		for x in range(w):
			if image.get_pixel(x,y).a > 0.0:
				seen[y*w+x] = 1; total += 1
	for index in range(w*h):
		if seen[index] != 1: continue
		var queue := PackedInt32Array([index]); seen[index] = 2; var cursor := 0
		while cursor < queue.size():
			var current := queue[cursor]; cursor += 1
			var x := int(current % w); var y := int(current / w)
			for dy in range(-1,2):
				for dx in range(-1,2):
					var nx := x+dx; var ny := y+dy
					if nx < 0 or ny < 0 or nx >= w or ny >= h: continue
					var next := ny*w+nx
					if seen[next] == 1: seen[next] = 2; queue.append(next)
		largest = maxi(largest,queue.size())
	return total-largest

func layer_is_original_pixels(layer: Texture2D, source: Texture2D) -> bool:
	var part := layer.get_image(); var original := source.get_image()
	if part == null or original == null: return false
	if part.is_compressed(): part.decompress()
	if original.is_compressed(): original.decompress()
	if part.get_size() != original.get_size(): return false
	for y in range(part.get_height()):
		for x in range(part.get_width()):
			var pixel := part.get_pixel(x,y)
			if pixel.a > 0.0 and not pixel.is_equal_approx(original.get_pixel(x,y)):
				return false
	return true


func padded_source_fidelity(layer: Texture2D, original: Texture2D, added_hand: bool) -> bool:
	# Padded knife retains every original arm pixel. The restored free hand may
	# extend into transparent portrait pixels but must preserve 99% of the arm.
	var part := layer.get_image(); var base := original.get_image()
	if part == null or base == null: return false
	if part.is_compressed(): part.decompress()
	if base.is_compressed(): base.decompress()
	var pad := 40
	if part.get_size() != base.get_size() + Vector2i.ONE * pad * 2: return false
	var total := 0; var preserved := 0; var added := 0
	for y in range(base.get_height()):
		for x in range(base.get_width()):
			var before := base.get_pixel(x,y); var after := part.get_pixel(x+pad,y+pad)
			if before.a > 0.0:
				total += 1
				if before.is_equal_approx(after): preserved += 1
				if after.a + 0.001 < before.a: return false
			elif after.a > 0.0: added += 1
	return total > 0 and float(preserved) / float(total) >= (0.99 if added_hand else 0.99999) and (not added_hand or added > 0)

func _run() -> void:
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["","/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing test outside its disposable user-data root"); quit(1); return
	var gs = root.get_node("GameState")
	gs.sound_enabled = false; gs.haptics_enabled = false
	var standard := Rig.new(); root.add_child(standard); standard.setup("standard","player"); standard.set_process(false)
	standard.set_moving(true); standard._process(0.11)
	var walking := rotations(standard)
	standard.play_anim("attack",true); standard._process(0.075)
	var attacking := rotations(standard)
	check(is_zero_approx(walking[1]) and is_zero_approx(attacking[1]) and not is_equal_approx(walking[0],attacking[0]), "Standard rotates its upper body without artificially bending its elbow")
	var weapon_combinations := 0
	for id in Choice.SUPERIOR_LOOKS:
		var actor := Rig.new(); root.add_child(actor); actor.setup(id,"player"); actor.set_process(false)
		var body := actor.visual.get_node("ReferenceBody") as Sprite2D
		var knife := actor.superior_knife_arm
		var free := actor.superior_free_arm
		var folder := "res://assets/characters/superior-rig-v7/%s/" % Choice.limb_set(id)
		var new_folder := "res://assets/characters/superior-rig-v13/%s/" % Choice.limb_set(id)
		check(body.texture.resource_path == Choice.portrait_path(id) and knife.texture.resource_path == new_folder + "knife.png" and free.texture.resource_path == new_folder + "free.png", id + " uses the new head and corresponding articulated arms")
		check(knife != free and knife.material == actor.superior_material and free.material == actor.superior_free_material, id + " animates two distinct complete arms")
		for layer in [body,knife,free]:
			check(detached_alpha_pixels(layer.texture) == 0, id + " layer " + layer.name + " has no detached alpha pieces")
		check(layer_is_original_pixels(body.texture,Choice.portrait(id)), id + " head matches its portrait")
		check(padded_source_fidelity(knife.texture,load(folder+"knife.png"),false), id + " knife arm preserves its original pixels with padding")
		check(padded_source_fidelity(free.texture,load(folder+"free.png"),true), id + " free arm preserves the source and adds a connected hand")
		check(actor.knife_elbow.get_parent() == actor.knife_shoulder and actor.wrist.get_parent() == actor.knife_elbow and actor.free_pivot.get_parent() == actor.free_shoulder, id + " retains its moving joints")
		check(actor.weapon_art.get_parent() == actor.wrist and knife.get_index() > actor.knife_elbow.get_index(), id + " draws the hand over the independently selected weapon")
		actor.set_moving(true); actor._process(0.11)
		var walk_pose := rotations(actor)
		check(is_equal_approx(walk_pose[0],walking[0]) and is_equal_approx(walk_pose[1],walking[1]) and is_equal_approx(walk_pose[2],walking[2]) and is_equal_approx(walk_pose[3],walking[3]-deg_to_rad(8.0)) and is_equal_approx(walk_pose[4],walking[4]), id + " uses Standard's independent walking angles, with a separated neutral free hand")
		check(actor.leg_a.visible and actor.leg_b.visible and actor.ankle_a.visible and actor.ankle_b.visible and actor.leg_art_a.texture.resource_path.begins_with(new_folder), id + " displays its own coordinated legs and feet")
		actor.play_anim("attack",true); actor._process(0.075)
		var attack_pose := rotations(actor)
		check(is_equal_approx(attack_pose[0],attacking[0]) and is_equal_approx(attack_pose[1],attacking[1]) and is_equal_approx(attack_pose[2],attacking[2]) and is_equal_approx(attack_pose[3],attacking[3]-deg_to_rad(8.0)) and is_equal_approx(attack_pose[4],attacking[4]), id + " uses Standard's independent attack angles")
		check(is_equal_approx(float(actor.superior_material.get_shader_parameter("bend_angle")),actor.knife_elbow.rotation) and is_equal_approx(float(actor.superior_free_material.get_shader_parameter("hand_angle")),actor.free_pivot.rotation), id + " passes actual joint rotations to each continuous layer")
		var elbow := (Vector2(571.0,244.8)-actor.SUPERIOR_ART_ORIGIN)/actor.SUPERIOR_ART_SCALE + Vector2.ONE*actor.SUPERIOR_ART_PADDING
		var hand := (actor.wrist_anchor-actor.SUPERIOR_ART_ORIGIN)/actor.SUPERIOR_ART_SCALE + Vector2.ONE*actor.SUPERIOR_ART_PADDING
		var expected := elbow + (hand-elbow).rotated(actor.knife_elbow.rotation)
		var image := knife.texture.get_image()
		check(image.get_pixelv(Vector2i(roundi(hand.x),roundi(hand.y))).a > 0.5, id + " original gripping fist is opaque")
		for weapon in Choice.WEAPONS:
			actor.set_knife(weapon); weapon_combinations += 1
			var g: Array = Meta.WEAPON_GRIP[weapon]
			var grip := Vector2(float(g[0]),float(g[1]))
			var actual: Vector2 = knife.to_local(actor.weapon_art.to_global(grip))
			check(actual.distance_to(expected) < 0.04, id + "/" + weapon + " grip follows the bent gripping fist during attack")
		actor.free()
	standard.free()

	var Level = load("res://scripts/game/level.gd")
	var group_count := 0; var prop_levels := 0; var open_levels := 0; var covers := 0
	for n in range(1,101):
		var map = Level.new(); map._load_level(n); map._build_grid(); map._build_walkable_regions()
		var blockers: Array = map.blocking_rects.duplicate(); var guard_blockers: Array = map.guard_blocking_rects.duplicate()
		map._build_grass()
		check(map.grass_groups.size() in [2,3], "level %d has two or three compact patches" % n)
		var has_prop := false; var has_open := false
		for group: Dictionary in map.grass_groups:
			group_count += 1
			var box: Rect2 = group.bounds
			check(WholeGrass.valid_group(group), "level %d patch is a complete 4x4, 1x3 or 2x3 whole-grass rectangle" % n)
			check(WholeGrass.wall_free(map,box) and not box.has_point(map.player_pos), "level %d patch stays off walls and the spawn" % n)
			if int(group.prop_index) >= 0:
				has_prop = true
				var prop: Rect2 = map.crate_rects[int(group.prop_index)]
				check(WholeGrass.shares_edge(box,prop), "level %d prop patch is flush with its prop" % n)
				var seam_world := World.new()
				var bridge: Rect2 = seam_world._grass_prop_underlay(box,prop)
				check(bridge.has_area() and prop.encloses(bridge) and box.intersects(bridge,true), "level %d visual grass underlay closes the real prop edge without adding tiles" % n)
				seam_world.free()
			else:
				has_open = true
				check(map._gallery_clear_of_props(box), "level %d open patch is separate from props" % n)
		if has_prop: prop_levels += 1
		if has_open: open_levels += 1
		check(map.blocking_rects == blockers and map.guard_blocking_rects == guard_blockers, "level %d leaves player and guard physics untouched" % n)
		var world := World.new(); world.setup(map,true)
		var same := true
		for cover: Rect2 in map.wall_rects + map.crate_rects:
			covers += 1
			if world._cover_top_rect(cover) != cover: same = false
		check(same, "level %d cover displays at unchanged collision footprints" % n)
		world.free(); map.free()
	check(prop_levels == 100 and open_levels >= 20, "every level keeps prop-edge grass and open-floor grass remains where sampled locations fit")
	var probe = Level.new(); probe._load_level(8); probe._build_grid(); probe._build_walkable_regions()
	var world := World.new(); world.setup(probe,true)
	var sample := Rect2(probe.player_pos + Vector2(30,20),Vector2(64,64))
	probe.player_velocity = Vector2.ZERO; var top_before := world._cover_top_rect(sample)
	probe.player_pos += Vector2(40,20); probe.player_velocity = Vector2(180,50)
	var top_after := world._cover_top_rect(sample)
	check(top_before == sample and top_after == sample and not probe.has_method("_refresh_prop_depth"), "cover geometry is independent of player position and velocity")
	world.free(); probe.free()
	print("REPAIRED RIG / COMPLETE GRASS / STABLE COVER: ",checks," checks, ",failures," failures; ",group_count," patches, ",prop_levels," prop levels, ",covers," unchanged cover footprints, ",weapon_combinations," Superior/weapon combinations")
	quit(1 if failures else 0)
