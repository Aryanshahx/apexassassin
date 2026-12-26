extends SceneTree
const WholeGrass := preload("res://tests/whole_grass_helper.gd")
## POLISH-1: isolated synthetic saves only. Never touches a player's data.
const World := preload("res://scripts/game/world_backplate.gd")
const Meta := preload("res://scripts/game/ten_character_art_meta.gd")
var checks := 0
var failures := 0

func _init() -> void: call_deferred("_run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", message)

func flush_edge(a: Rect2, b: Rect2) -> bool:
	var overlap_x := minf(a.end.x,b.end.x) - maxf(a.position.x,b.position.x)
	var overlap_y := minf(a.end.y,b.end.y) - maxf(a.position.y,b.position.y)
	var vertical := overlap_y > 0.01 and (absf(a.end.x-b.position.x)<0.01 or absf(b.end.x-a.position.x)<0.01)
	var horizontal := overlap_x > 0.01 and (absf(a.end.y-b.position.y)<0.01 or absf(b.end.y-a.position.y)<0.01)
	return vertical or horizontal

func audio_sha256(stream: AudioStreamMP3) -> String:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(stream.data)
	return hash.finish().hex_encode()

func prepare_day(gs: Node, cash: int = 1000, gems: int = 200) -> void:
	gs.last_wheel_day = "2000-01-01"
	gs.cash = cash
	gs.gems = gems
	check(gs.save_game(), "synthetic daily wheel fixture saved")

