extends SceneTree
## Synthetic accounts only: the selected Standard artwork, real joints,
## independent weapon grip, portrait, and menu/game/result integration.
const Choice := preload("res://scripts/game/ten_character_selection.gd")
const Meta := preload("res://scripts/game/ten_character_art_meta.gd")
const Rig := preload("res://scripts/game/ten_character_player.gd")
const Result := preload("res://scripts/ui/level_result.gd")
var checks := 0
var failures := 0
var rect_cache := {}

func _init() -> void: call_deferred("_run")
func check(ok: bool, name: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 60: printerr("FAIL ",name)
func vec(a: Array) -> Vector2: return Vector2(float(a[0]),float(a[1]))
func bounds(view: CanvasItem, sprite: Sprite2D) -> Rect2:
	var tex: Texture2D = sprite.texture
	if not rect_cache.has(tex.resource_path): rect_cache[tex.resource_path] = tex.get_image().get_used_rect()
	var used: Rect2i = rect_cache[tex.resource_path]
	var start := Vector2(used.position) + sprite.offset
	if sprite.centered: start -= tex.get_size()*0.5
	var t: Transform2D = view.get_global_transform().affine_inverse()*sprite.get_global_transform()
	var points := [t*start,t*(start+Vector2(used.size.x,0)),t*(start+Vector2(0,used.size.y)),t*(start+Vector2(used.size))]
	var box := Rect2(points[0],Vector2.ZERO)
	for p in points: box=box.expand(p)
	return box
func all_parts(actor: Node2D) -> Array:
	return [actor.visual.get_node("ReferenceBody"), actor.standard_knife_arm, actor.standard_free_arm, actor.leg_a.get_node("StandardBootArt"), actor.leg_b.get_node("StandardBootArt"), actor.weapon_art]
func parts_inside(preview: Control) -> bool:
	var space := Rect2(Vector2.ZERO, preview.size).grow(0.2)
	for part in all_parts(preview.rig):
		if not space.encloses(bounds(preview,part)): return false
	return true
func _run() -> void:
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	var userdir := OS.get_user_data_dir().simplify_path()
	if sandbox in ["", "/"] or not userdir.begins_with(sandbox + "/"):
		printerr("Refusing test outside disposable user data"); quit(1); return
	var gs = root.get_node("GameState")
	gs.sound_enabled=false; gs.haptics_enabled=false
	gs.cash=1701; gs.gems=37; gs.keys_collected=2
	gs.standard_unlocks={"standard":true}; gs.weapon_unlocks={"energy_sword":true}
	check(gs.save_game(), "synthetic economy saved")
	var original_save := FileAccess.get_file_as_string(gs.SAVE_PATH)
	var original_unlocks: Dictionary = gs.standard_unlocks.duplicate(true)
	var portrait: Texture2D = Choice.portrait("standard")
	check(Choice.portrait_path("standard") == "res://assets/characters/standard11/portrait.png" and portrait != null, "selected Standard portrait loads")
	check(Choice.portrait_path("shadow") == "res://assets/characters/ten-character-update/shadow/portrait.png", "other portrait path unchanged")
	var image := portrait.get_image()
	check(image.get_size() == Vector2i(512,512), "mobile-sized supplied portrait")
	check(image.get_pixel(0,0).a < 0.01 and image.get_pixel(315,135).a < 0.01, "outer backdrop and enclosed background gap transparent")
	check(image.get_pixel(250,310).a > 0.99 and image.get_pixel(250,310).r > 0.45, "pale hair remains present")
	check(is_equal_approx(Choice.speed_multiplier("standard"),1.0) and is_equal_approx(Choice.health_multiplier("standard"),1.0), "standard stats remain unchanged")
	check(vec(Meta.HAND_GRIP_CENTRES.red_scarf).is_equal_approx(Vector2(514,366)), "legacy red scarf metadata remains intact")
	var actor := Rig.new(); root.add_child(actor); actor.setup("standard","player"); actor.set_process(false)
	check(actor.current_look == "standard", "stable Standard ID")
	check(actor.visual.get_node("ReferenceBody").texture.resource_path.ends_with("/standard11/body.png"), "selected body in rig")
	check(actor.standard_knife_arm.texture.resource_path.ends_with("/standard11/knife.png") and actor.standard_free_arm.texture.resource_path.ends_with("/standard11/free.png"), "both selected arms are separate")
	check(actor.leg_a.get_node("StandardBootArt").texture.resource_path.ends_with("/standard11/boot_a.png") and actor.leg_b.get_node("StandardBootArt").texture.resource_path.ends_with("/standard11/boot_b.png"), "both authentic boots are separate")
	check(actor.leg_a.visible and actor.leg_b.visible and not actor.leg_art_a.visible and not actor.leg_art_b.visible and not actor.ankle_a.visible and not actor.ankle_b.visible, "idle keeps its own boots and hides foreign fragments")
	var toe: Image = actor.leg_a.get_node("StandardBootArt").texture.get_image()
	check(toe.get_pixel(80,235).a > 0.5, "occluded forward boot has a continuous rounded tip when the hand moves")
	check(actor.knife_elbow.get_parent()==actor.knife_shoulder and actor.wrist.get_parent()==actor.knife_elbow, "elbow and wrist remain articulated")
	check(actor.wrist.get_node("HandArt").texture.resource_path.ends_with("/standard11/hand_overlay.png") and actor.weapon_art.get_index() < actor.wrist.get_node("HandArt").get_index(), "weapon handle lies behind the supplied glove")
	check(actor.knife_elbow.get_index() < actor.standard_knife_arm.get_index(), "whole deforming arm is in front of the selected handle")
	var hand: Sprite2D = actor.wrist.get_node("HandArt")
	check(hand.texture.get_image().get_pixel(40,40).a > 0.99, "glove is opaque at the actual grip")
	actor.set_moving(true)
	var last_a := 0.0
	var has_stride := false
	for frame in range(20):
		actor._process(0.05)
		if frame > 0 and not is_equal_approx(actor.leg_a.rotation,last_a): has_stride=true
		last_a=actor.leg_a.rotation
		check(is_equal_approx(actor.leg_a.rotation,-actor.leg_b.rotation), "opposing original boots in walk %d" % frame)
		check(is_equal_approx(float(actor.standard_material.get_shader_parameter("bend_angle")),actor.knife_elbow.rotation) and is_equal_approx(float(actor.standard_free_material.get_shader_parameter("hand_angle")),actor.free_pivot.rotation), "live shoulder/hand shader pose %d" % frame)
		var elbow := (Vector2(638,87)-actor.STANDARD_ART_ORIGIN)/actor.STANDARD_ART_SCALE
		var fist := (actor.wrist_anchor-actor.STANDARD_ART_ORIGIN)/actor.STANDARD_ART_SCALE
		var expected := elbow+(fist-elbow).rotated(actor.knife_elbow.rotation)
		for weapon in Choice.WEAPONS:
			actor.set_knife(weapon)
			var grip := vec(Meta.WEAPON_GRIP[weapon])
			var handle_global: Vector2 = actor.weapon_art.to_global(grip)
			var actual: Vector2 = actor.standard_knife_arm.to_local(handle_global)
			check(actual.distance_to(expected)<0.04 and hand.to_local(handle_global).distance_to(Vector2(40,40))<0.04, "%s handle follows bent fist frame %d" % [weapon,frame])
	check(has_stride,"boots actually animate across the walk cycle")
	actor.play_anim("attack",true);actor._process(0.075)
	check(absf(actor.knife_elbow.rotation)>0.15 and absf(actor.knife_shoulder.rotation)>0.04, "real Standard shoulder and elbow attack")
	check(is_equal_approx(float(actor.standard_material.get_shader_parameter("bend_angle")),actor.knife_elbow.rotation), "attack bends supplied arm")
	check(FileAccess.get_file_as_string(gs.SAVE_PATH)==original_save and gs.standard_unlocks==original_unlocks and gs.cash==1701 and gs.gems==37 and gs.keys_collected==2, "rendering and 400 weapon/pose combinations do not mutate save or ownership")
	actor.free()
	check(Choice.save_selection("standard","energy_sword"), "synthetic Standard selection saved")
	var home: Control=load("res://scenes/home/home.tscn").instantiate();root.add_child(home);current_scene=home
	await process_frame;await process_frame
	check(home.card_art.rig.current_look=="standard" and home.card_art.rig.moving, "home runs selected Standard")
	var previews := [home.card_art]
	home._open_assassins();await process_frame;await process_frame
	var standard_card=home.find_child("LookCard_standard",true,false)
	check(standard_card!=null,"Standard remains in character selection")
	var card_preview=standard_card.find_child("RunningCharacterWithEquippedWeapon",true,false)
	check(card_preview!=null and card_preview.rig.current_look=="standard", "character card runs selected Standard")
	previews.append(card_preview)
	for preview in previews:
		preview.rig.set_process(false)
		for weapon in Choice.WEAPONS:
			preview.rig.set_knife(weapon)
			for frame in range(12):
				preview.rig._process(0.05)
				check(parts_inside(preview), "%s/%s frame %d keeps entire actor and weapon in view" % [preview.name,weapon,frame])
	home._close_overlay();await process_frame
	gs.start_level(1);await process_frame;await process_frame
	var level=current_scene
	check(level.player_rig.current_look=="standard" and level.player_rig.current_weapon=="energy_sword", "gameplay receives equipped Standard rig")
	for won in [true,false]:
		var result := Result.new()
		result.setup({"won":won,"look":"standard","level":1},[])
		root.add_child(result)
		var portrait_control: TextureRect = result.find_child("SelectedCharacter",true,false)
		check(portrait_control!=null and portrait_control.texture.resource_path==Choice.portrait_path("standard"), "win/loss uses selected portrait %s" % won)
		result.free()
	print("STANDARD CHARACTER 11: ",checks," checks, ",failures," failures; 400 pose/weapon grips and 480 whole-figure menu frames")
	quit(1 if failures else 0)
