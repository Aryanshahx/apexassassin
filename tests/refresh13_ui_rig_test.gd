extends SceneTree
## Synthetic input and isolated saves. Desktop/headless geometry is not a
## substitute for a real Android device or a live rewarded-ad test.
const Choice := preload("res://scripts/game/ten_character_selection.gd")
const Meta := preload("res://scripts/game/ten_character_art_meta.gd")
const Rig := preload("res://scripts/game/ten_character_player.gd")
const Road := preload("res://scripts/ui/streak_road12.gd")
const Collection := preload("res://scripts/ui/reward_collection.gd")
var checks := 0
var failures := 0
var rect_cache := {}
func _init() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 100: printerr("FAIL: ", message)
func frames() -> void:
	await process_frame; await process_frame; await process_frame
func point(control: Control) -> Vector2:
	return root.get_stretch_transform() * control.get_global_rect().get_center()
func touch(control: Control) -> void:
	var at := point(control)
	var down := InputEventScreenTouch.new();down.index=0;down.position=at;down.pressed=true
	Input.parse_input_event(down);await process_frame
	var up := InputEventScreenTouch.new();up.index=0;up.position=at;up.pressed=false
	Input.parse_input_event(up);await frames()
func swipe(control: Control, delta: Vector2) -> void:
	var at := point(control)
	var down := InputEventScreenTouch.new();down.index=0;down.position=at;down.pressed=true
	Input.parse_input_event(down);await process_frame
	for i in range(1,7):
		var drag := InputEventScreenDrag.new();drag.index=0;drag.position=at+delta*float(i)/6.0;drag.relative=delta/6.0
		Input.parse_input_event(drag);await process_frame
	var up := InputEventScreenTouch.new();up.index=0;up.position=at+delta;up.pressed=false
	Input.parse_input_event(up);await frames()
func keys(gs) -> int:
	return gs.keys_collected + gs.key_reserve + (3 if gs.locker_pending() else 0)
func part_bounds(view: Control, sprite: Sprite2D) -> Rect2:
	var tex := sprite.texture
	if not rect_cache.has(tex.resource_path): rect_cache[tex.resource_path]=tex.get_image().get_used_rect()
	var used: Rect2i=rect_cache[tex.resource_path]
	var start := Vector2(used.position)+sprite.offset
	if sprite.centered: start-=tex.get_size()*0.5
	var t: Transform2D=view.get_global_transform().affine_inverse()*sprite.get_global_transform()
	var points := [t*start,t*(start+Vector2(used.size.x,0)),t*(start+Vector2(0,used.size.y)),t*(start+Vector2(used.size))]
	var box := Rect2(points[0],Vector2.ZERO)
	for p in points: box=box.expand(p)
	return box
func rig_parts(actor: Node2D) -> Array:
	return [actor.superior_body,actor.superior_knife_arm,actor.superior_free_arm,actor.leg_art_a,actor.leg_art_b,actor.ankle_a.get_node("FootArt"),actor.ankle_b.get_node("FootArt"),actor.weapon_art]
func rig_fits(preview: Control) -> bool:
	var space := Rect2(Vector2.ZERO,preview.size)
	for part in rig_parts(preview.rig):
		# A little headroom also accommodates the smooth shader deformation.
		if not space.encloses(part_bounds(preview,part).grow(2.0)): return false
	return true
func button(node: Node, name: String) -> Button:
	return node.find_child(name,true,false) as Button