func _run() -> void:
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing test outside declared disposable user data")
		quit(1); return
	# Resolve scripts that use autoloads only after the test tree is ready.
	var Wheel = load("res://scripts/ui/lucky_wheel.gd")
	var Level = load("res://scripts/game/level.gd")
	var Reward = load("res://scripts/ui/reward_collection.gd")
	var gs = root.get_node("GameState")
	var sfx = root.get_node("Sfx")
	gs.haptics_enabled = false
	gs.sound_enabled = true
	sfx.enabled = true
	gs.current_level = 19; gs.unlocked_level = 25
	gs.upgrades = {"speed":2,"health":3,"damage":1}
	gs.standard_unlocks = {"standard":true,"shadow":true}
	gs.superior_unlocks = {"crimson_blade":true}
	prepare_day(gs)
	var expected_prizes := [
		{"kind":"cash", "amount":50, "weight":22}, {"kind":"gems", "amount":10, "weight":18},
		{"kind":"cash", "amount":100, "weight":18}, {"kind":"gems", "amount":20, "weight":12},
		{"kind":"cash", "amount":150, "weight":12}, {"kind":"gems", "amount":30, "weight":8},
		{"kind":"cash", "amount":250, "weight":7}, {"kind":"gems", "amount":60, "weight":3},
	]
	check(gs.WHEEL_PRIZES == expected_prizes, "daily wheel amounts and weights stay unchanged")
	check(Wheel.SPIN_SOUND is AudioStreamMP3 and not Wheel.SPIN_SOUND.loop and absf(Wheel.SPIN_SOUND.get_length() - 3.683265) < 0.01, "supplied recording is a non-looping 3.683-second MP3")
	check(audio_sha256(Wheel.SPIN_SOUND) == "9696ad18821d107fcb57e235382eab3beb4062523b840da17f7daefebc6ad5cc", "spin audio bytes match the supplied recording")
	check(sfx.streams.has("hurt") and audio_sha256(sfx.streams.hurt) == "71d5a3d9c290f3e76973bc5ddf9b15109f118d929db382b8cf35d4f9e39e850e", "original damage recording remains byte-identical")
	check(sfx.streams.has("money_collection") and audio_sha256(sfx.streams.money_collection) == "af8a9ec4d8b718703980c28b58c851aacf515da9fc1e2d90ac592d1295d0ef76", "previous supplied collection recording remains byte-identical")
	check(absf(Wheel.SPIN_SECONDS - Wheel.SPIN_SOUND.get_length()) < 0.02, "wheel animation and supplied recording finish together")

	# Save failures must roll back BOTH the daily entitlement and the reward.
	var disk_before := FileAccess.get_file_as_string(gs.SAVE_PATH)
	var obstruction := ProjectSettings.globalize_path(gs.SAVE_PATH + ".tmp")
	check(DirAccess.make_dir_absolute(obstruction) == OK, "isolated save obstruction created")
	print("EXPECTING synthetic save errors: wheel rollback")
	check(gs.claim_wheel(0).is_empty() and gs.cash == 1000 and gs.gems == 200 and gs.last_wheel_day == "2000-01-01", "failed cash spin rolls back balances and daily entitlement")
	check(gs.claim_wheel(1).is_empty() and gs.cash == 1000 and gs.gems == 200 and gs.last_wheel_day == "2000-01-01", "failed diamond spin rolls back balances and daily entitlement")
	check(FileAccess.get_file_as_string(gs.SAVE_PATH) == disk_before, "failed claims leave the existing save bytes intact")
	var failed_wheel = Wheel.new(); root.add_child(failed_wheel); await process_frame
	failed_wheel._spin()
	check(not failed_wheel.spinning and not failed_wheel.spin_btn.disabled and failed_wheel.note_lbl.text.contains("Could not save"), "failed UI spin offers a retry rather than a false reward")
	check(not failed_wheel.spin_audio.playing and gs.cash == 1000 and gs.gems == 200 and gs.can_spin_wheel(), "failed spin plays no wheel recording and consumes nothing")
	failed_wheel.queue_free(); await process_frame
	check(DirAccess.remove_absolute(obstruction) == OK, "synthetic save obstruction removed")

	# All eight existing prizes are paid once, persisted and locked for the day.
	for i in range(expected_prizes.size()):
		prepare_day(gs)
		var p: Dictionary = gs.claim_wheel(i)
		var expected: Dictionary = expected_prizes[i]
		var expected_cash: int = 1000 + (int(expected.amount) if expected.kind == "cash" else 0)
		var expected_gems: int = 200 + (int(expected.amount) if expected.kind == "gems" else 0)
		check(p == expected and gs.cash == expected_cash and gs.gems == expected_gems, "segment %d awards the correct single prize" % i)
		check(not gs.can_spin_wheel() and gs.claim_wheel(i).is_empty(), "segment %d cannot be paid twice on one day" % i)
		gs.cash = 0; gs.gems = 0; gs.load_game()
		check(gs.cash == expected_cash and gs.gems == expected_gems and not gs.can_spin_wheel(), "segment %d reward and daily lock survive reload" % i)
	check(gs.current_level == 19 and gs.unlocked_level == 25 and gs.upgrades == {"speed":2,"health":3,"damage":1} and gs.is_standard_unlocked("shadow") and gs.is_superior_unlocked("crimson_blade"), "wheel saves preserve level, upgrades and ownership")

	# The prize is committed before animation: closing during a spin is safe.
	prepare_day(gs)
	gs.sound_enabled = true; sfx.enabled = true
	var interrupted = Wheel.new(); root.add_child(interrupted); await process_frame
	interrupted._spin()
	var chosen: int = interrupted.win_index
	var chosen_prize: Dictionary = expected_prizes[chosen]
	var committed_cash: int = 1000 + (int(chosen_prize.amount) if chosen_prize.kind == "cash" else 0)
	var committed_gems: int = 200 + (int(chosen_prize.amount) if chosen_prize.kind == "gems" else 0)
	check(interrupted.spinning and interrupted.spin_btn.disabled and not gs.can_spin_wheel(), "a successful spin immediately saves and locks the daily prize")
	check(interrupted.spin_audio.playing and interrupted.spin_audio.stream.resource_path == "res://assets/audio/wheel_spin.mp3", "the supplied spin recording starts with sound enabled")
	var audio: AudioStreamPlayer = interrupted.spin_audio
	interrupted._close()
	check(not audio.playing, "closing mid-spin immediately stops the recording")
	await process_frame
	gs.cash = 0; gs.gems = 0; gs.load_game()
	check(not is_instance_valid(interrupted) and gs.cash == committed_cash and gs.gems == committed_gems and not gs.can_spin_wheel(), "closing mid-spin retains exactly the saved reward")
	var locked = Wheel.new(); root.add_child(locked); await process_frame
	check(locked.spin_btn.disabled, "reopening on the same day cannot start another spin")
	locked._spin()
	check(not locked.spinning and gs.cash == committed_cash and gs.gems == committed_gems, "repeated input cannot duplicate the reward")
	locked.queue_free(); await process_frame

	# A direct scene removal (without the close button) is also safe, and
	# changing the existing sound setting stops the dedicated player.
	prepare_day(gs)
	gs.sound_enabled = true; sfx.enabled = true
	var muted = Wheel.new(); root.add_child(muted); await process_frame
	muted._spin(); check(muted.spin_audio.playing, "sound starts for a second synthetic spin")
	gs.sound_enabled = false; muted._process(0.016)
	check(not muted.spin_audio.playing, "turning sound off during a spin stops the recording")
	var after_cash: int = gs.cash; var after_gems: int = gs.gems
	muted.queue_free(); await process_frame
	gs.cash = 0; gs.gems = 0; gs.load_game()
	check(gs.cash == after_cash and gs.gems == after_gems and not gs.can_spin_wheel(), "scene destruction cannot lose or duplicate a committed prize")

	prepare_day(gs)
	gs.sound_enabled = false; sfx.enabled = true
	var silent = Wheel.new(); root.add_child(silent); await process_frame
	silent._spin()
	check(silent.spinning and not silent.spin_audio.playing, "sound-off setting suppresses the spin recording")
	silent.queue_free(); await process_frame

	# Exercise the full real-time tween from a nonzero angle, including landing.
	prepare_day(gs)
	gs.sound_enabled = true; sfx.enabled = false
	var landed = Wheel.new(); root.add_child(landed); await process_frame
	landed.angle = 0.7; landed._spin()
	check(landed.spinning and not landed.spin_audio.playing, "globally muted spin animates without playing audio")
	var prize_cash: int = gs.cash; var prize_gems: int = gs.gems
	await create_timer(Wheel.SPIN_SECONDS + 0.25).timeout
	var expected_angle := fposmod(-(float(landed.win_index) + 0.5) * TAU / float(expected_prizes.size()), TAU)
	check(not landed.spinning and absf(angle_difference(landed.angle,expected_angle)) < 0.001, "the selected prize lands under the pointer")
	check(not landed.result_lbl.text.is_empty() and landed.spin_btn.disabled and not landed.spin_audio.playing, "landing displays the saved prize and stops the recording")
	landed._landed()
	check(gs.cash == prize_cash and gs.gems == prize_gems, "duplicate landing callback cannot pay twice")
	landed.queue_free(); await process_frame

	# Exactly the three whole-unit shapes, at most two sizes per level; each
	# level keeps a flush prop-edge patch and safe open locations are retained.
	var shape_counts := {"4x4":0,"1x3":0,"2x3":0}
	var prop_patches := 0; var gallery_patches := 0
	for n in range(1,101):
		var lv = Level.new(); lv._load_level(n); lv._build_grid(); lv._build_walkable_regions()
		var blockers: Array = lv.blocking_rects.duplicate(); var guard_blockers: Array = lv.guard_blocking_rects.duplicate()
		lv._build_grass()
		var seen := {}; var has_prop := false; var has_gallery := false
		check(lv.grass_groups.size() in [2,3], "level %d keeps two or three patches" % n)
		for patch: Dictionary in lv.grass_groups:
			var b: Rect2 = patch.bounds
			var shape := Vector2i(patch.shape)
			var key := "%dx%d" % [shape.x,shape.y]
			check(WholeGrass.valid_group(patch), "level %d has a complete allowed four-tile-unit patch" % n)
			if shape_counts.has(key): shape_counts[key] += 1
			seen[key] = true
			if int(patch.prop_index) >= 0:
				has_prop = true; prop_patches += 1
				var prop: Rect2 = lv.crate_rects[int(patch.prop_index)]
				check(flush_edge(b,prop) and not b.intersects(prop,false), "level %d prop-side grass touches the collision edge with no gap" % n)
				var world := World.new()
				var underlay: Rect2 = world._grass_prop_underlay(b,prop)
				check(underlay.has_area() and prop.encloses(underlay) and b.intersects(underlay,true), "level %d underlay closes the transparent prop-art seam" % n)
				world.free()
			else:
				has_gallery = true; gallery_patches += 1
				check(bool(patch.gallery) and lv._gallery_clear_of_props(b) and not lv._grass_has_narrow_prop_gap(b), "level %d open-floor grass is separated from props" % n)
		check(seen.size() <= 2, "level %d uses at most two different grass sizes" % n)
		check(has_prop, "level %d retains a flush prop-edge patch" % n)
		check(lv.blocking_rects == blockers and lv.guard_blocking_rects == guard_blockers, "level %d leaves physics and guard blockers unchanged" % n)
		lv.free()
	check(shape_counts["4x4"] > 0 and shape_counts["1x3"] > 0 and shape_counts["2x3"] > 0 and gallery_patches >= 20, "all three grass sizes and intentional open-floor patches appear across the campaign")

	# Cutouts retain real grip anchors, remove sampled exterior halo areas and
	# continue to load in both the menu and independent hand rigs.
	var halo_points := {
		"energy_sword":Vector2i(28,82), "flame_sword":Vector2i(57,91), "hammer":Vector2i(269,101),
		"lightning_blade":Vector2i(228,147), "magic_staff":Vector2i(170,91), "plasma_blade":Vector2i(48,98),
		"scythe":Vector2i(311,149), "shadow_blade":Vector2i(54,107), "spear":Vector2i(175,38),
		"toxic_blade":Vector2i(66,101), "trident":Vector2i(105,94),
	}
	for id in halo_points:
		var tex := load("res://assets/characters/arsenal-20/%s-grip.png" % id) as Texture2D
		var icon := load("res://assets/characters/arsenal-20/%s-icon.png" % id) as Texture2D
		check(tex != null and icon != null, id + " revised artwork loads")
		if tex == null: continue
		var image := tex.get_image()
		if image.is_compressed(): image.decompress()
		var anchor: Array = Meta.WEAPON_GRIP[id]
		check(image.get_pixel(roundi(anchor[0]),roundi(anchor[1])).a > 0.90, id + " retains the original opaque handle anchor")
		check(image.get_pixelv(halo_points[id]).a < 0.02, id + " has no sampled exterior glow")

	# Home values stay complete and non-overlapping, while all three resource
	# images and both collection paths have visibly larger money artwork.
	root.size = Vector2i(360,640)
	gs.cash = 123456789; gs.gems = 987654321; gs.keys_collected = 2
	var home = load("res://scenes/home/home.tscn").instantiate(); root.add_child(home); current_scene = home
	await process_frame; await process_frame
	for id in ["Cash","Diamonds","Keys"]:
		var icon := home.find_child(id + "Icon",true,false) as Control
		var pill := home.find_child(id + "Pill",true,false) as Control
		var button := pill.find_child(id + "Button",true,false) as Control
		var label: Label = home.cash_label if id == "Cash" else (home.gems_label if id == "Diamonds" else home.keys_label)
		check(icon != null and icon.size == Vector2(60,60), id + " home image is enlarged to 60x60")
		if icon != null:
			check(not Rect2(icon.position,icon.size).intersects(Rect2(label.position,label.size)) and not Rect2(icon.position,icon.size).intersects(Rect2(button.position,button.size)), id + " enlarged image stays clear of amount and plus")
		var font: Font = label.get_theme_font("font")
		check(font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x <= label.size.x - 2.0, id + " exact saved amount remains visible")
	check(Level.CASH_LOOT_SIZE == 40.0 and Level.GEM_LOOT_SIZE == 24.0 and Level.CASH_FLOAT_ICON_SIZE == 40.0 and Level.CASH_FLOAT_TEXT_SIZE == 34, "guard cash collection visuals are larger without changing diamond size")
	var layer := Control.new(); layer.size = Vector2(600,900); root.add_child(layer)
	var source := Control.new(); source.position = Vector2(300,500); source.size = Vector2(50,50); layer.add_child(source)
	var dest := Control.new(); dest.position = Vector2(60,50); dest.size = Vector2(60,60); layer.add_child(dest)
	var amount_before: int = gs.cash
	Reward.show_reward(layer,source,dest,200)
	var effect := layer.find_child("CashCollectionEffect",true,false)
	var flying := effect.find_child("FlyingCash0",true,false) as TextureRect
	var amount_label := effect.find_child("CollectedCashAmount",true,false) as Label
	check(flying != null and flying.size == Vector2(50,50) and amount_label.get_theme_font_size("font_size") == 38, "claimed/completion cash shows larger flying images and amount")
	check(gs.cash == amount_before, "cash animation cannot change the balance")
	layer.queue_free(); home.queue_free(); await process_frame
	print("POLISH-1: ",checks," checks, ",failures," failures; grass ",shape_counts,", prop patches ",prop_patches,", open patches ",gallery_patches)
	quit(1 if failures else 0)
