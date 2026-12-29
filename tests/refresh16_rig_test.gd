extends SceneTree
## Deterministic transform, art and save tests with disposable synthetic data.
const Choice := preload("res://scripts/game/ten_character_selection.gd")
const Rig := preload("res://scripts/game/ten_character_player.gd")
const Meta := preload("res://scripts/game/ten_character_art_meta.gd")
var checks := 0
var failures := 0

func _init() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 100: printerr("FAIL: ", message)
func approximately(a: float, b: float, tolerance: float = 0.001) -> bool:
	return absf(a - b) <= tolerance
func point(v: Array) -> Vector2:
	return Vector2(float(v[0]), float(v[1]))

func run() -> void:
	Choice.free_roster = true # Explicit free-preview fixture.
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing rig test outside disposable synthetic data"); quit(1); return
	var gs = root.get_node("GameState")
	gs.sound_enabled = false; gs.haptics_enabled = false
	gs.cash = 1234; gs.gems = 57; gs.keys_collected = 2
	gs.standard_unlocks = {"standard":true,"speed_10":true,"future_look":true}
	gs.weapon_unlocks = {"energy_sword":true}; gs.locker_board = {}
	check(gs.save_game(), "synthetic account saved")
	var main_before := FileAccess.get_file_as_string(gs.SAVE_PATH)
	check(Choice.ORIGINAL_LOOKS.size() == 10 and Choice.FREE_ADDED_LOOKS.size() == 2 and Choice.LOOKS.size() == 12 and Choice.SUPERIOR_LOOKS.size() == 18, "two free Standards extend the original roster without removing Superior characters")
	# The handle stays fixed through each weapon's individual motion curve.
	var arcs := {}
	var tester := Rig.new()
	root.add_child(tester)
	tester.setup("piper")
	tester.set_process(false)
	for weapon in Choice.WEAPONS:
		tester.revive()
		tester.set_knife(weapon)
		tester.play_anim("attack", true)
		var samples := PackedFloat32Array()
		for frame in range(12):
			tester._process(0.025)
			samples.append(tester.weapon_art.rotation)
			var handle := point(Meta.WEAPON_GRIP[weapon])
			check(tester.weapon_art.to_global(handle).distance_to(tester.wrist.global_position) < 0.01, weapon + " remains in fist during attack")
		arcs[str(samples)] = true
	check(arcs.size() == 25, "each weapon has its own attack motion")
	tester.free()
	check(Choice.gallery_superiors().size() == 22, "22 active champions")
	for id in Choice.gallery_superiors():
		var speed := Choice.speed_multiplier(id)
		var health := Choice.health_multiplier(id)
		check(maxf(speed, health) > 1.30 and minf(speed, health) == 1.0, id + " specializes above Standard bonuses")
	for free_id in Choice.ACTIVE_STANDARDS + Choice.SUPERIOR_LOOKS + Choice.NEW_CHAMPIONS:
		check(Choice.save_selection(free_id, "energy_sword") and Choice.read_selection().look == free_id, free_id + " free access persists")
	check(FileAccess.get_file_as_string(gs.SAVE_PATH) == main_before, "temporary access never changes permanent ownership")
	var profiles := []
	for slot in Choice.NEW_SKINS.keys() + Choice.SCOUTS.keys() + Choice.CHAMPIONS:
		var live := Rig.new()
		root.add_child(live)
		live.setup_equipped(slot)
		live.set_process(false)
		if Choice.SCOUTS.has(slot) or Choice.CHAMPIONS.has(slot):
			check(live.part_head16.texture == Choice.portrait(slot), slot + " has its own head artwork")
		else:
			check(live.part_body16.texture.resource_path.ends_with("/" + str(Choice.NEW_SKINS[slot]) + "/Body.png"), slot + " uses its new costume")
		live.set_moving(true)
		live._process(0.11)
		check(live.pose16.stride_phase > 1.56 and live.pose16.stride_phase < 1.58, slot + " slower full-speed cycle")
		live.revive()
		live.play_anim("attack", true)
		live._process(0.15)
		var arm := live.knife_arm16
		if Rig.SPECIAL_ARMS.has(slot):
			check(arm.texture.resource_path.ends_with("/%s.png" % Rig.SPECIAL_ARMS[slot][0]), slot + " uses dedicated hand anatomy")
		check(arm.shaped and not profiles.has(arm.rest), slot + " has a distinct arm silhouette")
		profiles.append(arm.rest)
		check(arm.visible and arm.to_global(arm.polygon[arm.uv.find(arm.grip)]).distance_to(live.wrist.global_position) < 0.001, slot + " weapon follows the new glove")
		live.free()
	for id in Choice.FREE_ADDED_LOOKS:
		check(gs.is_standard_unlocked(id) and Choice._saved_standard_unlocked(id), id + " is free even with an explicit old ownership dictionary")
		check(int(Choice.STANDARD_COSTS[id]) == 0 and Choice.bonus_label(id) == "NO BONUS" and Choice.speed_multiplier(id) == 1.0 and Choice.health_multiplier(id) == 1.0, id + " has no price or invented stat bonuses")
		check(Choice.save_selection(id, "energy_sword") and Choice.read_selection().look == id, id + " saves and reloads as selected")
		check(FileAccess.get_file_as_string(gs.SAVE_PATH) == main_before and gs.cash == 1234 and gs.gems == 57 and gs.keys_collected == 2, id + " selection does not rewrite or charge the main save")

	for id in Choice.ALL_LOOKS:
		var actor := Rig.new()
		root.add_child(actor)
		actor.setup(id, "player")
		actor.set_process(false)
		check(actor.current_look == id and actor.pose16 != null and actor.pose16.get_script().resource_path.ends_with("/procedural_pose16.gd"), id + " uses the one shared controller")
		check(actor.leg_a.visible and actor.leg_b.visible and actor.ankle_a.visible and actor.ankle_b.visible, id + " keeps both feet present")
		var left_before: Vector2 = actor.leg_a.position
		var right_before: Vector2 = actor.leg_b.position
		var left_scale: Vector2 = actor.leg_art_a.scale
		var right_scale: Vector2 = actor.leg_art_b.scale
		var torso: Node2D = actor.part_body16 if Rig.PARTS16.has(id) else actor.visual.get_node("ReferenceBody")
		var torso_scale: Vector2 = torso.scale
		actor.set_moving(false)
		actor._process(0.75)
		check(actor.leg_a.position.is_equal_approx(left_before) and actor.leg_b.position.is_equal_approx(right_before), id + " idle feet stay stationary")
		check(approximately(torso.scale.x / torso_scale.x, 1.02, 0.001) and approximately(torso.scale.y / torso_scale.y, 1.02, 0.001), id + " idle breath is a uniform two percent at 0.75 seconds")
		actor._process(0.75)
		check(approximately(torso.scale.x / torso_scale.x, 1.0, 0.001) and approximately(torso.scale.y / torso_scale.y, 1.0, 0.001), id + " breathing returns to neutral after 1.5 seconds")
		actor.revive()
		actor.set_motion(0.5, 1.0)
		actor.pose16.stride_phase = 0.0
		actor._process(0.66 * 0.25)
		var left_offset: Vector2 = actor.leg_a.position - left_before
		var right_offset: Vector2 = actor.leg_b.position - right_before
		if Rig.PARTS16.has(id):
			var neck := torso.to_local(actor.part_head16.global_position)
			check(neck.y > 10.0 and approximately(actor.part_head16.rotation - torso.rotation, deg_to_rad(3.0)), id + " head shifts with the step and counters shoulder rotation")
		var walk_reach := 0.245 if Rig.PARTS16.has(id) else 0.075
		check(approximately(absf(left_offset.x), actor.pose16.length * walk_reach, 0.05) and left_offset.is_equal_approx(-right_offset), id + " walk feet alternate at the correct stride length")
		check(actor.leg_art_a.scale.is_equal_approx(left_scale) and actor.leg_art_b.scale.is_equal_approx(right_scale), id + " foot art is not stretched during walking")
		check(absf(torso.rotation - float(actor.pose16.upper_rotations[0 if not Rig.PARTS16.has(id) else 1])) <= deg_to_rad(4.01), id + " walking twist remains within four degrees")
		actor.pose16.stride_phase = 0.0
		actor.set_motion(1.0, 1.0)
		actor._process(0.44 * 0.25)
		check(approximately(actor.pose16.stride_phase, PI * 0.5, 0.001), id + " run quarter cycle takes 0.11 seconds")
		if Rig.PARTS16.has(id):
			var span := 669.0 if id == "piper" else 708.0
			check(approximately(actor.visual.scale.x * span, 26.0), id + " normalized shoulder width")
			check(approximately(actor.leg_a.position.x - left_before.x, 156.0) and approximately(actor.leg_b.position.x - right_before.x, -156.0), id + " full stride clears torso")
			var grip_local: Vector2 = torso.to_local(actor.wrist.global_position) - actor.part_body16.offset
			check(Rect2(405, 382, 60, 62).has_point(grip_local), id + " right glove holds weapon in motion")
		actor.set_motion(0.0, 1.0)
		actor._process(0.2)
		check(actor.leg_a.position.is_equal_approx(left_before) and actor.leg_b.position.is_equal_approx(right_before), id + " smoothly returns the feet to idle")
		actor.revive()
		var elbow_neutral := actor.knife_elbow.rotation if is_instance_valid(actor.knife_elbow) else 0.0
		var wrist_neutral := actor.wrist.rotation
		if Rig.PARTS16.has(id):
			check(approximately(actor.part_head16.rotation, torso.rotation), id + " head settles on stop")
		actor.play_anim("attack", true)
		actor._process(0.05)
		check(not actor.pose16.slash.visible, id + " preparation precedes the slash")
		if Rig.PARTS16.has(id):
			check(torso.to_local(actor.wrist.global_position).x < Rig.PARTS16[id].weapon_anchor.x - 10.0, id + " knife draws back")
		actor._process(0.081)
		check(actor.pose16.slash.visible and approximately(absf(torso.rotation - float(actor.pose16.upper_rotations[0 if not Rig.PARTS16.has(id) else 1])), deg_to_rad(25), 0.002), id + " impact has a curved slash and approximately 25 degree upper-body rotation")
		if Rig.PARTS16.has(id):
			var arm := actor.knife_arm16
			var index := arm.uv.find(arm.grip)
			check(arm.visible and index >= 0 and arm.to_global(arm.polygon[index]).distance_to(actor.wrist.global_position) < 0.001, id + " knife follows the moving fist")
			check(torso.to_local(actor.wrist.global_position).x > Rig.PARTS16[id].weapon_anchor.x + 80.0 and approximately(actor.wrist.rotation, 0.0), id + " knife extends forward at impact")
		if is_instance_valid(actor.knife_elbow):
			check(approximately(actor.knife_elbow.rotation, elbow_neutral) and approximately(actor.wrist.rotation, wrist_neutral), id + " does not animate or deform arms independently")
		actor._process(0.05)
		check(not actor.pose16.slash.visible, id + " slash ends after the impact window")
		actor._process(0.12)
		check(actor.state == "idle", id + " attack recovers by 0.30 seconds")
		if Rig.PARTS16.has(id):
			check(not actor.knife_arm16.visible and torso.to_local(actor.wrist.global_position).distance_to(Rig.PARTS16[id].weapon_anchor) < 0.001, id + " knife returns to neutral")
			actor.play_anim("attack", true)
			actor._process(0.15)
		actor.play_anim("hurt", true)
		actor._process(0.075)
		if Rig.PARTS16.has(id):
			check(not actor.knife_arm16.visible and torso.self_modulate.a == 1.0, id + " taking damage cancels the stab")
		check(actor.visual.modulate.g < 0.5 and actor.visual.modulate.r == 1.0, id + " damage flashes red")
		actor._process(0.075)
		check(actor.state == "idle" and actor.visual.modulate.is_equal_approx(Color.WHITE), id + " damage recovers at 0.15 seconds")
		var original_rotation: float = actor.pose16.base_visual_rotation
		actor.die(); actor._process(0.35)
		check(actor.dead and actor.state == "death" and not actor.moving and absf(actor.visual.rotation - original_rotation) > 0.3 and actor.visual.modulate.r < 0.8, id + " death stops, rotates and darkens")
		actor.revive()
		check(not actor.dead and actor.state == "idle" and approximately(actor.visual.rotation, original_rotation) and actor.visual.modulate.is_equal_approx(Color.WHITE), id + " same rig revives cleanly")
		if Rig.PARTS16.has(id):
			var config: Dictionary = Rig.PARTS16[id]
			var body := actor.part_body16 as Sprite2D
			var head := actor.part_head16 as Sprite2D
			var left := actor.part_left16 as Sprite2D
			var right := actor.part_right16 as Sprite2D
			check(body.texture.resource_path.ends_with("/" + id + "/Body.png") and head.texture.resource_path.ends_with("/" + id + "/Head.png"), id + " uses its own original body and head")
			check(left.texture == right.texture and left.texture.resource_path.ends_with("/" + id + "/Foot.png"), id + " reuses exactly its own foot twice")
			check(body.offset == -config.body_pivot and head.offset == -config.head_pivot and left.offset == -config.foot_pivot, id + " uses the supplied pixel pivots")
			check(not body.flip_h and not body.flip_v and not head.flip_h and not left.flip_h and not right.flip_h and body.scale.x > 0.0 and left.scale.x > 0.0, id + " never mirrors its artwork")
			check(left.get_index() < body.get_index() and right.get_index() < body.get_index() and body.get_index() < head.get_index() and actor.wrist.get_index() < body.get_index(), id + " feet and weapon draw behind the body and head")
			for weapon in Choice.WEAPONS:
				actor.set_knife(weapon)
				var grip: Vector2 = point(Meta.WEAPON_GRIP[weapon])
				check(actor.weapon_art.to_global(grip).distance_to(actor.wrist.to_global(Vector2.ZERO)) < 0.01, id + "/" + weapon + " grip stays at the holding-hand anchor")
		actor.queue_free()
	await process_frame
	print("REFRESH 16 SHARED RIG: ", checks, " checks; ", failures, " failures")
	quit(1 if failures > 0 else 0)
