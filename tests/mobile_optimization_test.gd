extends SceneTree
## Synthetic geometry/layout/performance checks only; never use real user data.
const Safe := preload("res://scripts/ui/screen_util.gd")
var checks := 0
var failures := 0

func _init() -> void: call_deferred("_run")
func check(ok: bool, message: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  if failures <= 40: printerr("FAIL: ", message)

# Exact pre-MOBILE-1 slab implementation; independent reference for all rays.
func _old_ray(origin: Vector2, direction: Vector2, max_distance: float, candidates: Array[Rect2]) -> float:
 var closest := max_distance
 for rect in candidates:
  var enter := 0.0
  var leave := closest
  if absf(direction.x) < 0.000001:
   if origin.x < rect.position.x or origin.x >= rect.end.x: continue
  else:
   var ax := (rect.position.x - origin.x) / direction.x
   var bx := (rect.end.x - origin.x) / direction.x
   enter = maxf(enter, minf(ax, bx))
   leave = minf(leave, maxf(ax, bx))
   if enter > leave: continue
  if absf(direction.y) < 0.000001:
   if origin.y < rect.position.y or origin.y >= rect.end.y: continue
  else:
   var ay := (rect.position.y - origin.y) / direction.y
   var by := (rect.end.y - origin.y) / direction.y
   enter = maxf(enter, minf(ay, by))
   leave = minf(leave, maxf(ay, by))
   if enter > leave: continue
  if leave >= 0.0 and enter <= closest: closest = maxf(0.0, enter)
 return closest

func _inside(safe: Rect2, c: Control) -> bool:
 return safe.grow(0.5).encloses(c.get_global_rect())

func _run() -> void:
 var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
 if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
  printerr("Refusing MOBILE-1 test outside isolated user data")
  quit(1); return
 var cases := [
  # full phone, top and bottom cutouts, non-zero origins and split windows
  [Rect2(0,0,720,1280), Rect2(0,0,1080,1920), Rect2(0,0,1080,1920), Rect2(0,0,720,1280)],
  [Rect2(0,0,720,1600), Rect2(0,0,1080,2400), Rect2(0,90,1080,2240), Rect2(0,60,720,1493.333333)],
  [Rect2(0,0,960,1280), Rect2(300,200,820,1180), Rect2(0,80,2048,2652), Rect2(0,0,960,1280)],
  [Rect2(0,0,720,1800), Rect2(500,0,400,1000), Rect2(0,90,2048,2600), Rect2(0,162,720,1638)],
  [Rect2(10,20,200,400), Rect2(100,200,1000,2000), Rect2(200,300,500,1200), Rect2(30,40,100,240)],
  [Rect2(0,0,100,100), Rect2(0,0,100,100), Rect2(90,0,10,100), Rect2(90,0,10,100)],
  [Rect2(0,0,720,1280), Rect2(0,0,100,100), Rect2(), Rect2(0,0,720,1280)],
  [Rect2(0,0,720,1280), Rect2(), Rect2(0,0,100,100), Rect2(0,0,720,1280)],
  [Rect2(0,0,720,1280), Rect2(0,0,100,100), Rect2(500,500,200,200), Rect2(0,0,720,1280)],
 ]
 for i in range(cases.size()):
  var c: Array = cases[i]
  var actual := Safe.map_safe_rect(c[0],c[1],c[2])
  check(actual.is_equal_approx(c[3]), "safe-area screen/window mapping case %d: %s != %s" % [i,actual,c[3]])

 var gs = root.get_node("GameState")
 gs.sound_enabled=false; gs.haptics_enabled=false
 gs.cash=1234; gs.gems=567; gs.keys_collected=2; gs.current_level=1; gs.locker_board={}
 root.size = Vector2i(360,640)
 var home = load("res://scenes/home/home.tscn").instantiate()
 root.add_child(home)
 current_scene=home
 await process_frame; await process_frame
 var layouts := [
  Rect2(0,65,720,1440),       # tall modern phone
  Rect2(14,40,690,1180),      # notch / navigation insets
  Rect2(18,24,924,1230),      # 4:3 iPad/tablet
  Rect2(42,30,1510,1210),     # wide expanded window / tablet
  Rect2(8,9,900,500),         # very short window
 ]
 var home_controls := ["CashButton","DiamondsButton","KeysButton","SettingsButton",
                       "CharacterSpotlightButton","KnivesButton","WheelButton","ShopButton",
                       "MissionsPanel","StartGameButton"]
 for safe: Rect2 in layouts:
  home._layout_in_safe_rect(safe)
  await process_frame
  for id in home_controls:
   var node := home.find_child(id,true,false) as Control
   check(node != null and _inside(safe,node), "home %s remains inside %s" % [id,safe])
  var cash := home.find_child("CashButton",true,false) as Control
  var gems := home.find_child("DiamondsButton",true,false) as Control
  var keys := home.find_child("KeysButton",true,false) as Control
  var settings := home.find_child("SettingsButton",true,false) as Control
  if cash and gems and keys and settings:
   check(not cash.get_global_rect().intersects(gems.get_global_rect()) and not gems.get_global_rect().intersects(keys.get_global_rect()) and not keys.get_global_rect().intersects(settings.get_global_rect()), "resource/info touch targets remain separate")
 home._fit()
 home._open_settings()
 await process_frame
 for safe: Rect2 in layouts:
  home._layout_overlay(safe)
  await process_frame
  var settings_top := minf(44.0, maxf(0.0, safe.size.y * 0.08))
  var settings_safe := Rect2(safe.position + Vector2(0,settings_top), safe.size - Vector2(0,settings_top))
  check(is_instance_valid(home.overlay_safe) and Rect2(home.overlay_safe.position,home.overlay_safe.size*home.overlay_safe.scale).is_equal_approx(settings_safe), "settings selection-style safe container reflows without closing")
  var identity := home.find_child("BuildIdentity",true,false) as Label
  check(identity == null, "settings no longer displays build text")
 home._close_overlay()
 home._open_knives()
 await process_frame
 var sheet_safe := Rect2(12,32,920,1200)
 home._layout_overlay(sheet_safe)
 await process_frame
 var extra_top := minf(44.0, sheet_safe.size.y * 0.08)
 var expected_sheet := Rect2(sheet_safe.position + Vector2(0,extra_top), sheet_safe.size - Vector2(0,extra_top))
 check(Rect2(home.overlay_safe.position,home.overlay_safe.size*home.overlay_safe.scale).is_equal_approx(expected_sheet), "open full-screen collection follows changed safe area with extra top padding")
 home._close_overlay()
 # Simulate inset changes with a provider: no relayout until the value changes.
 var watcher_state := {"rect": Rect2(0,0,100,200), "calls": 0}
 var timer := Safe.watch(home, func(): watcher_state.calls += 1, func() -> Rect2: return watcher_state.rect)
 timer.stop(); timer.timeout.emit()
 check(watcher_state.calls == 0, "inset watcher avoids redundant layout")
 watcher_state.rect = Rect2(0,20,100,180)
 timer.timeout.emit(); timer.timeout.emit()
 check(watcher_state.calls == 1, "inset watcher relayouts once on a change without size change")
 timer.queue_free()
 home.queue_free(); await process_frame

 # Same math, collision candidates and geometry as the old slab function on all
 # 100 actual layouts; this also covers empty/near arrays and changing geometry.
 var lv = load("res://scripts/game/level.gd").new()
 var rng := RandomNumberGenerator.new(); rng.seed=771991
 var ray_count := 0
 var axis := [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN,Vector2.ZERO,Vector2(0.0000009,1),Vector2(1,-0.0000009)]
 var sample_origins: Array[Vector2] = []
 var sample_dirs: Array[Vector2] = []
 var sample_lengths: Array[float] = []
 for number in range(1,101):
  lv.wall_rects.clear(); lv.crate_rects.clear(); lv._load_level(number)
  for i in range(110):
   var start: Vector2 = lv.ORIGIN + Vector2(rng.randf_range(-30.0,float(lv.data.width)*lv.CELL+30.0),rng.randf_range(-30.0,float(lv.data.height)*lv.CELL+30.0))
   var dir: Vector2 = axis[i % axis.size()] if i % 5 == 0 else Vector2.from_angle(rng.randf_range(-PI,PI))
   var distance: float = [0.0,0.001,32.0,250.0,340.0,1000.0][i % 6]
   var candidates: Array[Rect2] = lv.guard_blocking_rects if i % 3 == 0 else lv.blocking_rects
   var reference := _old_ray(start,dir,distance,candidates)
   var optimized: float = lv._raycast_distance(start,dir,distance,candidates)
   check(reference == optimized, "exact ray unchanged on level %d sample %d" % [number,i])
   ray_count += 1
   if number == 100 and i < 100:
    sample_origins.append(start);sample_dirs.append(dir);sample_lengths.append(distance)
 # Targeted boundary/tangent/inside and runtime array mutation cases.
 lv.blocking_rects.clear()
 lv.blocking_rects.append(Rect2(0,0,100,100))
 for origin in [Vector2(-10,0),Vector2(-10,100),Vector2(0,0),Vector2(50,50),Vector2(100,50),Vector2(101,101)]:
  for direction in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN,Vector2(1,1).normalized(),Vector2.ZERO]:
   var before := _old_ray(origin,direction,400.0,lv.blocking_rects)
   check(before == lv._raycast_distance(origin,direction,400.0), "ray boundary/inside case")
 lv.blocking_rects[0] = Rect2(5000,5000,10,10)
 check(lv._raycast_distance(Vector2(-10,0),Vector2.RIGHT,200.0) == 200.0, "same-size mutable blocker changes are never hidden by a stale cache")
 # Non-gating benchmark, identical old/new rays; hardware is not a phone.
 lv.wall_rects.clear();lv.crate_rects.clear();lv._load_level(100)
 var t := Time.get_ticks_usec(); var sum_old := 0.0
 for repeat in range(8):
  for i in range(sample_origins.size()): sum_old += _old_ray(sample_origins[i],sample_dirs[i],sample_lengths[i],lv.blocking_rects)
 var old_us := Time.get_ticks_usec()-t
 t=Time.get_ticks_usec(); var sum_new := 0.0
 for repeat in range(8):
  for i in range(sample_origins.size()): sum_new += lv._raycast_distance(sample_origins[i],sample_dirs[i],sample_lengths[i])
 var new_us := Time.get_ticks_usec()-t
 check(sum_old == sum_new, "benchmark old and new rays match exactly")
 print("RAY BENCH (headless desktop, not phone): old=",old_us,"us new=",new_us,"us rays=",sample_origins.size()*8)
 lv.free()

 # Retained layer keeps the same ordering; no gameplay is shown or previewed.
 var scene = load("res://scenes/level/level.tscn").instantiate()
 root.add_child(scene); current_scene=scene; scene.set_physics_process(false)
 await process_frame; await process_frame
 check(scene.map_backplate.show_behind_parent and scene.map_blood.show_behind_parent and scene.map_backplate.get_index() < scene.map_blood.get_index() and scene.map_blood.get_index() < scene.map_cover.get_index(), "floor, blood, dynamic light and cover retain their original order")
 var blood_draws: int = scene.map_blood.draw_count
 check(blood_draws > 0, "retained decal layer rendered initially")
 for frame in range(8):
  scene.queue_redraw()
  await process_frame
 check(scene.map_blood.draw_count == blood_draws, "unchanged blood is not re-recorded when dynamic level redraws")
 scene.blocking_rects.clear()
 scene.blood_splats.clear();scene.blood_footprints.clear();scene.blood_steps_remaining=0
 scene._add_blood_splatter(Vector2(400,500))
 await process_frame;await process_frame
 check(scene.map_blood.draw_count > blood_draws and scene.blood_splats.size() == 1, "new permanent stain redraws retained layer")
 blood_draws=scene.map_blood.draw_count
 scene._update_bloody_steps(Vector2(340,500),Vector2(550,500))
 await process_frame;await process_frame
 check(scene.blood_footprints.size() >= 2 and scene.map_blood.draw_count > blood_draws, "new footprints redraw retained layer")
 blood_draws=scene.map_blood.draw_count
 for frame in range(8):
  scene.queue_redraw()
  await process_frame
 check(scene.map_blood.draw_count == blood_draws, "accumulated decals remain retained while parent animates")
 for safe: Rect2 in layouts:
  scene._layout_hud_for_rect(safe)
  for pair in [[scene.pause_btn,"pause"],[scene.target_icon,"target"],[scene.money_icon,"cash"],[scene.gem_icon,"diamonds"],[scene.key_icon,"key"]]:
   var node: Control = pair[0]
   check(node != null and safe.grow(0.5).encloses(Rect2(node.position,node.size*node.scale)), "game HUD %s inside %s" % [pair[1],safe])
 scene._end_panel("PAUSED",Color.WHITE,"",[])
 var last_safe: Rect2 = layouts[2]
 scene._layout_hud_for_rect(last_safe)
 check(Rect2(scene.end_center.position,scene.end_center.size*scene.end_center.scale).is_equal_approx(last_safe), "pause/end overlay follows safe area")
 scene.queue_free(); await process_frame
 print("MOBILE-1: ",checks," checks, ",failures," failures; ",ray_count," exact rays across 100 levels")
 quit(1 if failures else 0)