func run() -> void:
	# Exercise the complete archived catalogue, including paid save migrations.
	Choice.expanded_roster = false
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		printerr("Refusing test outside disposable user data");quit(1);return
	var gs=root.get_node("GameState");gs.sound_enabled=false;gs.haptics_enabled=false
	gs.cash=5000;gs.gems=50;gs.current_level=1;gs.unlocked_level=1;gs.pending_bonus_level=0;gs.active_bonus_level=0
	gs.locker_board={};gs.key_reserve=0;gs.keys_collected=0;gs.win_streak=30
	gs.streak_pending={"cash":1,"diamonds":1,"key":1};gs.streak_node_pending={};gs.streak_30_pending=1
	gs.peak_stock={"grenade":7,"smoke":5};gs.peak_capacity_level={"grenade":1,"smoke":1};gs.peak_coverage_level={"grenade":1,"smoke":1}
	gs.standard_unlocks={"standard":true};gs.superior_unlocks={"crimson_blade":true};gs.weapon_unlocks={"energy_sword":true,"shadow_blade":true};gs.save_game()
	Choice.save_selection("standard","energy_sword")
	root.size=Vector2i(720,1280)
	var home: Control=load("res://scenes/home/home.tscn").instantiate();root.add_child(home);current_scene=home;await frames()
	var home_key := home.find_child("KeysIcon",true,false) as TextureRect
	var key_texture: Texture2D = home_key.texture if home_key != null else null
	check(key_texture!=null and key_texture.resource_path=="res://assets/ui/v72/key.png", "home uses the canonical key artwork")
	check(home.find_child("MissionHeartArtwork",true,false)!=null and (home.find_child("MissionHeartArtwork",true,false) as TextureRect).texture.resource_path.ends_with("mission_heart13.png"), "mission heart uses the corrected artwork")
	check(button(home,"StartGameButton")!=null and home.find_child("StartGameTitle",true,false)!=null and home.find_child("CurrentLevelLabel",true,false)!=null, "refined Start Game remains a live level button")
	await touch(home.streak_button)
	check(home.overlay!=null and home.overlay.name=="WinStreakOverlay" and home.find_child("WinStreakMilestones",true,false)==null and home.find_child("StreakClaimBankTitle",true,false)==null, "streak opens the road without the old cash/key/diamond grids")
	var road = home.streak_road
	check(road!=null and road.hit_targets.size()==13 and int(road.reward_at(30).get("amount",0))==9 and road.KEY==key_texture, "road has 13 numbered reward targets, nine keys at 30, and the home key")
	for wins in [31, 56, 57, 59, 84]:
		road.current_streak = wins
		var slot: int = ((wins - 1) % 28) + 1
		check(road.displayed_win(slot) == wins and road.displayed_win(30) == 30, "late streak tracks repeated slots and keeps the one-time bonus")
	home._refresh_streak_screen()
	var node3: Button=button(home,"StreakNode3")
	home.collection_scroll.ensure_control_visible(node3);await frames()
	var cash_before: int=gs.cash
	await touch(node3)
	check(gs.cash==cash_before+100 and gs.streak_node_count(3)==0, "real touch on win 3 claims its own cash reward")
	await touch(node3)
	check(home.streak_status.text.contains("ALREADY COLLECTED"), "a second tap reports collection instead of asking for a completed win")
	check(gs.cash==cash_before+100, "a second touch does not pay the same node again")
	gs.streak_pending.cash=1;gs.streak_node_pending={};gs.save_game();home._refresh_streak_screen();await frames()
	node3=button(home,"StreakNode3");home.collection_scroll.ensure_control_visible(node3);await frames()
	cash_before=gs.cash
	await swipe(node3,Vector2(0,-160))
	check(gs.cash==cash_before and gs.streak_node_count(3)==1, "a scroll beginning on a claim number cannot accidentally claim")
	await create_timer(0.30).timeout
	home.collection_scroll.ensure_control_visible(node3);await frames();await touch(node3)
	check(gs.cash==cash_before+100 and gs.streak_node_count(3)==0, "a deliberate tap after scrolling claims normally")
	var node5: Button=button(home,"StreakNode5")
	home.collection_scroll.ensure_control_visible(node5);await frames()
	var gems_before: int=gs.gems;await touch(node5)
	check(gs.gems==gems_before+5 and gs.streak_node_count(5)==0, "real touch on win 5 claims five diamonds")
	var node7: Button=button(home,"StreakNode7")
	home.collection_scroll.ensure_control_visible(node7);await frames()
	var key_before: int=keys(gs);await touch(node7)
	check(keys(gs)==key_before+1 and gs.streak_node_count(7)==0, "real touch on win 7 claims one key")
	var node30: Button=button(home,"StreakNode30")
	home.collection_scroll.ensure_control_visible(node30);await frames()
	check(home.collection_scroll.get_global_rect().grow(1).encloses(node30.get_global_rect()), "win-30 target can be scrolled fully into view")
	gs.keys_collected=2;gs.key_reserve=gs.KEY_RESERVE_LIMIT;gs.locker_board={};gs.save_game();home._refresh_streak_screen();await frames()
	await touch(node30)
	check(gs.streak_30_pending==1 and gs.key_reserve==gs.KEY_RESERVE_LIMIT and home.streak_status.text.contains("STORAGE FULL"), "full-storage touch explains why all nine keys remain pending")
	gs.key_reserve=0;gs.save_game();home._refresh_streak_screen();await frames()
	var before_file := FileAccess.get_file_as_string(gs.SAVE_PATH)
	var obstruction := ProjectSettings.globalize_path(gs.SAVE_PATH+".tmp")
	check(DirAccess.make_dir_absolute(obstruction)==OK, "UI save-failure fixture created")
	print("EXPECTING synthetic save error: UI nine-key claim")
	await touch(node30)
	check(gs.streak_30_pending==1 and gs.keys_collected==2 and gs.key_reserve==0 and gs.locker_board.is_empty() and FileAccess.get_file_as_string(gs.SAVE_PATH)==before_file and home.streak_status.text.contains("COULD NOT SAVE"), "failed UI claim preserves the save and displays retry feedback")
	check(DirAccess.remove_absolute(obstruction)==OK, "UI save-failure fixture removed")
	var old_keys: int=keys(gs);await touch(node30)
	check(keys(gs)==old_keys+9 and gs.streak_30_pending==0 and home.overlay.name=="WinStreakOverlay", "real touch on 30 saves all nine keys while leaving the road open")
	await touch(node30);check(keys(gs)==old_keys+9, "repeated win-30 touch cannot duplicate keys")
	for viewport in [Vector2i(320,568),Vector2i(360,640),Vector2i(720,1280)]:
		root.size=viewport;await frames();home.collection_scroll.ensure_control_visible(node30);await frames()
		var device_width := (root.get_stretch_transform() * node30.get_global_transform()).basis_xform(Vector2(node30.size.x,0)).length()
		check(device_width >= 42.0 and home.collection_scroll.get_global_rect().grow(1.0).encloses(node30.get_global_rect()), str(viewport)+" win-30 target is reachable and finger-sized; px="+str(device_width)+" target="+str(node30.get_global_rect())+" scroll="+str(home.collection_scroll.get_global_rect()))
		var targets: Array = road.hit_targets.values()
		var separate := true
		for i in range(targets.size()):
			for j in range(i+1,targets.size()):
				if (targets[i] as Control).get_global_rect().intersects((targets[j] as Control).get_global_rect()): separate = false
		check(separate, str(viewport)+" numbered touch targets do not overlap")
	root.size=Vector2i(720,1280);await frames()
	# The nine-key claim was verified above; keep the unrelated locker from
	# opening over the next synthetic UI checks when the road closes.
	gs.locker_board={};gs.key_reserve=0;gs.keys_collected=0
	home._close_overlay();await frames()

	# Both upgrades remain real, saved transactions, now inside each skill popup.
	gs.locker_board={};gs.key_reserve=0;gs.keys_collected=0;gs.cash=5000;gs.peak_capacity_level.grenade=1;gs.peak_coverage_level.grenade=1;gs.save_game()
	home._open_knives();await frames()
	check(home.overlay.find_child("LiveWalletHeader",true,false)==null, "weapon gallery has no cash/diamond header")
	for name in ["OpenGrenadeUpgrade","OpenSmokeUpgrade","BuyGrenade","BuySmoke"]:
		check(button(home,name)!=null, name+" is present")
	check(button(home,"GrenadeCarryUpgrade")==null and button(home,"GrenadeAreaUpgrade")==null, "carry and area buttons are not cluttering the skill cards")
	await touch(button(home,"OpenGrenadeUpgrade"))
	check(button(home,"GrenadeCarryUpgrade")!=null and button(home,"GrenadeAreaUpgrade")!=null, "grenade popup contains its two upgrades")
	var carry: Button=button(home,"GrenadeCarryUpgrade");cash_before=gs.cash;var stock_before: int=gs.peak_skill_count("grenade")
	await touch(carry)
	check(gs.peak_upgrade_level("grenade","capacity")==2 and gs.cash==cash_before-600 and gs.peak_skill_count("grenade")==stock_before, "real carry-upgrade tap spends only its tripled price")
	var area: Button=button(home,"GrenadeAreaUpgrade");cash_before=gs.cash;await touch(area)
	check(gs.peak_upgrade_level("grenade","coverage")==2 and gs.cash==cash_before-900 and gs.peak_skill_count("grenade")==stock_before, "real grenade area-upgrade tap spends only its tripled price")
	await touch(button(home,"ClosePeakUpgrade"));await touch(button(home,"OpenSmokeUpgrade"))
	check(button(home,"SmokeCarryUpgrade")!=null and button(home,"SmokeAreaUpgrade")!=null, "smoke popup contains its two upgrades")
	var smoke_carry: Button=button(home,"SmokeCarryUpgrade");cash_before=gs.cash;stock_before=gs.peak_skill_count("smoke");await touch(smoke_carry)
	check(gs.peak_upgrade_level("smoke","capacity")==2 and gs.cash==cash_before-450 and gs.peak_skill_count("smoke")==stock_before, "real smoke carry-upgrade tap spends only its tripled price")
	var smoke_area: Button=button(home,"SmokeAreaUpgrade");cash_before=gs.cash;await touch(smoke_area)
	check(gs.peak_upgrade_level("smoke","coverage")==2 and gs.cash==cash_before-675 and gs.peak_skill_count("smoke")==stock_before, "real smoke area-upgrade tap spends only its tripled price")
	gs.load_game();check(gs.peak_upgrade_level("grenade","capacity")==2 and gs.peak_upgrade_level("grenade","coverage")==2 and gs.peak_upgrade_level("smoke","capacity")==2 and gs.peak_upgrade_level("smoke","coverage")==2, "all four UI upgrades survive restart")
	home._close_overlay();await frames();home._open_assassins("superior");await frames()
	check(home.overlay.find_child("LiveWalletHeader",true,false)==null, "character gallery has no cash/diamond header")

	# Check every Superior, every weapon, running/attack/hurt and preview bounds.
	var frames_tested:=0
	for id in Choice.SUPERIOR_LOOKS:
		var card: Control=home.find_child("LookCard_"+id,true,false)
		var preview: Control=card.find_child("RunningCharacterWithEquippedWeapon",true,false)
		var actor=preview.rig;actor.set_process(false)
		check(actor.leg_a.visible and actor.leg_b.visible and actor.ankle_a.visible and actor.ankle_b.visible, id+" has visible coordinated feet")
		check(actor.leg_art_a.texture.resource_path.contains("superior-rig-v13/"+Choice.limb_set(id)+"/") and actor.ankle_a.get_node("FootArt").texture.resource_path.contains("superior-rig-v13/"+Choice.limb_set(id)+"/"), id+" uses its own costume-coordinated legs")
		check(actor.superior_knife_arm.texture.resource_path.contains("superior-rig-v13/") and actor.superior_free_arm.texture.resource_path.contains("superior-rig-v13/"), id+" has padded independent arms and restored hand")
		for arm in [actor.superior_knife_arm,actor.superior_free_arm]:
			var image: Image=arm.texture.get_image();var used:=image.get_used_rect();var margin:=mini(mini(used.position.x,used.position.y),mini(image.get_width()-used.end.x,image.get_height()-used.end.y))
			check(margin>=35,id+"/"+arm.name+" has deformation padding on every side")
		var elbow: Vector2=(Vector2(571.0,244.8)-actor.SUPERIOR_ART_ORIGIN)/actor.SUPERIOR_ART_SCALE+Vector2.ONE*actor.SUPERIOR_ART_PADDING
		var hand: Vector2=(actor.wrist_anchor-actor.SUPERIOR_ART_ORIGIN)/actor.SUPERIOR_ART_SCALE+Vector2.ONE*actor.SUPERIOR_ART_PADDING
		check((actor.superior_material.get_shader_parameter("bend_pivot") as Vector2).is_equal_approx(elbow),id+" padded shader pivot remains exact")
		for weapon in Choice.WEAPONS:
			actor.set_knife(weapon);actor.set_moving(true)
			for pose in range(8):
				if pose==3: actor.play_anim("attack",true)
				if pose==7: actor.play_anim("hurt",true)
				actor._process(0.05);frames_tested+=1
				var g: Array=Meta.WEAPON_GRIP[weapon];var grip:=Vector2(float(g[0]),float(g[1]))
				var actual: Vector2=actor.superior_knife_arm.to_local(actor.weapon_art.to_global(grip))
				var expected: Vector2=elbow+(hand-elbow).rotated(actor.knife_elbow.rotation)
				check(actual.distance_to(expected)<0.04,id+"/"+weapon+" pose %d keeps the weapon at the moving fist" % pose)
				check(rig_fits(preview),id+"/"+weapon+" pose %d keeps the full figure in the card" % pose)
		actor.set_moving(false);actor._process(0.10)
		check(actor.leg_a.visible and actor.leg_b.visible and actor.ankle_a.visible and actor.ankle_b.visible, id+" keeps its feet at idle")
		actor.die();actor._process(0.10)
		check(actor.leg_a.visible and actor.leg_b.visible and rig_fits(preview), id+" keeps the death pose intact without clipping")
	check(frames_tested==18*25*8, "all eighteen Superior characters and twenty-five weapons exercised across eight poses")
	home._close_overlay();await frames();home._open_shop();await frames()
	var header_key:=home.overlay.find_child("KeysHeaderIcon",true,false) as TextureRect
	var shop_card: Node=home.overlay.find_child("ShopKeysInfo",true,false)
	var shop_key:=shop_card.find_child("RewardArtwork",true,false) as TextureRect
	check(header_key!=null and header_key.texture==key_texture and shop_key!=null and shop_key.texture==key_texture, "Shop uses the identical home key in both places")
	var locker_script = load("res://scripts/ui/locker_rewards.gd")
	check(Collection.KEY==key_texture and locker_script.get_script_constant_map().get("KEY_TEX")==key_texture, "collection and locker use that same key")
	home._close_overlay();await frames()

	# Shadow Blade uses a normal-blended continuous ribbon, not scattered dots.
	var rig:=Rig.new();root.add_child(rig);rig.setup("standard","player");rig.set_knife("shadow_blade")
	check(rig.weapon_aura!=null and (rig.weapon_aura.material as CanvasItemMaterial).blend_mode==CanvasItemMaterial.BLEND_MODE_MIX, "shadow mist uses subtle normal blending")
	var aura_text:=FileAccess.get_file_as_string("res://scripts/game/weapon_aura12.gd")
	var shadow_body:=aura_text.substr(aura_text.find("func _draw_shadow()"))
	check(not shadow_body.contains("draw_circle") and shadow_body.contains("draw_line"), "shadow animation contains continuous wisps, not scattered dots")
	rig.set_knife("magic_staff")
	check((rig.weapon_aura.material as CanvasItemMaterial).blend_mode==CanvasItemMaterial.BLEND_MODE_ADD, "magic staff retains its own bright glow")
	rig.free()

	# Pause controls retain actions but have no baked-in icons or stripes.
	gs.start_level(1);await frames()
	var lv=current_scene;lv.set_physics_process(false);lv._pause();await frames()
	check(lv.KEY_TEX==key_texture, "gameplay uses the same key")
	for name in ["PauseResumeButton","PauseRetryButton","PauseHomeButton"]:
		var b:=button(lv.overlay,name)
		check(b!=null and b.icon==null and b.get_theme_stylebox("normal") is StyleBoxFlat and b.pressed.get_connections().size()>0, name+" is a plain, icon-free working action")
	check((lv.overlay.find_child("PauseBluePanel",true,false) as PanelContainer).get_theme_stylebox("panel") is StyleBoxFlat, "pause panel has no baked-in stray marks")
	for safe: Rect2 in [Rect2(0,0,320,568),Rect2(20,40,680,1100),Rect2(10,10,900,480)]:
		lv._layout_hud_for_rect(safe);await frames()
		for name in ["PauseResumeButton","PauseRetryButton","PauseHomeButton"]:
			check(safe.grow(2.0).encloses(button(lv.overlay,name).get_global_rect()),name+" fits safe area "+str(safe))
	print("REFRESH 13 UI / SUPERIOR RIG: %d checks, %d failures; %d pose/weapon frames" % [checks,failures,frames_tested])
	quit(1 if failures else 0)
