extends SceneTree
## Headless, synthetic data only. Actual touch events for the three pluses;
## the external privacy URL is checked without launching a browser/webview.
const Rig := preload("res://scripts/game/ten_character_player.gd")
const Choice := preload("res://scripts/game/ten_character_selection.gd")
const POLICY := "https://github.com/Aryanshahx/apexassassin/blob/main/privacypolicy.md"
var checks := 0
var failures := 0
func _init() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  printerr("FAIL: ",message)
func screen_point(control: Control) -> Vector2:
 return root.get_stretch_transform() * control.get_global_rect().get_center()
func tap(control: Control) -> void:
 var at := screen_point(control)
 var down := InputEventScreenTouch.new(); down.index=0; down.pressed=true; down.position=at
 Input.parse_input_event(down); await process_frame
 var up := InputEventScreenTouch.new(); up.index=0; up.pressed=false; up.position=at
 Input.parse_input_event(up); await process_frame; await process_frame
func label_text(node: Node) -> String:
 var text := ""
 for child in node.find_children("*","Label",true,false):
  text += (child as Label).text + "\n"
 return text
func local_rect(control: Control) -> Rect2:
 return Rect2(control.position,control.size*control.scale)
func run() -> void:
 var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
 if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
  printerr("Refusing test outside disposable user data"); quit(1); return
 var gs = root.get_node("GameState")
 gs.sound_enabled=false; gs.haptics_enabled=false
 gs.cash=123456789;gs.gems=987654321;gs.keys_collected=2;gs.locker_board={};gs.current_level=4
 root.size = Vector2i(360,640)
 var home = load("res://scenes/home/home.tscn").instantiate();root.add_child(home);current_scene=home
 await process_frame;await process_frame
 check(home.overlay == null and home.find_child("CenteredToast",true,false) == null, "home does not automatically open a resource popup or claim notice")
 for safe in [Rect2(0,0,320,568),Rect2(13,19,400,860),Rect2(0,0,720,1280),Rect2(8,9,900,500)]:
  home._layout_in_safe_rect(safe);await process_frame
  for id in ["Cash","Diamonds","Keys"]:
   var pill := home.find_child(id+"Pill",true,false) as Control
   var icon := pill.find_child(id+"Icon",true,false) as Control
   var amount: Control = home.cash_label if id=="Cash" else (home.gems_label if id=="Diamonds" else home.keys_label)
   var plus := pill.find_child(id+"Button",true,false) as Button
   check(pill != null and icon != null and amount != null and plus != null, id+" controls exist")
   if icon == null or amount == null or plus == null: continue
   var ir := local_rect(icon);var vr := local_rect(amount);var pr := local_rect(plus)
   check(not ir.intersects(vr,false) and not vr.intersects(pr,false) and not ir.intersects(pr,false), id+" icon, value and plus do not overlap")
   check(absf(ir.get_center().y-vr.get_center().y)<0.6 and absf(vr.get_center().y-pr.get_center().y)<0.6, id+" three controls share a centerline")
   check(Rect2(Vector2.ZERO,pill.size).encloses(ir) and Rect2(Vector2.ZERO,pill.size).encloses(vr) and Rect2(Vector2.ZERO,pill.size).encloses(pr), id+" controls fit inside their resource pill")
   var label := amount as Label;var font := label.get_theme_font("font");var size := label.get_theme_font_size("font_size")
   check(font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x <= label.size.x-2.0, id+" exact saved amount fits without truncation")
  check(safe.encloses(home.find_child("SettingsButton",true,false).get_global_rect()), "settings stays in safe rect "+str(safe.size))
 home._fit();await process_frame
 var snapshot := [gs.cash,gs.gems,gs.keys_collected,gs.current_level,gs.superior_unlocks.duplicate(true)]
 for pair in [["Cash","CASH"],["Diamonds","DIAMONDS"],["Keys","KEYS"]]:
  var plus := home.find_child(pair[0]+"Button",true,false) as Button
  await tap(plus)
  check(is_instance_valid(home.overlay), pair[0]+" plus opens only on touch")
  if is_instance_valid(home.overlay):
   check(label_text(home.overlay).to_upper().contains(pair[1]) and home.find_child("WatchKeyAdButton",true,false) != null and home.find_child("TwentyWeaponGrid",true,false) == null, pair[0]+" plus opens the non-weapon shop")
   home._close_overlay();await process_frame
  check([gs.cash,gs.gems,gs.keys_collected,gs.current_level,gs.superior_unlocks] == snapshot, pair[0]+" shop visit does not buy, claim, award or reset anything")
 # Verify wiring without opening an external app or webview.
 home._open_settings();await process_frame
 var privacy := home.find_child("PrivacyPolicyButton",true,false) as Button
 check(privacy != null and privacy.text == "View" and privacy.get_signal_connection_list("pressed").size() > 0, "Settings includes a wired Privacy Policy View button")
 check(home.PRIVACY_POLICY_URL == POLICY, "Settings targets the exact requested public GitHub URL")
 check(home.find_child("BuildIdentity",true,false) == null, "Settings no longer displays build text")
 var settings_buttons := []
 for b in home.overlay.find_children("*","Button",true,false): settings_buttons.append((b as Button).text)
 var sound := home.find_child("SoundToggleButton",true,false) as Button
 var haptics := home.find_child("HapticsToggleButton",true,false) as Button
 check(not settings_buttons.has("Select Level") and sound != null and haptics != null and sound.text in ["ON","OFF"] and haptics.text in ["ON","OFF"], "level select is removed while sound and haptics remain")
 check(home.find_child("CloseSelection",true,false) is Button, "Settings can still be closed with the red X")
 var source := FileAccess.get_file_as_string("res://scripts/ui/home.gd")
 check(source.contains("OS.shell_open(PRIVACY_POLICY_URL)"), "privacy action delegates to the device browser")
 var policy := FileAccess.get_file_as_string("res://privacypolicy.md")
 check(policy.contains("techlab.hyper@gmail.com") and policy.contains("locally") and policy.contains("GitHub") and policy.contains("backup"), "policy explains local saves, external browsing, backups and developer contact")
 home._close_overlay();home.queue_free();await process_frame
 print("REPAIR-7 UI / PRIVACY: ",checks," checks, ",failures," failures")
 quit(1 if failures else 0)
