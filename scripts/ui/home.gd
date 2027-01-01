extends Control

const ActionSkin := preload("res://scripts/ui/action_skin.gd")
const FONT := preload("res://assets/fonts/Baloo2.ttf")
const REFERENCE_FONT := preload("res://assets/fonts/LilitaOne-Regular.ttf")
const REFERENCE_ART := "res://assets/ui/reference_selection4/"
const PRIVACY_POLICY_URL := "https://github.com/Aryanshahx/apexassassin/blob/main/privacypolicy.md"
const W := 720.0
const MIN_H := 1180.0
const HOME_BG := preload("res://assets/ui/reference_selection4/blue_skull_background.png")
const STAGE := preload("res://assets/ui/home_reference10/character_platform.png")
const HOME_CYAN := preload("res://assets/ui/home_reference10/button_cyan.png")
const HOME_PURPLE := preload("res://assets/ui/home_reference10/button_purple.png")
const HOME_KNIFE := preload("res://assets/ui/home_reference10/knife.png")
const HOME_WHEEL := preload("res://assets/ui/home_reference10/wheel.png")
const HOME_SHOP := preload("res://assets/ui/home_reference10/shop.png")
const STREAK_FIRE := preload("res://assets/ui/streak12/fire.png")
const StreakRoad := preload("res://scripts/ui/streak_road12.gd")
const WeaponAura := preload("res://scripts/game/weapon_aura12.gd")
# Characters and their independently selected melee weapons are shown live.
const LuckyWheelScript := preload("res://scripts/ui/lucky_wheel.gd")
const LockerRewards := preload("res://scripts/ui/locker_rewards.gd")
const FiveLooks := preload("res://scripts/game/ten_character_selection.gd")
const AnimatedLookPreview := preload("res://scripts/ui/animated_look_preview.gd")
const RewardCollection := preload("res://scripts/ui/reward_collection.gd")
const OutcomeScreen15 := preload("res://scripts/ui/outcome_screen15.gd")
const PurchaseConfirmation := preload("res://scripts/ui/purchase_confirmation.gd")
const ShineShader := preload("res://scripts/ui/sweep_shine.gdshader")
const SHOP_KEY_ART := preload("res://assets/ui/v72/key.png")
const MISSION_HEART := preload("res://assets/ui/mission_heart13.png")
const SHOP_CASH_ART := preload("res://assets/ui/shop/shop_foreground_cash.png")
const SHOP_DIAMOND_ART := preload("res://assets/ui/shop/shop_foreground_diamond.png")
const SHOP_LIGHTS := preload("res://scripts/ui/rotating_shop_lights.gdshader")
const SHOP_PLAY := preload("res://assets/ui/shop/shop_play.svg")
# Reference art is decorative only. All labels, balances and controls stay live.
const SHOP9_KEY := preload("res://assets/ui/shop_settings9/shop_key_tile.png")
const SHOP9_CASH := preload("res://assets/ui/shop_settings9/shop_cash_tile.png")
const SHOP9_DIAMOND := preload("res://assets/ui/shop_settings9/shop_diamond_tile.png")
const SETTINGS9_SOUND := preload("res://assets/ui/shop_settings9/settings_sound.png")
const SETTINGS9_HAPTICS := preload("res://assets/ui/shop_settings9/settings_haptics.png")
const SETTINGS9_PRIVACY := preload("res://assets/ui/shop_settings9/settings_privacy.png")
const MENU9_HEADER := preload("res://assets/ui/shop_settings9/title_blank.png")

var canvas: Control
var cash_label: Label
var _displayed_cash := 0
var _cash_animation_start := 0
var _cash_animation_target := 0
var _cash_counting := false
var _cash_count_tween: Tween
var gems_label: Label
var keys_label: Label
var card_art: Control
var selected_name_label: Label
var overlay: Control
var overlay_safe: Control
var overlay_inset := Vector2.ZERO
# Extra breathing room inside the OS-reported safe area on collection screens.
var overlay_extra_top := 0.0
var overlay_last_safe := Rect2()
var start_button: Button
var hero_stage: TextureRect
var change_button: Button
var mission_panel: Panel
var mission_nodes: Array[Control] = []
var mission_scroll: ScrollContainer
var mission_list: VBoxContainer
var _mission_touch := -1
var _mission_mouse := false
var _mission_start_y := 0.0
var _mission_start_scroll := 0
var _mission_moved := false
var _mission_suppress_until := 0
var action_nodes: Array[Control] = []
var design_h := 1280.0
var wheel_button: BaseButton
var wheel_badge_pos := Vector2.ZERO
var wheel_badge: Control
var streak_button: Button
var streak_badge: Control
var streak_status: Label
var streak_cards: Array[Control] = []
var streak_road
var overlay_cash_label: Label
var overlay_gems_label: Label
var overlay_keys_label: Label
# The ad service holds visual-only notifications across scene changes.
var _ad_collection_running := false
var shop_key_button: Button
var shop_key_status: Label
var shop_key_balance: Label
var shop_cash_button: Button
var shop_cash_status: Label
var shop_diamond_button: Button
var shop_diamond_status: Label
var privacy_options_button: Button
var privacy_options_row: Control
var _peak_purchase_busy := false
var peak_upgrade_modal: Control
var peak_upgrade_stage: Control
var active_locker: Control
var outcome_recovery15: Control
var active_purchase_confirmation: ConfirmationDialog
# Collection swipes begin over cards as well as empty space. A completed drag
# is never allowed to activate the card under the finger.
var character_category := "standard"
var collection_scroll: ScrollContainer
var _collection_touch := -1
var _collection_mouse := false
var _collection_start_y := 0.0
var _collection_start_scroll := 0
var _collection_moved := false
var _collection_suppress_until := 0

func _ready() -> void:
	# The supplied home concept supplies the visual direction only. Balances,
	# character, missions, rewards and all navigation remain live controls.
	var bg := TextureRect.new()
	bg.name = "SelectedHomeConcept"
	bg.texture = HOME_BG
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	canvas = Control.new()
	canvas.name = "HomeCanvas"
	canvas.size = Vector2(W, 1280)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(canvas)
	get_viewport().size_changed.connect(_fit)
	ScreenUtil.watch(self, _fit)
	Ads.changed.connect(_refresh_ad_ui)
	Ads.ad_key_locker_ready.connect(_on_ad_key_locker_ready)
	Ads.reward_credited.connect(_on_ad_reward_credited)
	_build_resources()
	_build_character_stage()
	_build_streak_button()
	_build_action_cards()
	_build_missions()
	_build_start()
	_fit()
	_sync_streak_badge()
	# A won attempt is saved before its result is shown. Reopen it before any
	# home/locker interaction if the process was closed before collection.
	if not GameState.pending_victory15.is_empty():
		_show_saved_victory15()
	else:
		call_deferred("_try_ad_collection")
		if GameState.locker_ready() and Ads.can_present_ad_key_locker():
			call_deferred("_show_pending_locker")

func _show_saved_victory15() -> void:
	if GameState.pending_victory15.is_empty() or is_instance_valid(outcome_recovery15): return
	var screen := OutcomeScreen15.new()
	screen.setup_victory(GameState.pending_victory15)
	screen.victory_finished.connect(_saved_victory_finished15)
	outcome_recovery15 = screen
	add_child(screen)

func _saved_victory_finished15() -> void:
	if is_instance_valid(outcome_recovery15): outcome_recovery15.queue_free()
	outcome_recovery15 = null
	_refresh_values()
	call_deferred("_try_ad_collection")
	if GameState.locker_ready(): call_deferred("_show_pending_locker")

func _on_ad_key_locker_ready() -> void:
	# Never cover a fullscreen ad; the Ads signal is emitted after dismissal.
	call_deferred("_show_pending_locker")

func _show_pending_locker() -> void:
	if GameState.locker_deferred16: return
	if not GameState.locker_ready() or not Ads.can_present_ad_key_locker() or is_instance_valid(active_locker):
		return
	if is_instance_valid(outcome_recovery15) or not GameState.pending_victory15.is_empty(): return
	# A newly earned key must not cover the streak screen while claiming.
	# Saved ad feedback is a non-blocking layer above the board; it must never
	# delay the established automatic locker-opening action.
	if is_instance_valid(overlay) and overlay.name == "WinStreakOverlay": return
	active_locker = LockerRewards.new()
	add_child(active_locker)
	active_locker.completed.connect(_locker_completed)
	active_locker.postponed.connect(_locker_postponed16)

func _locker_postponed16() -> void:
	active_locker = null
	_refresh_values()

func _reopen_locker_from_keys16() -> void:
	if GameState.locker_ready():
		GameState.locker_deferred16 = false
		_show_pending_locker()
	else:
		_open_resource_info("Keys")

func _locker_completed() -> void:
	active_locker = null
	_refresh_values()
	call_deferred("_try_ad_collection")
	if GameState.locker_ready(): call_deferred("_show_pending_locker")

func _on_ad_reward_credited(_kind: String, _amount: int) -> void:
	# A callback can occur while an ad is still fullscreen. Dismissal/changed
	# tries again; no visual event is acknowledged until its animation finishes.
	call_deferred("_try_ad_collection")

func _try_ad_collection() -> void:
	if _ad_collection_running or not is_inside_tree() or not Ads.has_saved_reward_collection(): return
	if is_instance_valid(outcome_recovery15): return
	if not Ads.can_present_ad_key_locker(): return
	var reward: Dictionary = Ads.peek_saved_reward_collection()
	if reward.is_empty(): return
	var kind := String(reward.kind)
	var amount := int(reward.amount)
	if kind not in ["key", "cash", "diamonds"] or amount <= 0: return
	_ad_collection_running = true
	# Draw above the currently open menu, but never intercept a tap. Start in
	# the safe-area center so a scrolled-off ad card cannot hide the animation.
	var layer := Control.new()
	layer.name = "AdRewardCollectionLayer"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.z_index = 100
	add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var safe := ScreenUtil.safe_rect(get_viewport())
	var inverse := layer.get_global_transform().affine_inverse()
	var source := Control.new()
	source.name = "SavedAdRewardOrigin"
	source.position = inverse * (safe.position + safe.size * Vector2(0.5, 0.53))
	source.size = Vector2(1, 1)
	source.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(source)
	var destination: Control
	if is_instance_valid(active_locker):
		# The covered Home header is not a meaningful destination on a vault.
		destination = null
	elif is_instance_valid(overlay):
		destination = overlay_keys_label if kind == "key" else (overlay_cash_label if kind == "cash" else overlay_gems_label)
	else:
		destination = keys_label if kind == "key" else (cash_label if kind == "cash" else gems_label)
	if not is_instance_valid(destination) or not destination.is_visible_in_tree():
		destination = Control.new()
		destination.name = "SavedAdRewardDestination"
		destination.position = inverse * (safe.position + safe.size * Vector2(0.5, 0.14))
		destination.size = Vector2(1, 1)
		destination.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(destination)
	match kind:
		"cash": RewardCollection.show_reward(layer, source, destination, amount)
		"diamonds": RewardCollection.show_diamond_reward(layer, source, destination, amount, true)
		"key": RewardCollection.show_key_reward(layer, source, destination, amount, true)
	var finish := layer.create_tween()
	finish.tween_interval(1.45)
	finish.tween_callback(_complete_ad_collection.bind(int(reward.id), layer))

func _complete_ad_collection(id: int, layer: Control) -> void:
	Ads.acknowledge_saved_reward_collection(id)
	if is_instance_valid(layer): layer.queue_free()
	_ad_collection_running = false
	call_deferred("_try_ad_collection")
	if GameState.locker_ready() and Ads.can_present_ad_key_locker():
		call_deferred("_show_pending_locker")

func _fit() -> void:
	var safe := ScreenUtil.safe_rect(get_viewport())
	_layout_in_safe_rect(safe)
	_layout_overlay(safe)
	_layout_peak_upgrade(safe)

func _layout_overlay(safe: Rect2) -> void:
	overlay_last_safe = safe
	if is_instance_valid(overlay_safe):
		# Content respects the device safe area, then gets additional top room
		# for camera cutouts. Short windows retain a usable content region.
		var extra_top := minf(overlay_extra_top, maxf(0.0, safe.size.y * 0.08))
		var area := Rect2(safe.position + overlay_inset + Vector2(0, extra_top), (safe.size - overlay_inset * 2.0 - Vector2(0, extra_top)).max(Vector2.ONE))
		ScreenUtil.fit_container(overlay_safe, area)

func _overlay_minimum_changed() -> void:
	call_deferred("_reflow_overlay")

func _reflow_overlay() -> void:
	if is_instance_valid(overlay_safe) and overlay_last_safe.has_area():
		_layout_overlay(overlay_last_safe)

func _layout_in_safe_rect(safe: Rect2) -> void:
	var s := minf(safe.size.x / W, safe.size.y / MIN_H)
	design_h = maxf(MIN_H, safe.size.y / s)
	canvas.scale = Vector2(s, s)
	canvas.position = safe.position + (safe.size - Vector2(W, design_h) * s) * 0.5
	# Anchoring the menu and missions to the bottom leaves a spacious spotlight
	# on tall phones and compresses it gracefully on shorter phone screens.
	var start_y := design_h - 228.0
	if start_button:
		start_button.position = Vector2(112, start_y)
	var missions_y := start_y - 376.0
	if mission_panel:
		mission_panel.position = Vector2(34, missions_y)
	var actions_y := missions_y - 154.0
	for n in action_nodes:
		n.position.y = actions_y
	if streak_button:
		streak_button.position = Vector2(582, 142)
		if streak_badge: streak_badge.position = streak_button.position + Vector2(104, -3)
	if wheel_button:
		wheel_badge_pos = wheel_button.position + Vector2(118, -9)
		if wheel_badge:
			wheel_badge.position = wheel_badge_pos
	# The whole visible character is now the selector hit target. Removing the
	# title and separate CHARACTERS button gives the spotlight more space.
	var name_y := actions_y - 46.0
	if selected_name_label:
		selected_name_label.position = Vector2(140, name_y)
	var stage_top := 126.0
	var stage_bottom := name_y - 6.0
	var stage_size := minf(440.0, maxf(190.0, stage_bottom - stage_top))
	var stage_y := stage_top + (stage_bottom - stage_top - stage_size) * 0.5
	if hero_stage:
		# Enlarge the artwork only, not the character rig or touch target.
		var platform_size := stage_size * 1.06
		# At very tall aspect ratios the streak gift sits beside the stage;
		# nudge the enlarged plate slightly left rather than cover that button.
		var platform_x := minf((W - platform_size) * 0.5, 580.0 - platform_size)
		hero_stage.position = Vector2(platform_x, stage_y - (platform_size - stage_size) * 0.5)
		hero_stage.size = Vector2(platform_size, platform_size)
	if card_art:
		# A generous transparent frame preserves the larger hero while keeping
		# long equipped weapons inside the animated preview as the arms move.
		card_art.position = Vector2((W - stage_size * 1.12) * 0.5, stage_y - stage_size * 0.02)
		card_art.size = Vector2(stage_size * 1.12, stage_size * 0.98)
	if change_button:
		# Cover the entire preview frame as well as the stage. The Streak button
		# is a later sibling and remains above this transparent touch surface.
		change_button.position = Vector2((W - stage_size * 1.12) * 0.5, stage_y - stage_size * 0.02)
		change_button.size = Vector2(stage_size * 1.12, stage_size * 1.02)

func _font(size: int, outline: int = 0) -> Label:
	var l := Label.new()
	var fv := FontVariation.new()
	fv.base_font = FONT
	fv.variation_embolden = 1.2
	l.add_theme_font_override("font", fv)
	l.add_theme_font_size_override("font_size", size)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", Color("121a21"))
	return l

func _box(bg: Color, border: Color, radius: int, bw: int = 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s

func _raised_box(bg: Color, border: Color, radius: int, bw: int = 4) -> StyleBoxFlat:
	var s := _box(bg, border, radius, bw)
	s.shadow_color = Color(0.03, 0.02, 0.04, 0.65)
	s.shadow_size = 5
	s.shadow_offset = Vector2(0, 4)
	return s

func _icon_button(tex: Texture2D, pos: Vector2, size: float, cb: Callable, node_name: String) -> TextureButton:
	var b := TextureButton.new()
	b.name = node_name
	b.texture_normal = tex
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.position = pos
	b.custom_minimum_size = Vector2(size, size)
	b.size = Vector2(size, size)
	b.pressed.connect(cb)
	canvas.add_child(b)
	return b

func _badge(parent_pos: Vector2) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", _box(Color("ffbd38"), Color("17242c"), 15, 3))
	p.position = parent_pos
	p.size = Vector2(31, 31)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(p)
	var l := _font(23, 0)
	l.text = "!"
	l.add_theme_color_override("font_color", Color("15252c"))
	l.position = Vector2(0, -3)
	l.size = Vector2(31, 31)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return p

func _build_resources() -> void:
	var cash := _resource_pill("Cash", Vector2(24, 20), preload("res://assets/ui/cash.png"))
	cash_label = cash.get_meta("value_label")
	cash_label.name = "CashValue"
	var gems := _resource_pill("Diamonds", Vector2(198, 20), preload("res://assets/ui/gem.png"))
	gems_label = gems.get_meta("value_label")
	gems_label.name = "GemsValue"
	var keys := _resource_pill("Keys", Vector2(372, 20), preload("res://assets/ui/v72/key.png"))
	keys_label = keys.get_meta("value_label")
	keys_label.name = "KeysValue"
	# Tap the key/count portion (the separate + still opens Shop) to resume a
	# postponed board. This never creates, clears or rerolls a saved board.
	var resume := Button.new()
	resume.name = "OpenPendingLockerButton"
	resume.tooltip_text = "Keys and saved locker rewards"
	resume.position = Vector2(0, 0); resume.size = Vector2(124, 98)
	for state in ["normal", "hover", "pressed", "focus"]: resume.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	resume.pressed.connect(_reopen_locker_from_keys16)
	keys.add_child(resume)
	_refresh_values()
	var setting := Button.new()
	setting.name = "SettingsButton"
	setting.tooltip_text = "Settings"
	setting.position = Vector2(553, 20)
	setting.size = Vector2(143, 98)
	setting.add_theme_stylebox_override("normal", _raised_box(Color("0051bf"), Color("08cfff"), 20, 5))
	setting.add_theme_stylebox_override("hover", _raised_box(Color("1977e3"), Color("8cecff"), 20, 5))
	setting.add_theme_stylebox_override("pressed", _raised_box(Color("00388e"), Color("068ac7"), 20, 5))
	setting.pressed.connect(_open_settings)
	canvas.add_child(setting)
	var gear := TextureRect.new()
	gear.texture = preload("res://assets/ui/home_reference10/gear.png")
	gear.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gear.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gear.position = Vector2(34, 10)
	gear.size = Vector2(76, 76)
	gear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	setting.add_child(gear)

func _resource_pill(kind: String, pos: Vector2, icon: Texture2D) -> Panel:
	var p := Panel.new()
	p.name = kind + "Pill"
	p.position = pos
	p.size = Vector2(168, 98)
	p.add_theme_stylebox_override("panel", _raised_box(Color("0047a9"), Color("08cfff"), 20, 5))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(p)
	var ic := TextureRect.new()
	ic.name = kind + "Icon"
	ic.texture = icon
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# Larger artwork, still centred in the pill and separate from the value and
	# the existing information button. The pill itself does not move.
	ic.position = Vector2(3, 19)
	ic.size = Vector2(60, 60)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(ic)
	var value := _font(26, 2)
	value.position = Vector2(64, 25)
	value.size = Vector2(56, 48)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.clip_text = true
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(value)
	p.set_meta("value_label", value)
	# Each resource plus opens the same separate, non-weapon shop.
	# Icon, amount and button all share the same horizontal centreline.
	var plus := Button.new()
	plus.name = kind + "Button"
	plus.tooltip_text = "Open shop"
	plus.text = "+"
	plus.position = Vector2(125, 30)
	plus.size = Vector2(38, 38)
	plus.add_theme_font_override("font", FONT)
	plus.add_theme_font_size_override("font_size", 22)
	plus.add_theme_color_override("font_color", Color("0e534f"))
	for state_name in ["normal", "hover", "pressed"]:
		var colour := Color("ffcc50") if state_name == "normal" else (Color("ffe083") if state_name == "hover" else Color("dca739"))
		var style := _box(colour, Color("6c4319"), 10, 2)
		style.content_margin_left = 0; style.content_margin_right = 0
		style.content_margin_top = 0; style.content_margin_bottom = 0
		plus.add_theme_stylebox_override(state_name, style)
	plus.pressed.connect(_open_shop)
	p.add_child(plus)
	return p

func _open_resource_info(kind: String) -> void:
	match kind:
		"Cash": _popup("Cash", "Earn cash by defeating guards, completing levels and missions.")
		"Diamonds": _popup("Diamonds", "Some guards carry diamonds. Bonus levels and locker rewards can also give diamonds. Use them to unlock Superior characters.")
		"Keys": _popup("Keys", "Find keys in some levels. Collect three, then finish a level to open the locker rewards.")

func _build_character_stage() -> void:
	hero_stage = TextureRect.new()
	hero_stage.name = "CharacterSpotlight"
	hero_stage.texture = STAGE
	hero_stage.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero_stage.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(hero_stage)
	card_art = AnimatedLookPreview.new()
	card_art.name = "SelectedAssassinPortrait"
	var equipped := FiveLooks.read_selection()
	card_art.configure(FiveLooks.playable(equipped.look), equipped.weapon)
	card_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(card_art)
	selected_name_label = _reference_label(29, 4)
	selected_name_label.name = "SelectedAssassinName"
	selected_name_label.text = String(FiveLooks.LOOK_NAMES[FiveLooks.visible_slot(FiveLooks.read_selection().look)]).to_upper()
	selected_name_label.size = Vector2(440, 38)
	selected_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selected_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	selected_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(selected_name_label)
	# A transparent button exactly overlays the stage and displayed rig. It is
	# at least as large as the visible portrait and retains normal touch focus.
	change_button = Button.new()
	change_button.name = "CharacterSpotlightButton"
	change_button.tooltip_text = "Choose character"
	change_button.flat = true
	for state_name in ["normal", "hover", "pressed", "focus"]:
		change_button.add_theme_stylebox_override(state_name, StyleBoxEmpty.new())
	change_button.pressed.connect(_open_assassins)
	canvas.add_child(change_button)

func _build_streak_button() -> void:
	streak_button = Button.new()
	streak_button.name = "WinStreakButton"
	streak_button.tooltip_text = "Win Streak"
	streak_button.flat = true
	streak_button.size = Vector2(128, 145)
	for state in ["normal", "hover", "pressed", "focus"]:
		streak_button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	streak_button.pressed.connect(_open_win_streak)
	canvas.add_child(streak_button)
	var flame := TextureRect.new()
	flame.name = "WinStreakFlameArtwork"
	flame.texture = STREAK_FIRE
	flame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	flame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	flame.position = Vector2(14, -3); flame.size = Vector2(100, 96)
	flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	streak_button.add_child(flame)
	for item in [["WIN", Color.WHITE, 87.0], ["STREAK", Color("ffe02d"), 111.0]]:
		var label := _reference_label(24, 4, item[1])
		label.text = item[0]; label.position = Vector2(0, item[2]); label.size = Vector2(128, 30)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		streak_button.add_child(label)
	streak_badge = _badge(Vector2.ZERO)
	streak_badge.name = "WinStreakBadge"

func _build_action_cards() -> void:
	var knives := _action_card("KnivesButton", "KNIVES", HOME_KNIFE, HOME_CYAN, 108.0, _open_knives)
	action_nodes.append(knives)
	wheel_button = _action_card("WheelButton", "WHEEL", HOME_WHEEL, HOME_PURPLE, 286.0, _spin_wheel)
	action_nodes.append(wheel_button)
	var shop := _action_card("ShopButton", "SHOP", HOME_SHOP, HOME_CYAN, 464.0, _open_shop)
	action_nodes.append(shop)
	if GameState.can_spin_wheel():
		wheel_badge = _badge(Vector2.ZERO)

func _action_card(node_name: String, title: String, icon: Texture2D, frame: Texture2D, x: float, cb: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.position = Vector2(x, 0)
	b.size = Vector2(148, 132)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := StyleBoxTexture.new()
		style.texture = frame
		if state == "pressed": style.modulate_color = Color(0.8, 0.8, 0.8)
		if state == "hover": style.modulate_color = Color(1.1, 1.1, 1.1)
		b.add_theme_stylebox_override(state, style)
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color.TRANSPARENT; focus.border_color = Color.WHITE
	focus.set_border_width_all(2); focus.set_corner_radius_all(15)
	b.add_theme_stylebox_override("focus", focus)
	b.pressed.connect(cb)
	canvas.add_child(b)
	var art := TextureRect.new()
	art.name = "ActionArtwork"
	art.texture = icon
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.position = Vector2(16, 4); art.size = Vector2(116, 82)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(art)
	var label := _reference_label(29, 4)
	label.text = title; label.position = Vector2(0, 88); label.size = Vector2(148, 38)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(label)
	return b

func _spin_wheel() -> void:
	_close_overlay()
	overlay = LuckyWheelScript.new()
	add_child(overlay)
	overlay.closed.connect(_on_wheel_closed)

func _on_wheel_closed() -> void:
	overlay = null
	_refresh_values()
	_sync_wheel_badge()

func _sync_wheel_badge() -> void:
	if wheel_button == null:
		return
	if wheel_badge != null and not GameState.can_spin_wheel():
		wheel_badge.queue_free()
		wheel_badge = null
	elif wheel_badge == null and GameState.can_spin_wheel():
		wheel_badge = _badge(wheel_badge_pos)

func _build_missions() -> void:
	mission_panel = Panel.new()
	mission_panel.name = "MissionsPanel"
	mission_panel.size = Vector2(652, 360)
	mission_panel.add_theme_stylebox_override("panel", _raised_box(Color("0058c8"), Color("09ddff"), 24, 5))
	mission_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(mission_panel)
	var title := _reference_label(37, 5, Color("30e8ff"))
	title.text = "MISSIONS"
	title.position = Vector2(24, 8)
	title.size = Vector2(300, 48)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mission_panel.add_child(title)
	var hint := _reference_label(20, 3)
	hint.text = "SWIPE FOR MORE"
	hint.position = Vector2(350, 17)
	hint.size = Vector2(270, 32)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mission_panel.add_child(hint)
	mission_scroll = ScrollContainer.new()
	mission_scroll.name = "MissionScroll"
	mission_scroll.position = Vector2(12, 61)
	mission_scroll.size = Vector2(628, 280)
	mission_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mission_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	mission_scroll.follow_focus = true
	mission_panel.add_child(mission_scroll)
	mission_list = VBoxContainer.new()
	mission_list.name = "MissionList"
	mission_list.custom_minimum_size.x = 612.0
	mission_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mission_list.add_theme_constant_override("separation", 8)
	mission_scroll.add_child(mission_list)
	_populate_missions()

func _populate_missions() -> void:
	for old in mission_nodes:
		mission_list.remove_child(old)
		old.queue_free()
	mission_nodes.clear()
	mission_nodes.append(_mission_card(1, "ELIMINATE TARGETS", "Progress: %d / 30" % mini(GameState.total_kills, 30), 150, GameState.total_kills >= 30, GameState.mission1_claimed, preload("res://assets/ui/target.png")))
	mission_nodes.append(_mission_card(2, "FREE SUPPLY DROP", "OFFLINE BONUS", 200, true, GameState.mission2_claimed, preload("res://assets/environment/depot/crate_real_top.png")))
	mission_nodes.append(_mission_card(3, "NO DAMAGE CHALLENGE", "Level perfect: %d / 1" % mini(GameState.flawless_count, 1), 200, GameState.flawless_count >= 1, GameState.mission3_claimed, MISSION_HEART))
	for i in range(GameState.MISSION_MILESTONES.size()):
		var milestone: Dictionary = GameState.MISSION_MILESTONES[i]
		var value := GameState.mission_progress(String(milestone.stat))
		var goal := int(milestone.goal)
		var icon: Texture2D = preload("res://assets/ui/target.png")
		if milestone.icon == "heart": icon = MISSION_HEART
		elif milestone.icon == "key": icon = preload("res://assets/ui/v72/key.png")
		mission_nodes.append(_mission_card(i + 4, String(milestone.title), "Progress: %d / %d" % [mini(value, goal), goal], int(milestone.reward), value >= goal, bool(GameState.mission_claims.get(String(milestone.id), false)), icon))

func _mission_card(index: int, title: String, progress: String, prize: int, complete: bool, claimed: bool, icon: Texture2D) -> Panel:
	var p := Panel.new()
	p.name = "Mission%d" % index
	p.custom_minimum_size = Vector2(612, 88)
	p.size = Vector2(612, 88)
	p.add_theme_stylebox_override("panel", _box(Color("003482"), Color("001c55"), 16, 3))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mission_list.add_child(p)
	var ic := TextureRect.new()
	ic.name = "MissionHeartArtwork" if icon == MISSION_HEART else "MissionArtwork"
	ic.texture = icon
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.position = Vector2(10, 11)
	ic.size = Vector2(63, 63)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(ic)
	var t := _reference_label(24, 3)
	t.text = title
	t.position = Vector2(80, 9)
	t.size = Vector2(325, 38)
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.clip_text = true
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(t)
	var pr := _reference_label(19, 2, Color("b7eaff"))
	pr.text = progress
	pr.position = Vector2(80, 48)
	pr.size = Vector2(310, 30)
	pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(pr)
	var btn := Button.new()
	btn.name = "Mission%dButton" % index
	btn.position = Vector2(408, 15)
	btn.size = Vector2(190, 58)
	var claimable := complete and not claimed
	var bg := Color("48d968") if claimable else (Color("718aaa") if claimed else Color("718aaa"))
	var edge := Color("126b3d") if claimable else Color("193e7a")
	var style := _raised_box(bg, edge, 13, 3)
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("disabled", style)
	btn.add_theme_stylebox_override("hover", style)
	btn.disabled = claimed or not complete
	btn.pressed.connect(_claim_mission.bind(index))
	p.add_child(btn)
	if claimable:
		btn.clip_contents = true
		var sweep := ColorRect.new()
		sweep.name = "ClaimButtonShine"
		sweep.color = Color.WHITE
		sweep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var material := ShaderMaterial.new()
		material.shader = ShineShader
		material.set_shader_parameter("rounded_button", true)
		material.set_shader_parameter("shine_color", Color(1.0, 1.0, 0.82, 0.54))
		sweep.material = material
		btn.add_child(sweep)
		sweep.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var label := _reference_label(24, 3)
	label.name = "MissionClaimLabel"
	label.text = "CLAIMED" if claimed else ("CLAIM %d" % prize if claimable else "PRIZE %d" % prize)
	label.position = Vector2(0, 3)
	label.size = Vector2(190, 50)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(label)
	return p

func _claim_mission(index: int) -> void:
	# A swipe beginning on CLAIM must never spend or claim accidentally.
	if _mission_moved or Time.get_ticks_msec() < _mission_suppress_until:
		return
	# Keep the original state until the complete claim reaches disk. A failed
	# write must not mark the mission claimed or play a misleading animation.
	var previous_claims: Dictionary = GameState.mission_claims.duplicate(true)
	var previous_flags := [GameState.mission1_claimed, GameState.mission2_claimed, GameState.mission3_claimed]
	var reward := 0
	if index == 1 and GameState.total_kills >= 30 and not GameState.mission1_claimed:
		GameState.mission1_claimed = true
		reward = 150
	elif index == 2 and not GameState.mission2_claimed:
		GameState.mission2_claimed = true
		reward = 200
	elif index == 3 and GameState.flawless_count >= 1 and not GameState.mission3_claimed:
		GameState.mission3_claimed = true
		reward = 200
	elif index >= 4 and index - 4 < GameState.MISSION_MILESTONES.size():
		var mission: Dictionary = GameState.MISSION_MILESTONES[index - 4]
		var id := String(mission.id)
		if not bool(GameState.mission_claims.get(id, false)) and GameState.mission_progress(String(mission.stat)) >= int(mission.goal):
			GameState.mission_claims[id] = true
			reward = int(mission.reward)
	if reward > 0:
		GameState.cash += reward
		if not GameState.save_game():
			GameState.cash -= reward
			GameState.mission1_claimed = previous_flags[0]
			GameState.mission2_claimed = previous_flags[1]
			GameState.mission3_claimed = previous_flags[2]
			GameState.mission_claims = previous_claims
			return
		# Update the pressed card in place. Never remove a Button while Godot is
		# dispatching its touch event; this also preserves the scroll position.
		var card: Control = mission_nodes[index - 1]
		var button := card.find_child("Mission%dButton" % index, true, false) as Button
		if button != null:
			var claimed_style := _raised_box(Color("718aaa"), Color("193e7a"), 13, 3)
			for style_name in ["normal", "disabled", "hover"]:
				button.add_theme_stylebox_override(style_name, claimed_style)
			button.disabled = true
			var sweep := button.get_node_or_null("ClaimButtonShine")
			if sweep != null:
				button.remove_child(sweep)
				sweep.queue_free()
			var label := button.get_node_or_null("MissionClaimLabel") as Label
			if label != null: label.text = "CLAIMED"
		# The wallet and claimed flag were already saved as one transaction.
		# Only the visible counter is interpolated; repeated claims retarget from
		# its current display value, never paying or saving from the animation.
		_animate_mission_cash()
		_refresh_values()
		RewardCollection.show_reward(canvas, card, cash_label, reward)

const RANGE_GROUPS := [
	["guard","soldier","officer","swat","heavy","engineer","medic","sniper"],
	["bomber","shield","mutant","boss","breacher","tracker","sentry"]
]
var _range_fire: Button
var _range_audio: AudioStreamPlayer
var _range_rig: Node2D
var _range_left := 0.0
var _range_lock := 0.0
var _range_interval := 0.0

func _range_button(button: Button, color: Color, size: int) -> void:
	ActionSkin.apply(button, color, 23)
	button.add_theme_font_override("font", REFERENCE_FONT)
	button.add_theme_font_size_override("font_size", size)
	button.add_theme_constant_override("outline_size", 5)
	button.add_theme_color_override("font_outline_color", Color("071128"))

func _start_campaign() -> void:
	if GameState.current_level == 1 and GameState.unlocked_level == 1 and GameState.pending_bonus_level == 0 and not GameState.has_meta("range_seen"):
		_open_range(0, true)
	else:
		GameState.start_level(GameState.current_level)

func _open_range(page: int, before_campaign: bool, test_level := 0) -> void:
	var content := _reference_screen_base("Gun Range")
	overlay.name = "GunRange%d" % (page + 1)
	var stage := GameState.current_level if test_level == 0 else test_level
	var sheet := collection_scroll.get_parent()
	var top := VBoxContainer.new()
	sheet.add_child(top)
	sheet.move_child(top, collection_scroll.get_index())
	var title := _reference_label(34, 4, Color("ffde55"))
	title.text = "TEST %d / 2    •    %s" % [page + 1, "PATROL & SUPPORT" if page == 0 else "SPECIAL WEAPONS"]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(title)
	var hint := _reference_label(24)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.text = "Tap FIRE for 3 seconds. Tap STOP to end early." if GameState.sound_enabled and Sfx.enabled else "Sound is off. Enable it in Settings."
	top.add_child(hint)
	var speeds := HBoxContainer.new()
	top.add_child(speeds)
	var levels := [1,100,2000]
	if not levels.has(GameState.current_level): levels.insert(1,GameState.current_level)
	for number: int in levels:
		var rate := Button.new()
		rate.name = "Rate%d" % number
		rate.text = "LV %d" % number
		rate.custom_minimum_size.y = 64
		rate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_range_button(rate, Color("ffbb29") if number == stage else Color("1260bd"), 24)
		rate.pressed.connect(_open_range.bind(page, before_campaign, number))
		speeds.add_child(rate)
	_range_audio = AudioStreamPlayer.new()
	_range_audio.max_polyphony = 6
	overlay.add_child(_range_audio)
	for unit: String in RANGE_GROUPS[page]:
		_range_lane(content, unit, stage)
	# Keep navigation reachable while the enemy cards scroll.
	var nav := HBoxContainer.new()
	sheet.add_child(nav)
	if page == 1 or before_campaign:
		var back := Button.new()
		back.name = "RangeBack" if page else "SkipRange"
		back.custom_minimum_size = Vector2(184,78)
		back.text = "BACK" if page else "SKIP"
		_range_button(back, Color("3696ef"), 27)
		if page: back.pressed.connect(_open_range.bind(0, before_campaign, stage))
		else: back.pressed.connect(_leave_range)
		nav.add_child(back)
	var next := Button.new()
	next.name = "RangeNext"
	next.custom_minimum_size = Vector2(0,78)
	next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next.text = "NEXT TEST" if page == 0 else ("START LEVEL 1" if before_campaign else "DONE")
	_range_button(next, Color("ffca38"), 30)
	next.pressed.connect(func():
		if page == 0: _open_range(1, before_campaign, stage)
		elif before_campaign: _leave_range()
		else: _open_settings())
	nav.add_child(next)

func _leave_range() -> void:
	GameState.set_meta("range_seen", true)
	_close_overlay()
	GameState.start_level(1)

func _range_lane(content: VBoxContainer, unit: String, stage: int) -> void:
	var level = load("res://scripts/game/level.gd")
	var interval: float = level.enemy_shot_interval(unit, stage)
	var clip := Sfx.gun_clip(unit)
	var own := clip == "shot_" + unit
	var lane := Panel.new()
	lane.name = "Lane_" + unit
	lane.custom_minimum_size = Vector2(0, 174)
	lane.add_theme_stylebox_override("panel", _raised_box(Color("053475"),Color("19bdf2"),20))
	content.add_child(lane)
	var rig := preload("res://scripts/game/six_enemy_rig.gd").new()
	rig.setup(unit)
	rig.position = Vector2(70,83)
	rig.rotation = PI / 2
	rig.scale = Vector2.ONE * 1.37
	lane.add_child(rig)
	var label := _reference_label(31, 4)
	label.text = unit.capitalize()
	label.position = Vector2(205,9)
	lane.add_child(label)
	var gun := _reference_label(25, 3, Color("99efff"))
	gun.text = level.ENEMY_PROFILES[unit].weapon
	gun.position = Vector2(205,47)
	lane.add_child(gun)
	var speed := _reference_label(24, 3)
	# Combat checks shot_lock once per physics step.
	var tick := 1.0 / Engine.physics_ticks_per_second
	var cadence := ceilf(interval / tick) * tick
	speed.text = "%.2f shots/s   •   %d ms" % [1.0/cadence, roundi(cadence*1000)]
	speed.position = Vector2(205,82)
	lane.add_child(speed)
	var status := _reference_label(22, 3, Color("91ffa9") if own else Color("ffdb67"))
	var source := "Generic" if clip == "shot" else clip.trim_prefix("shot_").capitalize()
	status.text = "Ready   •   " + clip + ".wav" if own else "Using %s   •   Need shot_%s.mp3" % [source, unit]
	status.position = Vector2(205,125)
	lane.add_child(status)
	var fire := Button.new()
	fire.name = "Fire_" + unit
	fire.set_meta("apex_suppress_ui_tap", true)
	fire.position = Vector2(500,25)
	fire.size = Vector2(144,78)
	fire.text = "FIRE"
	_range_button(fire,Color("48da6c"),28)
	lane.add_child(fire)
	fire.pressed.connect(func():
		if not _setting_action_allowed(): return
		var same := _range_fire == fire
		_stop_range()
		if same: return
		_range_fire = fire
		fire.text = "STOP"
		_range_rig = rig
		_range_audio.stream = Sfx.streams.get(clip)
		_range_audio.volume_db = Sfx.gun_volume(unit)
		_range_interval = interval
		_range_left = 3.0
		_range_shot())

func _range_shot() -> void:
	_range_rig.play_anim("shoot", true)
	if GameState.sound_enabled and Sfx.enabled and _range_audio.stream != null:
		_range_audio.play()
	_range_lock = _range_interval

func _physics_process(delta: float) -> void:
	if not is_instance_valid(_range_fire): return
	_range_left -= delta
	_range_lock -= delta
	if _range_left <= 0.0:
		_stop_range()
	elif _range_lock <= 0.0:
		_range_shot()

func _stop_range() -> void:
	if is_instance_valid(_range_fire): _range_fire.text = "FIRE"
	if is_instance_valid(_range_audio): _range_audio.stop()
	_range_fire = null
	_range_rig = null


func _build_start() -> void:
	var b := Button.new()
	b.name = "StartGameButton"
	start_button = b
	b.size = Vector2(496, 140)
	ActionSkin.apply(b, Color("ffca38"), 33)
	b.pressed.connect(_start_campaign)
	b.clip_contents = true
	b.pivot_offset = b.size * 0.5
	canvas.add_child(b)
	# Scale stays >= 1.0, so the real touch target never shrinks as it pulses.
	var pulse := create_tween().set_loops()
	pulse.tween_property(b, "scale", Vector2.ONE * 1.018, 1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulse.tween_property(b, "scale", Vector2.ONE, 1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var shine := ColorRect.new()
	shine.name = "StartButtonShine"
	shine.color = Color.WHITE
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = ShineShader
	material.set_shader_parameter("rounded_button", true)
	material.set_shader_parameter("shine_color", Color(1.0, 0.98, 0.82, 0.42))
	shine.material = material
	b.add_child(shine)
	shine.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title := _reference_label(53, 0)
	title.name = "StartGameTitle"
	title.text = "START GAME"
	title.add_theme_color_override("font_color", Color("281b0d"))
	title.position = Vector2(0, 7)
	title.size = Vector2(496, 72)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(title)
	var lv := _reference_label(23, 0)
	lv.name = "CurrentLevelLabel"
	lv.add_theme_color_override("font_color", Color("482607"))
	lv.text = "BONUS AFTER LEVEL %d" % GameState.pending_bonus_level if GameState.pending_bonus_level > 0 else "LEVEL %d" % GameState.current_level
	lv.position = Vector2(90, 79)
	lv.size = Vector2(316, 39)
	lv.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(lv)

func _fit_amount(label: Label) -> void:
	# Preserve exact large saved balances without overlapping the neighboring
	# label/button. Scale the amount text only as much as its actual width needs.
	var size := 26
	var font := label.get_theme_font("font")
	# Even a 19-digit in-memory value must not be clipped by the narrow Home
	# pill; ordinary balances retain the original 26-point maximum.
	while size > 4 and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > label.size.x - 3.0:
		size -= 1
	label.add_theme_font_size_override("font_size", size)

func _set_displayed_cash(amount: int) -> void:
	_displayed_cash = maxi(0, amount)
	if is_instance_valid(cash_label):
		cash_label.text = str(_displayed_cash)
		_fit_amount(cash_label)

func _cash_animation_step(progress: float) -> void:
	var delta := _cash_animation_target - _cash_animation_start
	_set_displayed_cash(_cash_animation_start + int(round(float(delta) * clampf(progress, 0.0, 1.0))))

func _animate_mission_cash() -> void:
	if _cash_count_tween != null and _cash_count_tween.is_valid():
		_cash_count_tween.kill()
	_cash_animation_start = _displayed_cash
	_cash_animation_target = GameState.cash
	if _cash_animation_target <= _cash_animation_start:
		_cash_counting = false
		_set_displayed_cash(GameState.cash)
		return
	_cash_counting = true
	_cash_count_tween = create_tween()
	_cash_count_tween.tween_method(_cash_animation_step, 0.0, 1.0, 1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_cash_count_tween.finished.connect(func():
		_cash_counting = false
		_set_displayed_cash(GameState.cash))

func _refresh_values() -> void:
	# An unrelated balance change (ad or purchase) supersedes the presentation
	# rather than being overwritten later by a stale animation target.
	if _cash_counting and GameState.cash != _cash_animation_target:
		if _cash_count_tween != null and _cash_count_tween.is_valid(): _cash_count_tween.kill()
		_cash_counting = false
	if not _cash_counting:
		_set_displayed_cash(GameState.cash)
	if gems_label:
		gems_label.text = str(GameState.gems)
		_fit_amount(gems_label)
	if keys_label:
		keys_label.text = str(GameState.displayed_key_count())
		_fit_amount(keys_label)
	_update_overlay_wallet()
	_sync_streak_badge()

func _update_overlay_wallet() -> void:
	# Overlay amounts are the actual saved economy, not a presentation tween.
	if is_instance_valid(overlay_cash_label):
		overlay_cash_label.text = str(GameState.cash)
		_fit_amount(overlay_cash_label)
	if is_instance_valid(overlay_gems_label):
		overlay_gems_label.text = str(GameState.gems)
		_fit_amount(overlay_gems_label)
	if is_instance_valid(overlay_keys_label):
		overlay_keys_label.text = str(GameState.displayed_key_count())
		_fit_amount(overlay_keys_label)

func _character_portrait(_id: String) -> Texture2D:
	return FiveLooks.portrait(FiveLooks.playable(FiveLooks.read_selection().look))

func _refresh_card() -> void:
	if card_art:
		card_art.configure(FiveLooks.playable(FiveLooks.read_selection().look), FiveLooks.read_selection().weapon)
	if selected_name_label:
		selected_name_label.text = String(FiveLooks.LOOK_NAMES[FiveLooks.visible_slot(FiveLooks.read_selection().look)]).to_upper()

# ---------------- Full-screen collection screens ----------------

# These collection screens use reference-derived raster frames.  Live labels,
# buttons, character rigs, weapon art and purchase logic remain separate nodes.
func _reference_texture(filename: String) -> Texture2D:
	return load(REFERENCE_ART + filename) as Texture2D

func _reference_style(filename: String, edge := 0.0) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = _reference_texture(filename)
	style.texture_margin_left = edge; style.texture_margin_right = edge
	style.texture_margin_top = edge; style.texture_margin_bottom = edge
	style.content_margin_left = 0; style.content_margin_right = 0
	style.content_margin_top = 0; style.content_margin_bottom = 0
	return style

func _reference_label(font_size: int, outline := 3, colour := Color.WHITE) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", REFERENCE_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", outline)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", Color("071128"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _reference_image(filename: String, node_name := "") -> TextureRect:
	var image := TextureRect.new()
	if not node_name.is_empty(): image.name = node_name
	image.texture = _reference_texture(filename)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return image

func _reference_button_style(button: Button, filename: String) -> void:
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := _reference_style(filename)
		if state == "pressed": style.modulate_color = Color(0.82, 0.82, 0.82, 1.0)
		button.add_theme_stylebox_override(state, style)
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color(0, 0, 0, 0)
	focus.border_color = Color(1, 1, 1, 0.95)
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(12)
	button.add_theme_stylebox_override("focus", focus)

func _reference_heading_line(heading: String, title_color: Color, line_color: Color, node_name: String, font_size := 31, line_end := 0.28, height := 42.0) -> Control:
	var row := Control.new()
	row.custom_minimum_size = Vector2(0, height)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for right in [false, true]:
		var gradient := Gradient.new()
		var clear := Color(line_color.r, line_color.g, line_color.b, 0.0)
		gradient.set_color(0, line_color if right else clear)
		gradient.set_color(1, clear if right else line_color)
		var texture := GradientTexture1D.new()
		texture.gradient = gradient
		texture.width = 256
		var line := TextureRect.new()
		line.texture = texture
		line.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		line.stretch_mode = TextureRect.STRETCH_SCALE
		line.anchor_left = 1.0 - line_end if right else 0.035
		line.anchor_right = 0.965 if right else line_end
		line.offset_top = height * 0.5 - 3; line.offset_bottom = height * 0.5 + 3
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(line)
	var title := _reference_label(font_size, 4 if font_size > 25 else 3, title_color)
	title.name = node_name
	title.text = heading
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_child(title)
	return row

func _layout_reference_portrait(stage: Control, portrait: Control) -> void:
	if not is_instance_valid(stage) or not is_instance_valid(portrait): return
	# Landscape screens show a larger, scrollable portrait column instead of
	# shrinking five rows into the short viewport or distorting card geometry.
	var factor := clampf(stage.size.x / maxf(1.0, stage.size.y * 0.75), 1.0, 1.5)
	factor = minf(factor, stage.size.x / 688.0)
	factor = maxf(factor, 0.001)
	portrait.scale = Vector2.ONE * factor
	portrait.position = Vector2((stage.size.x - 688.0 * factor) * 0.5, 0)
	portrait.size = Vector2(688.0, stage.size.y / factor)

func _reference_screen_base(title: String) -> VBoxContainer:
	_close_overlay()
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	# The artwork covers the entire game viewport, including the area around
	# a cutout. Only controls are inset, so the old dark frame is gone.
	var background := _reference_image("blue_skull_background.png", "ReferenceBlueSkullPattern")
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(background)
	var safe := ScreenUtil.safe_rect(get_viewport())
	var margin := MarginContainer.new()
	overlay_safe = margin
	margin.minimum_size_changed.connect(_overlay_minimum_changed)
	overlay_inset = Vector2.ZERO
	overlay_extra_top = 44.0
	_layout_overlay(safe)
	overlay.add_child(margin)
	# The background stays fullscreen on wide devices; the interactive cards
	# retain their portrait proportions and scroll instead of stretching.
	var stage := Control.new()
	stage.name = "ReferenceSelectionStage"
	stage.custom_minimum_size = Vector2(688, 260)
	margin.add_child(stage)
	var portrait := Control.new()
	portrait.name = "ReferencePortraitColumn"
	stage.add_child(portrait)
	stage.resized.connect(_layout_reference_portrait.bind(stage, portrait))
	_layout_reference_portrait(stage, portrait)
	# Do not cover the character grid with a translucent dark sheet: the
	# full-screen patterned backdrop remains visible between the live cards.
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	portrait.add_child(panel)
	var inner := MarginContainer.new()
	inner.add_theme_constant_override("margin_left", 8)
	inner.add_theme_constant_override("margin_right", 8)
	inner.add_theme_constant_override("margin_top", 5)
	inner.add_theme_constant_override("margin_bottom", 6)
	panel.add_child(inner)
	var sheet := VBoxContainer.new()
	sheet.name = "ReferenceSelectionSheet"
	sheet.add_theme_constant_override("separation", 7)
	inner.add_child(sheet)
	var head := Control.new()
	head.name = "ReferenceSelectionHeader"
	head.custom_minimum_size = Vector2(0, 72)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.add_child(head)
	var character_screen := title == "Choose Character"
	var title_art := _reference_image("title_character_full.png" if character_screen else "title_weapon_character_style.png", "GlossySelectionTitle")
	var simple_menu := title in ["SHOP", "Settings", "Win Streak", "Gun Range"]
	if simple_menu: title_art.texture = MENU9_HEADER
	title_art.tooltip_text = title
	# Keep the title art against the left edge, not centred in its bounds.
	title_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	title_art.anchor_right = 1.0
	title_art.offset_right = -76
	title_art.offset_top = 0; title_art.offset_bottom = 70
	head.add_child(title_art)
	if simple_menu:
		# This is the exact Choose Character header art with a live menu title.
		var caption := _reference_label(43, 5)
		caption.name = "MenuHeaderText"
		caption.text = title
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caption.position = Vector2(6, 0)
		caption.size = Vector2(350, 70)
		head.add_child(caption)
	var close := Button.new()
	close.name = "CloseSelection"
	close.tooltip_text = "Close selection"
	close.anchor_left = 1.0; close.anchor_right = 1.0
	close.offset_left = -66; close.offset_right = -1
	close.offset_top = 1; close.offset_bottom = 66
	_reference_button_style(close, "close_red.png")
	close.pressed.connect(_close_overlay)
	head.add_child(close)
	# Character/weapon galleries stay uncluttered. Shop keeps the live wallet.
	if title == "SHOP":
		_add_overlay_wallet_header(sheet, true)
	var scroll := ScrollContainer.new()
	scroll.name = "CollectionScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.follow_focus = false
	scroll.scroll_deadzone = 8
	sheet.add_child(scroll)
	collection_scroll = scroll
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	scroll.add_child(content)
	return content

func _add_overlay_wallet_header(sheet: VBoxContainer, include_keys: bool) -> void:
	# Use the same bright cyan-bordered blue pills, artwork and yellow plus
	# controls as the live Home header, without covering the screen's title.
	var row := HBoxContainer.new()
	row.name = "LiveWalletHeader"
	row.custom_minimum_size = Vector2(0, 96)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	sheet.add_child(row)
	var items := [["Cash", preload("res://assets/ui/cash.png")], ["Diamonds", preload("res://assets/ui/gem.png")]]
	if include_keys: items.append(["Keys", preload("res://assets/ui/v72/key.png")])
	for item in items:
		var kind := String(item[0])
		var panel := Panel.new()
		panel.name = kind + "HeaderPill"
		panel.custom_minimum_size = Vector2(205 if include_keys else 238, 96)
		panel.add_theme_stylebox_override("panel", _raised_box(Color("0047a9"), Color("08cfff"), 20, 5))
		row.add_child(panel)
		var icon := TextureRect.new()
		icon.name = kind + "HeaderIcon"
		icon.texture = item[1]
		# Ignore native texture minimums before assigning the display size;
		# the large original key texture must not overflow its compact pill.
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(4, 18); icon.size = Vector2(60, 60)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(icon)
		var value := _font(26, 2)
		value.name = kind + "HeaderValue"
		value.anchor_right = 1.0; value.anchor_bottom = 1.0
		value.offset_left = 64; value.offset_right = -50
		value.offset_top = 22; value.offset_bottom = -22
		value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.clip_text = true
		value.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(value)
		value.resized.connect(_fit_amount.bind(value))
		match kind:
			"Cash": overlay_cash_label = value
			"Diamonds": overlay_gems_label = value
			"Keys": overlay_keys_label = value
		# The visual plus is compact like Home, but the full pill is the touch
		# target so narrow phones do not get a tiny hard-to-tap control.
		var plus := Button.new()
		plus.name = kind + "HeaderButton"
		plus.tooltip_text = "Find " + kind.to_lower() + " in Shop"
		plus.flat = true
		for state in ["normal", "hover", "pressed", "focus"]:
			plus.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		plus.pressed.connect(_header_resource_plus.bind(kind, include_keys))
		panel.add_child(plus)
		plus.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var plus_art := Panel.new()
		plus_art.name = "PlusArtwork"
		plus_art.anchor_left = 1.0; plus_art.anchor_right = 1.0
		plus_art.offset_left = -45; plus_art.offset_right = -7
		plus_art.offset_top = 29; plus_art.offset_bottom = 67
		plus_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plus_art.add_theme_stylebox_override("panel", _box(Color("ffcc50"), Color("6c4319"), 10, 2))
		plus.add_child(plus_art)
		var plus_sign := _font(22)
		plus_sign.text = "+"
		plus_sign.add_theme_color_override("font_color", Color("0e534f"))
		plus_sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plus_sign.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		plus_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plus_art.add_child(plus_sign)
		plus_sign.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_update_overlay_wallet()

func _header_resource_plus(kind: String, in_shop: bool) -> void:
	if _collection_moved or Time.get_ticks_msec() < _collection_suppress_until: return
	if not in_shop:
		_open_shop()
		return
	var target: Control = shop_key_button if kind == "Keys" else (shop_cash_button if kind == "Cash" else shop_diamond_button)
	if is_instance_valid(collection_scroll) and is_instance_valid(target):
		collection_scroll.ensure_control_visible(target)

func _screen_base(title: String, reference_palette := false, _hide_scrollbar := false) -> VBoxContainer:
	if reference_palette:
		return _reference_screen_base(title)
	_close_overlay()
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.07, 0.16, 0.96)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var safe := ScreenUtil.safe_rect(get_viewport())
	var margin := MarginContainer.new()
	overlay_safe = margin
	margin.minimum_size_changed.connect(_overlay_minimum_changed)
	overlay_inset = Vector2(16, 12)
	_layout_overlay(safe)
	overlay.add_child(margin)
	var panel := PanelContainer.new()
	var panel_colour := Color("082d80") if reference_palette else Color("1b2f8a")
	panel.add_theme_stylebox_override("panel", _box(panel_colour, Color("0d1440"), 22, 4))
	margin.add_child(panel)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 18)
	m.add_theme_constant_override("margin_right", 18)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(m)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	m.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var t := _font(35 if reference_palette else 38, 5)
	t.text = title
	t.add_theme_color_override("font_color", Color.WHITE)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if reference_palette:
		var title_panel := PanelContainer.new()
		title_panel.name = "GlossySelectionTitle"
		title_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_panel.custom_minimum_size = Vector2(0, 64)
		title_panel.add_theme_stylebox_override("panel", _raised_box(Color("0869d8"), Color("5dcaff"), 17, 4))
		head.add_child(title_panel)
		title_panel.add_child(t)
	else:
		head.add_child(t)
	# Swiping and mouse-wheel scrolling remain available without arrow buttons.
	var close := Button.new()
	close.text = "X"
	close.custom_minimum_size = Vector2(64, 64)
	close.add_theme_stylebox_override("normal", _box(Color("e63946"), Color("7a1020"), 14, 3))
	close.add_theme_font_size_override("font_size", 30)
	close.pressed.connect(_close_overlay)
	head.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.name = "CollectionScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# Hide scrollbar arrow controls as well; drag and mouse-wheel input still work.
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.follow_focus = false
	scroll.scroll_deadzone = 8
	box.add_child(scroll)
	collection_scroll = scroll
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 14)
	scroll.add_child(content)
	return content

func _open_assassins(category: String = "standard") -> void:
	character_category = category if category in ["standard", "superior"] else "standard"
	var box := _screen_base("Choose Character", true, true)
	var tabs := HBoxContainer.new()
	tabs.name = "CharacterCategories"
	tabs.add_theme_constant_override("separation", 12)
	var sheet := collection_scroll.get_parent() as VBoxContainer
	sheet.add_child(tabs)
	sheet.move_child(tabs, collection_scroll.get_index())
	for item in [["standard", "STANDARD"], ["superior", "SUPERIOR"]]:
		var category_id := String(item[0])
		var tab := Button.new()
		tab.name = "SuperiorCategoryButton" if category_id == "superior" else "StandardCategoryButton"
		tab.tooltip_text = String(item[1])
		tab.text = String(item[1])
		tab.custom_minimum_size = Vector2(0, 82)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_font_override("font", REFERENCE_FONT)
		tab.add_theme_font_size_override("font_size", 29)
		tab.add_theme_constant_override("outline_size", 4)
		tab.add_theme_color_override("font_color", Color.WHITE)
		tab.add_theme_color_override("font_hover_color", Color.WHITE)
		tab.add_theme_color_override("font_outline_color", Color("080d2a"))
		_reference_button_style(tab, "tab_gold.png" if category_id == character_category else "tab_dark.png")
		# Center the emblem and text as one visual group, as in the reference.
		for state in ["normal", "hover", "pressed", "disabled"]:
			(tab.get_theme_stylebox(state) as StyleBoxTexture).content_margin_left = 60
		var emblem := _reference_image("tab_star.png" if category_id == "standard" else "tab_crown.png", "CategoryEmblem")
		emblem.anchor_left = 0.22; emblem.anchor_right = 0.22
		emblem.anchor_top = 0.5; emblem.anchor_bottom = 0.5
		emblem.offset_left = -22; emblem.offset_right = 22; emblem.offset_top = -25; emblem.offset_bottom = 19
		tab.add_child(emblem)
		tab.pressed.connect(func(): _open_assassins(category_id))
		tabs.add_child(tab)
	# Retain the marked space between the tabs and the first row, without the
	# former explanatory sentences. It stays fixed while the cards scroll.
	var gap := Control.new()
	gap.name = "CharacterCollectionGap"
	gap.custom_minimum_size = Vector2(0, 30)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(gap)
	sheet.move_child(gap, collection_scroll.get_index())
	var grid := GridContainer.new()
	grid.name = "SuperiorCharacterGrid" if character_category == "superior" else "TenCharacterGrid"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(grid)
	var chosen: String = FiveLooks.visible_slot(FiveLooks.read_selection().look)
	var roster: Array = FiveLooks.gallery_superiors() if character_category == "superior" else FiveLooks.ACTIVE_STANDARDS
	if roster.size() == 1: grid.columns = 1
	for id in roster:
		grid.add_child(_new_look_card(id, chosen == id))
	# A modest bottom inset keeps the last card clear of gesture/navigation
	# areas and makes the overflowing collection naturally swipeable.
	var end_inset := Control.new()
	end_inset.name = "CharacterCollectionEndInset"
	end_inset.custom_minimum_size = Vector2(0, 80)
	end_inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(end_inset)

func _selection_action(button: Button, selected: bool, character_style := false) -> void:
	_reference_button_style(button, "button_green.png" if selected else "button_gold.png")
	button.add_theme_font_override("font", REFERENCE_FONT)
	button.add_theme_font_size_override("font_size", 20)
	# Lilita's font metrics leave a large descent; lift the visible glyphs so
	# their baseline sits in the centre of the illustrated button face.
	for state in ["normal", "hover", "pressed", "disabled"]:
		(button.get_theme_stylebox(state) as StyleBoxTexture).content_margin_bottom = 9
	button.add_theme_constant_override("outline_size", 3 if selected or not character_style else 1)
	var ink := Color.WHITE if selected or not character_style else Color("301607")
	var outline := Color("061329") if selected or not character_style else Color("ffef9b")
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		button.add_theme_color_override(state, ink)
	button.add_theme_color_override("font_outline_color", outline)
	if selected:
		var check := _reference_image("white_check.png", "EquippedCheck")
		check.offset_left = 8; check.offset_right = 33
		check.anchor_top = 0.5; check.anchor_bottom = 0.5
		check.offset_top = -13; check.offset_bottom = 13
		button.add_child(check)

func _selection_price_icon(button: Button, currency: String, description: String) -> void:
	# Center the amount and the exact Shop artwork together. Button's built-in
	# RIGHT icon alignment pins the icon to the far edge, creating a huge gap.
	# Keep button.text for accessibility and tests, but draw the visible text
	# and image as a compact, non-intercepting group on top of the button.
	var ink := button.get_theme_color("font_color")
	var outline := button.get_theme_color("font_outline_color")
	var outline_size := button.get_theme_constant("outline_size")
	var font_size := button.get_theme_font_size("font_size")
	var row := HBoxContainer.new()
	row.name = "CompactPrice"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 1)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_bottom = -9
	button.add_child(row)
	var text := _reference_label(font_size, outline_size, ink)
	text.name = "PriceText"
	text.text = button.text
	text.add_theme_color_override("font_outline_color", outline)
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(text)
	var icon := TextureRect.new()
	icon.name = "PriceCurrencyIcon"
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = SHOP_CASH_ART if currency == "cash" else SHOP_DIAMOND_ART
	icon.custom_minimum_size = Vector2(34, 30)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		button.add_theme_color_override(state, Color.TRANSPARENT)
	button.add_theme_constant_override("outline_size", 0)
	button.tooltip_text = description

func _new_look_card(id: String, selected: bool) -> Control:
	var card := Panel.new()
	card.name = "LookCard_" + id
	var superior := FiveLooks.is_superior(id)
	card.custom_minimum_size = Vector2(0, 232)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.clip_contents = true
	var locked := not FiveLooks.free_roster and not (GameState.is_superior_unlocked(id) if superior else GameState.is_standard_unlocked(id))
	card.add_theme_stylebox_override("panel", _reference_style("character_card_selected.png" if selected else "character_card.png"))
	var picture := Button.new()
	picture.name = "PortraitButton"
	picture.anchor_right = 0.48; picture.anchor_bottom = 1.0
	picture.offset_left = 7; picture.offset_top = 7; picture.offset_right = -2; picture.offset_bottom = -7
	picture.focus_mode = Control.FOCUS_ALL
	for state in ["normal", "hover", "pressed", "focus"]: picture.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	picture.pressed.connect(func(): _on_look_pressed(id))
	card.add_child(picture)
	var icon := AnimatedLookPreview.new()
	icon.name = "RunningCharacterWithEquippedWeapon"
	icon.collection_card = true
	icon.display_zoom = 1.38
	icon.display_offset = Vector2(0, 5) if FiveLooks.expanded_roster else Vector2.ZERO
	icon.preview_idle = false
	icon.configure(id, FiveLooks.read_selection().weapon)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.add_child(icon)
	var title := _reference_label(26, 3)
	title.name = "CharacterName"
	title.text = String(FiveLooks.LOOK_NAMES[id])
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.clip_text = true
	title.anchor_left = 0.48; title.anchor_right = 1.0
	# Reserve the top-right badge area, so long two-line names never sit
	# underneath the selected/lock icon.
	title.offset_left = 1; title.offset_right = -6; title.offset_top = 44; title.offset_bottom = 110
	card.add_child(title)
	var bonus := _reference_label(19, 3, Color("72ff71"))
	bonus.name = "CharacterBonus"
	bonus.text = FiveLooks.bonus_label(id)
	bonus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bonus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bonus.clip_text = true
	bonus.anchor_left = 0.48; bonus.anchor_right = 1.0
	bonus.offset_right = -6; bonus.offset_top = 110; bonus.offset_bottom = 135
	card.add_child(bonus)
	var button := Button.new()
	button.name = "EquipLook"
	var amount := GameState.character_price(id, superior)
	button.text = "Equipped" if selected else ("Unlock %d" % amount if locked else "Equip")
	button.disabled = selected
	button.anchor_left = 0.48; button.anchor_right = 1.0
	button.anchor_top = 1.0; button.anchor_bottom = 1.0
	button.offset_left = 1; button.offset_right = -9; button.offset_top = -68; button.offset_bottom = -9
	_selection_action(button, selected, true)
	if locked:
		button.add_theme_font_size_override("font_size", 18)
		var currency := "diamonds" if superior else "cash"
		_selection_price_icon(button, currency, "Unlock for %d %s" % [amount, currency])
	button.pressed.connect(func(): _on_look_pressed(id))
	card.add_child(button)
	if selected or locked:
		var mark := _reference_image("selected_badge.png" if selected else "lock_blue.png", "SelectedLookBadge" if selected else ("SuperiorLock" if superior else "StandardLock"))
		mark.anchor_left = 1.0; mark.anchor_right = 1.0
		mark.offset_left = -43; mark.offset_right = -5; mark.offset_top = 4; mark.offset_bottom = 42
		card.add_child(mark)
	return card

func _on_look_pressed(id: String) -> void:
	if not FiveLooks.ACTIVE_STANDARDS.has(id) and not FiveLooks.gallery_superiors().has(id): return
	if _collection_moved or Time.get_ticks_msec() < _collection_suppress_until:
		return
	if not FiveLooks.free_roster and FiveLooks.is_superior(id) and not GameState.is_superior_unlocked(id):
		_confirm_superior(id)
		return
	if not FiveLooks.free_roster and FiveLooks.ACTIVE_STANDARDS.has(id) and not GameState.is_standard_unlocked(id):
		_confirm_standard(id)
		return
	_equip_look(id)

func _purchase_notice(node_name: String, title: String, message: String) -> void:
	# Explicit purchase errors are not transient toasts: the player can read
	# the reason and dismiss it without losing their place in the catalogue.
	var info := AcceptDialog.new()
	info.name = node_name
	info.title = title
	info.dialog_text = message
	add_child(info)
	info.confirmed.connect(info.queue_free)
	info.canceled.connect(info.queue_free)
	info.popup_centered(Vector2i(460, 220))

# Permanent character and weapon purchases share the live, item-specific
# confirmation. Peak Skills refills intentionally bypass this dialog. A
# confirmed transaction happens only in its once-only confirmed handler.
func _create_purchase_confirmation(node_name: String, item_name: String, item_id: String, kind: String, amount: int, currency: String, detail: String) -> ConfirmationDialog:
	var dialog := PurchaseConfirmation.create(self, node_name, item_name, item_id, kind, amount, currency, detail)
	if dialog == null: return null
	active_purchase_confirmation = dialog
	dialog.tree_exiting.connect(func():
		if active_purchase_confirmation == dialog: active_purchase_confirmation = null)
	return dialog

func _make_purchase_confirmation(node_name: String, _heading: String, item_name: String, item_id: String, is_weapon: bool, amount: int, currency: String) -> ConfirmationDialog:
	var kind := "weapon" if is_weapon else "character"
	var detail := "MELEE WEAPON • PERMANENT" if is_weapon else "CHARACTER • PERMANENT"
	return _create_purchase_confirmation(node_name, item_name, item_id, kind, amount, currency, detail)

func _fit_purchase_confirmation(dialog: ConfirmationDialog) -> void:
	PurchaseConfirmation.fit(dialog)

func _show_purchase_confirmation(dialog: ConfirmationDialog) -> void:
	dialog.popup_centered(Vector2i(620, 680))
	_fit_purchase_confirmation.call_deferred(dialog)

func _confirm_standard(id: String) -> void:
	var price := GameState.character_price(id, false)
	# Even when funds are short, use the same blue item-specific confirmation
	# rather than a plain system dialog. Its Buy action is disabled.
	var dialog := _make_purchase_confirmation("StandardPurchaseConfirmation", "Unlock character?", FiveLooks.LOOK_NAMES[id], id, false, price, "cash")
	if dialog == null: return
	var handled := [false]
	dialog.confirmed.connect(func():
		if handled[0]: return
		handled[0] = true
		dialog.hide()
		dialog.queue_free()
		if GameState.cash < price:
			_purchase_notice("StandardInsufficientFunds", "Not enough cash", "Need %d cash to unlock %s." % [price, FiveLooks.LOOK_NAMES[id]])
		elif GameState.is_standard_unlocked(id):
			_purchase_notice("StandardAlreadyOwned", "Already owned", "This character is already unlocked. No cash was spent.")
		elif GameState.buy_standard(id, price):
			_equip_look(id)
		else:
			_purchase_notice("CharacterPurchaseSaveError", "Could not unlock character", "The purchase was not saved. Your cash is unchanged."))
	dialog.canceled.connect(func():
		if handled[0]: return
		handled[0] = true
		dialog.queue_free())
	_show_purchase_confirmation(dialog)

func _confirm_superior(id: String) -> void:
	var price := GameState.character_price(id, true)
	var dialog := _make_purchase_confirmation("SuperiorPurchaseConfirmation", "Unlock character?", FiveLooks.LOOK_NAMES[id], id, false, price, "diamonds")
	if dialog == null: return
	var handled := [false]
	dialog.confirmed.connect(func():
		if handled[0]: return
		handled[0] = true
		dialog.hide()
		dialog.queue_free()
		if GameState.gems < price:
			_purchase_notice("SuperiorInsufficientFunds", "Not enough diamonds", "Need %d diamonds to unlock %s." % [price, FiveLooks.LOOK_NAMES[id]])
		elif GameState.is_superior_unlocked(id):
			_purchase_notice("SuperiorAlreadyOwned", "Already owned", "This character is already unlocked. No diamonds were spent.")
		elif GameState.buy_superior(id, price):
			_equip_look(id)
		else:
			_purchase_notice("CharacterPurchaseSaveError", "Could not unlock character", "The purchase was not saved. Your diamonds are unchanged."))
	dialog.canceled.connect(func():
		if handled[0]: return
		handled[0] = true
		dialog.queue_free())
	_show_purchase_confirmation(dialog)

func _equip_look(id: String) -> void:
	var old := FiveLooks.read_selection()
	var position_before := collection_scroll.scroll_vertical if is_instance_valid(collection_scroll) else 0
	if FiveLooks.save_selection(id, old.weapon):
		Sfx.play("upgrade")
		_refresh_values()
		_refresh_card()
		_open_assassins(character_category)
		_restore_collection_position(collection_scroll, position_before)
		_bounce_look_preview16(id)
	else:
		_purchase_notice("CharacterEquipSaveError", "Could not equip character", "Your owned characters are unchanged. Please try equipping it again.")

func _bounce_look_preview16(id: String) -> void:
	# Container layout finishes on the next frame; bounce only the chosen card.
	await get_tree().process_frame
	if not is_instance_valid(overlay): return
	var card := overlay.find_child("LookCard_" + id, true, false)
	if card == null: return
	var preview = card.find_child("RunningCharacterWithEquippedWeapon", true, false)
	if is_instance_valid(preview): preview.play_selection_bounce()

func _on_assassin_changed() -> void:
	_refresh_values()
	_refresh_card()

func _open_knives() -> void:
	var box := _screen_base("Choose Melee Weapon", true, true)
	_add_peak_skills(box)
	box.add_child(_reference_heading_line("%d weapons • all use your current combat stats" % FiveLooks.WEAPONS.size(), Color.WHITE, Color("42dfff"), "WeaponCollectionCaption", 20, 0.16, 34.0))
	var grid := GridContainer.new()
	grid.name = "TwentyWeaponGrid"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(grid)
	var chosen: String = FiveLooks.read_selection().weapon
	for id in FiveLooks.WEAPONS:
		grid.add_child(_new_weapon_card(id, chosen == id))
	# Stat upgrades are no longer offered. Purchased upgrade data and its
	# effects stay in GameState for existing players.

func _add_peak_skills(box: VBoxContainer) -> void:
	box.add_child(_reference_heading_line("PEAK SKILLS", Color("ffe037"), Color("ffda38"), "PeakSkillsHeading"))
	var tip := _reference_label(18, 2, Color("ddf5ff"))
	tip.name = "PeakSkillUpgradeHint"
	tip.text = "Upgrade carry and area  •  + buys one refill"
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(tip)
	var row := HBoxContainer.new()
	row.name = "PeakSkillCards"
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	for item in [["grenade", "HAND GRENADE", "grenade_reference.png"], ["smoke", "SMOKE", "smoke_reference.png"]]:
		var kind := String(item[0])
		var panel := Panel.new()
		panel.name = "GrenadeSkillCard" if kind == "grenade" else "SmokeSkillCard"
		panel.custom_minimum_size = Vector2(0, 196)
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		panel.add_theme_stylebox_override("panel", _raised_box(Color("0845a8"), Color("39c7ff"), 21, 3))
		row.add_child(panel)
		var icon := _reference_image(String(item[2]), "SkillArtwork")
		icon.position = Vector2(12, 14)
		icon.size = Vector2(80, 80)
		panel.add_child(icon)
		var label := _reference_label(20, 3)
		label.name = "PeakSkillName"
		label.text = String(item[1])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.anchor_right = 1.0
		label.offset_left = 91; label.offset_right = -6; label.offset_top = 20; label.offset_bottom = 51
		panel.add_child(label)
		var count := GameState.peak_skill_count(kind)
		var capacity := GameState.peak_upgrade_level(kind, "capacity")
		var stock := _reference_label(16, 2, Color("e2f4ff"))
		stock.name = "PeakSkillStock"
		stock.text = "READY %d/%d   RESERVE %d" % [mini(count, capacity), capacity, maxi(0, count - capacity)]
		stock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stock.anchor_right = 1.0
		stock.offset_left = 91; stock.offset_right = -6; stock.offset_top = 56; stock.offset_bottom = 82
		stock.clip_text = true
		panel.add_child(stock)
		# One large upgrade action plus a separately priced, right-hand refill.
		var upgrade := Button.new()
		upgrade.name = "OpenGrenadeUpgrade" if kind == "grenade" else "OpenSmokeUpgrade"
		upgrade.text = "UPGRADE"
		upgrade.anchor_right = 1.0
		upgrade.offset_left = 10; upgrade.offset_right = -126; upgrade.offset_top = 96; upgrade.offset_bottom = 192
		_thin_skill_action16(upgrade)
		upgrade.add_theme_font_size_override("font_size", 21)
		upgrade.tooltip_text = "Open %s carry and area upgrades" % kind
		upgrade.pressed.connect(_open_peak_upgrade.bind(kind))
		panel.add_child(upgrade)
		var refill := Button.new()
		refill.name = "BuyGrenade" if kind == "grenade" else "BuySmoke"
		var amount := GameState.peak_refill_price(kind)
		refill.text = "+ %d" % amount
		refill.anchor_left = 1.0; refill.anchor_right = 1.0
		refill.offset_left = -118; refill.offset_right = -10; refill.offset_top = 96; refill.offset_bottom = 192
		_thin_skill_action16(refill)
		refill.add_theme_font_size_override("font_size", 18)
		_selection_price_icon(refill, "cash", "Refill +1 %s for %d cash" % [kind, amount])
		refill.disabled = GameState.cash < amount or count >= GameState.PEAK_SKILL_STOCK_LIMIT
		if refill.disabled: refill.modulate = Color(0.7, 0.7, 0.7)
		refill.pressed.connect(_buy_peak_skill.bind(kind))
		panel.add_child(refill)

func _thin_skill_action16(button: Button) -> void:
	# Draw the same 53-unit-high face as weapon buttons while preserving the
	# old 96-unit touch box (important on small phones). The face is decorative;
	# the real Button remains the only action and receives all touches.
	_selection_action(button, false)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var face := Panel.new()
	face.name = "ThinButtonFace"
	face.show_behind_parent = true
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.anchor_right = 1.0
	face.offset_top = 21.5; face.offset_bottom = 74.5
	face.add_theme_stylebox_override("panel", _reference_style("button_gold.png"))
	button.add_child(face)

func _layout_peak_upgrade(safe: Rect2) -> void:
	if not is_instance_valid(peak_upgrade_stage): return
	var wanted := Vector2(620, 538)
	var available := (safe.size - Vector2(28, 28)).max(Vector2.ONE)
	var s := minf(1.0, minf(available.x / wanted.x, available.y / wanted.y))
	peak_upgrade_stage.scale = Vector2.ONE * s
	peak_upgrade_stage.position = safe.position + (safe.size - wanted * s) * 0.5

func _close_peak_upgrade() -> void:
	if is_instance_valid(peak_upgrade_modal):
		peak_upgrade_modal.hide()
		peak_upgrade_modal.queue_free()
	peak_upgrade_modal = null
	peak_upgrade_stage = null

func _peak_upgrade_backdrop_input(event: InputEvent) -> void:
	if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION):
		_close_peak_upgrade()
		get_viewport().set_input_as_handled()

func _open_peak_upgrade(kind: String, reopening: bool = false) -> void:
	if kind not in ["grenade", "smoke"] or not is_instance_valid(overlay): return
	if not reopening and (_collection_moved or Time.get_ticks_msec() < _collection_suppress_until or _peak_purchase_busy): return
	if is_instance_valid(active_purchase_confirmation) and not active_purchase_confirmation.is_queued_for_deletion(): return
	_close_peak_upgrade()
	peak_upgrade_modal = Control.new()
	peak_upgrade_modal.name = "PeakUpgradeModal"
	peak_upgrade_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(peak_upgrade_modal)
	peak_upgrade_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.name = "PeakUpgradeBackdrop"
	dim.color = Color(0.01, 0.025, 0.10, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	peak_upgrade_modal.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(_peak_upgrade_backdrop_input)
	peak_upgrade_stage = Panel.new()
	peak_upgrade_stage.name = "PeakUpgradePanel"
	peak_upgrade_stage.size = Vector2(620, 538)
	peak_upgrade_stage.mouse_filter = Control.MOUSE_FILTER_STOP
	(peak_upgrade_stage as Panel).add_theme_stylebox_override("panel", _raised_box(Color("063a8a"), Color("20d7ff"), 27, 5))
	peak_upgrade_modal.add_child(peak_upgrade_stage)
	_layout_peak_upgrade(ScreenUtil.safe_rect(get_viewport()))
	var title := _reference_label(34, 4)
	title.name = "PeakUpgradeTitle"
	title.text = "GRENADE UPGRADES" if kind == "grenade" else "SMOKE UPGRADES"
	title.position = Vector2(24, 23); title.size = Vector2(458, 54)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.clip_text = true
	peak_upgrade_stage.add_child(title)
	var close := Button.new()
	close.name = "ClosePeakUpgrade"
	close.text = "X"
	close.position = Vector2(506, 13); close.size = Vector2(96, 96)
	_reference_button_style(close, "close_red.png")
	# The referenced red art already contains the X.
	close.text = ""
	close.tooltip_text = "Close upgrades"
	close.pressed.connect(_close_peak_upgrade)
	peak_upgrade_stage.add_child(close)
	var wallet := _reference_label(23, 3, Color("ffe276"))
	wallet.name = "PeakUpgradeWallet"
	wallet.text = "YOUR CASH: %d" % GameState.cash
	wallet.position = Vector2(28, 93); wallet.size = Vector2(480, 38)
	wallet.clip_text = true
	peak_upgrade_stage.add_child(wallet)
	var intro := _reference_label(20, 2, Color("d9f4ff"))
	intro.text = "Permanent upgrades  •  each use still throws one"
	intro.position = Vector2(28, 140); intro.size = Vector2(560, 32)
	intro.clip_text = true
	peak_upgrade_stage.add_child(intro)
	for entry in [["capacity", "CARRY", 178.0], ["coverage", "AREA", 322.0]]:
		var upgrade := String(entry[0]); var heading := String(entry[1]); var top := float(entry[2])
		var level := GameState.peak_upgrade_level(kind, upgrade)
		var price := GameState.peak_upgrade_price(kind, upgrade)
		var row := Panel.new()
		row.name = "CarryUpgradeRow" if upgrade == "capacity" else "AreaUpgradeRow"
		row.position = Vector2(20, top); row.size = Vector2(580, 132)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_stylebox_override("panel", _box(Color("062a69"), Color("328ddd"), 18, 3))
		peak_upgrade_stage.add_child(row)
		var row_title := _reference_label(29, 3)
		row_title.text = "%s %d/3" % [heading, level]
		row_title.position = Vector2(17, 15); row_title.size = Vector2(320, 38)
		row.add_child(row_title)
		var detail := _reference_label(19, 2, Color("d7f1ff"))
		if upgrade == "capacity":
			detail.text = "%d to %d per attempt" % [level, level + 1] if price > 0 else "3 per attempt"
		else:
			var percentages := [100, 125, 150]
			detail.text = "Radius %d%% to %d%%" % [percentages[level - 1], percentages[level]] if price > 0 else "Radius 150%"
		detail.position = Vector2(17, 68); detail.size = Vector2(320, 34)
		detail.clip_text = true
		row.add_child(detail)
		var action := Button.new()
		action.name = ("Grenade" if kind == "grenade" else "Smoke") + ("CarryUpgrade" if upgrade == "capacity" else "AreaUpgrade")
		action.position = Vector2(354, 18); action.size = Vector2(208, 96)
		action.text = str(price) if price > 0 else "MAX"
		_selection_action(action, false)
		action.add_theme_font_size_override("font_size", 24)
		if price > 0:
			_selection_price_icon(action, "cash", "Upgrade %s %s from %d to %d for %d cash" % [kind, heading.to_lower(), level, level + 1, price])
		action.disabled = price <= 0 or GameState.cash < price
		if action.disabled: action.modulate = Color(0.72, 0.72, 0.72)
		action.pressed.connect(_buy_peak_upgrade.bind(kind, upgrade))
		row.add_child(action)
	var footer := _reference_label(19, 2, Color("d9f4ff"))
	footer.text = "Your unused skill stock remains in reserve."
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.position = Vector2(24, 486); footer.size = Vector2(572, 32)
	footer.clip_text = true
	peak_upgrade_stage.add_child(footer)

func _buy_peak_upgrade(kind: String, upgrade: String) -> void:
	if _collection_moved or Time.get_ticks_msec() < _collection_suppress_until or _peak_purchase_busy: return
	if is_instance_valid(active_purchase_confirmation) and not active_purchase_confirmation.is_queued_for_deletion(): return
	var price := GameState.peak_upgrade_price(kind, upgrade)
	if price <= 0: return
	if GameState.cash < price:
		_purchase_notice("SkillUpgradeInsufficientFunds", "Not enough cash", "Need %d cash for this upgrade." % price)
		return
	_peak_purchase_busy = true
	if GameState.buy_peak_upgrade(kind, upgrade):
		var before := collection_scroll.scroll_vertical if is_instance_valid(collection_scroll) else 0
		Sfx.play("upgrade")
		_refresh_values()
		_open_knives()
		_restore_collection_position(collection_scroll, before)
		_open_peak_upgrade(kind, true)
	else:
		_purchase_notice("SkillUpgradeSaveError", "Could not upgrade", "The upgrade was not saved. Your cash and stock are unchanged.")
	call_deferred("_release_peak_purchase_lock")

func _buy_peak_skill(kind: String) -> void:
	if _collection_moved or Time.get_ticks_msec() < _collection_suppress_until or _peak_purchase_busy:
		return
	if is_instance_valid(active_purchase_confirmation) and not active_purchase_confirmation.is_queued_for_deletion():
		return
	if not GameState.PEAK_SKILL_PRICES.has(kind): return
	var amount := GameState.peak_refill_price(kind)
	var item_name := "Hand Grenade" if kind == "grenade" else "Smoke"
	if GameState.cash < amount:
		_purchase_notice("SkillInsufficientFunds", "Not enough cash", "Need %d cash to buy %s." % [amount, item_name])
		return
	if GameState.peak_skill_count(kind) >= GameState.PEAK_SKILL_STOCK_LIMIT:
		_purchase_notice("SkillStockFull", "Stock full", "You cannot carry any more of this skill.")
		return
	# One deliberate button press buys one refill immediately; the original
	# GameState method rechecks funds, stock and saves atomically. A second
	# signal from the old button during the rebuild cannot buy again.
	_peak_purchase_busy = true
	if GameState.buy_peak_skill(kind):
		var before := collection_scroll.scroll_vertical if is_instance_valid(collection_scroll) else 0
		Sfx.play("upgrade")
		_refresh_values()
		_open_knives()
		_restore_collection_position(collection_scroll, before)
	else:
		_purchase_notice("SkillPurchaseSaveError", "Could not buy skill", "The purchase was not saved. Your cash and skill stock are unchanged.")
	call_deferred("_release_peak_purchase_lock")

func _release_peak_purchase_lock() -> void:
	_peak_purchase_busy = false

func _new_weapon_card(id: String, selected: bool) -> Control:
	var card := Panel.new()
	card.name = "WeaponCard_" + id
	# A little more height lets the larger names wrap without colliding with
	# the price button; the whole list remains swipeable.
	card.custom_minimum_size = Vector2(0, 260)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.clip_contents = true
	var locked: bool = not GameState.is_weapon_unlocked(id)
	card.add_theme_stylebox_override("panel", _reference_style("weapon_card_selected.png" if selected else "weapon_card.png"))
	var picture := Button.new()
	picture.name = "WeaponButton"
	picture.anchor_right = 1.0
	picture.offset_left = 7; picture.offset_right = -7; picture.offset_top = 7; picture.offset_bottom = 145
	for state in ["normal", "hover", "pressed", "focus"]: picture.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	picture.pressed.connect(func(): _on_new_weapon_pressed(id))
	card.add_child(picture)
	var icon := TextureRect.new()
	icon.name = "WeaponArtwork"
	icon.texture = FiveLooks.weapon_icon(id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 7; icon.offset_right = -7; icon.offset_top = 7; icon.offset_bottom = -7
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.add_child(icon)
	if id in ["magic_staff", "shadow_blade"]:
		var aura = WeaponAura.new()
		aura.name = "WeaponCardAura"
		icon.add_child(aura)
		icon.resized.connect(_layout_weapon_card_aura.bind(icon, aura, id))
		_layout_weapon_card_aura(icon, aura, id)
	var name_label := _reference_label(24, 3)
	name_label.name = "WeaponName"
	name_label.text = String(FiveLooks.WEAPON_NAMES[id])
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.clip_text = true
	name_label.anchor_right = 1.0
	name_label.offset_left = 5; name_label.offset_right = -5; name_label.offset_top = 136; name_label.offset_bottom = 197
	card.add_child(name_label)
	var button := Button.new()
	button.name = "EquipWeapon"
	var price: Dictionary = GameState.weapon_price(id)
	button.text = "Equipped" if selected else (str(int(price.amount)) if locked else "Equip")
	button.disabled = selected
	button.anchor_right = 1.0; button.anchor_top = 1.0; button.anchor_bottom = 1.0
	button.offset_left = 9; button.offset_right = -9; button.offset_top = -61; button.offset_bottom = -8
	_selection_action(button, selected)
	if locked:
		_selection_price_icon(button, String(price.currency), "Unlock for %d %s" % [int(price.amount), String(price.currency)])
	button.pressed.connect(func(): _on_new_weapon_pressed(id))
	card.add_child(button)
	if locked:
		var lock := _reference_image("lock_blue.png", "WeaponLock")
		lock.anchor_left = 1.0; lock.anchor_right = 1.0
		lock.offset_left = -37; lock.offset_right = -5; lock.offset_top = 5; lock.offset_bottom = 37
		card.add_child(lock)
	return card

func _layout_weapon_card_aura(icon: TextureRect, aura, id: String) -> void:
	if not is_instance_valid(icon) or not is_instance_valid(aura) or icon.texture == null: return
	var texture_size := icon.texture.get_size().max(Vector2.ONE)
	var factor := minf(icon.size.x / texture_size.x, icon.size.y / texture_size.y)
	var drawing_size := texture_size * maxf(factor, 0.001)
	aura.position = (icon.size - drawing_size) * 0.5
	aura.configure(id, drawing_size)

func _on_new_weapon_pressed(id: String) -> void:
	if _collection_moved or Time.get_ticks_msec() < _collection_suppress_until:
		return
	if not FiveLooks.WEAPONS.has(id) and not FiveLooks.LEGACY_WEAPON_MAP.has(id): return
	id = FiveLooks.resolve_weapon(id)
	if not GameState.is_weapon_unlocked(id):
		_confirm_weapon(id)
		return
	_equip_weapon(id)

func _confirm_weapon(id: String) -> void:
	var price: Dictionary = GameState.weapon_price(id)
	var currency := String(price.currency)
	var amount := int(price.amount)
	var dialog := _make_purchase_confirmation("WeaponPurchaseConfirmation", "Unlock weapon?", FiveLooks.WEAPON_NAMES[id], id, true, amount, currency)
	if dialog == null: return
	var handled := [false]
	dialog.confirmed.connect(func():
		if handled[0]: return
		handled[0] = true
		dialog.hide()
		dialog.queue_free()
		var balance: int = GameState.cash if currency == "cash" else GameState.gems
		if balance < amount:
			_purchase_notice("WeaponInsufficientFunds", "Not enough " + currency, "Need %d %s to unlock %s." % [amount, currency, FiveLooks.WEAPON_NAMES[id]])
		elif GameState.is_weapon_unlocked(id):
			_purchase_notice("WeaponAlreadyOwned", "Already owned", "This weapon is already unlocked. No currency was spent.")
		elif GameState.buy_weapon(id, currency, amount):
			_equip_weapon(id)
		else:
			_purchase_notice("WeaponPurchaseSaveError", "Could not unlock weapon", "The purchase was not saved. Your currency is unchanged."))
	dialog.canceled.connect(func():
		if handled[0]: return
		handled[0] = true
		dialog.queue_free())
	_show_purchase_confirmation(dialog)

func _equip_weapon(id: String) -> void:
	var old := FiveLooks.read_selection()
	var position_before := collection_scroll.scroll_vertical if is_instance_valid(collection_scroll) else 0
	if FiveLooks.save_selection(old.look, id):
		Sfx.play("upgrade")
		_refresh_values()
		_refresh_card()
		_open_knives()
		_restore_collection_position(collection_scroll, position_before)
	else:
		# A completed purchase stays owned even if the separate selection write
		# fails; never falsely say that a successful purchase was not charged.
		_purchase_notice("WeaponEquipSaveError", "Could not equip weapon", "Your owned weapons are unchanged. Please try equipping it again.")

# The wheel and ad rewards remain independent from these earned milestones.
func _open_win_streak() -> void:
	var content := _reference_screen_base("Win Streak")
	overlay.name = "WinStreakOverlay"
	var summary := Panel.new()
	summary.name = "StreakSummary"
	summary.custom_minimum_size = Vector2(0, 122)
	summary.add_theme_stylebox_override("panel", _raised_box(Color("073278"), Color("36bfff"), 23, 3))
	content.add_child(summary)
	var flame := TextureRect.new()
	flame.texture = STREAK_FIRE
	flame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	flame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	flame.position = Vector2(15, 10)
	flame.size = Vector2(90, 99)
	flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	summary.add_child(flame)
	streak_status = _reference_label(31, 3, Color("ffe575"))
	streak_status.name = "WinStreakStatus"
	streak_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	streak_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	streak_status.anchor_right = 1.0
	streak_status.offset_left = 118; streak_status.offset_right = -12
	streak_status.offset_top = 4; streak_status.offset_bottom = 82
	summary.add_child(streak_status)
	var bar := HBoxContainer.new()
	bar.name = "CycleProgress"
	bar.anchor_right = 1.0
	bar.offset_left = 118; bar.offset_right = -24
	bar.offset_top = 84; bar.offset_bottom = 99
	bar.add_theme_constant_override("separation", 6)
	summary.add_child(bar)
	var phase: int = GameState.streak_cycle_win()
	for i in GameState.WIN_STREAK_CYCLE:
		var pip := Panel.new()
		pip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pip.add_theme_stylebox_override("panel", _box(Color("ffce3b") if i < phase else Color("1455a0"), Color("032157"), 6, 1))
		bar.add_child(pip)
	var road_frame := PanelContainer.new()
	road_frame.name = "WinStreakRoadFrame"
	road_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	road_frame.add_theme_stylebox_override("panel", _raised_box(Color("00377f"), Color("17ccff"), 24, 4))
	content.add_child(road_frame)
	var road_margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		road_margin.add_theme_constant_override("margin_" + side, 12)
	road_frame.add_child(road_margin)
	var road_content := VBoxContainer.new()
	road_content.add_theme_constant_override("separation", 4)
	road_margin.add_child(road_content)
	var road_title := _reference_label(30, 4, Color("ffe169"))
	road_title.name = "WinStreakRoadTitle"
	road_title.text = "30 WINS  •  9 KEYS"
	road_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	road_content.add_child(road_title)
	var road_subtitle := _reference_label(18, 2, Color("c8edff"))
	road_subtitle.name = "WinStreakRoadSubtitle"
	road_subtitle.text = "Tap green rewards to collect. Earned prizes survive a loss."
	road_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	road_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	road_content.add_child(road_subtitle)
	streak_road = StreakRoad.new()
	road_content.add_child(streak_road)
	streak_road.node_pressed.connect(_claim_streak_node)
	_refresh_streak_screen()

func _sync_streak_badge() -> void:
	if is_instance_valid(streak_badge):
		streak_badge.visible = GameState.has_pending_streak_rewards()

func _refresh_streak_screen(message: String = "") -> void:
	if not is_instance_valid(streak_status): return
	var wins: int = GameState.win_streak
	var phase: int = wins % GameState.WIN_STREAK_CYCLE
	var gap := 7
	var next_label := ""
	for milestone in GameState.streak_milestones():
		if int(milestone.wins) <= phase: continue
		gap = int(milestone.wins) - phase
		var unit := "cash" if milestone.kind == "cash" else ("gems" if milestone.kind == "diamonds" else "key")
		next_label = "%d %s" % [int(milestone.amount), unit]
		break
	if wins < 30 and wins + gap >= 30:
		gap = 30 - wins
		next_label = "9 keys"
	var caption := "%d %s   •   %s in %d more" % [wins, "WIN" if wins == 1 else "WINS", next_label, gap]
	streak_status.text = message if not message.is_empty() else caption
	streak_status.add_theme_font_size_override("font_size", 29 if streak_status.text.length() <= 34 else 21)
	if is_instance_valid(streak_road):
		var counts := {}; var available := {}
		for win in range(1, 31):
			if not GameState.streak_node_kind(win).is_empty():
				counts[str(win)] = GameState.streak_node_count(win)
				available[str(win)] = GameState.can_claim_streak_node(win)
		streak_road.configure(GameState.win_streak, GameState.streak_milestones(), GameState.WIN_STREAK_CYCLE, counts, available)
	_sync_streak_badge()

func _claim_streak_node(win: int) -> void:
	# A scroll beginning on a number is never allowed to claim it.
	if _collection_moved or Time.get_ticks_msec() < _collection_suppress_until: return
	if not GameState.can_claim_streak_node(win):
		var count: int = GameState.streak_node_count(win)
		var number: int = streak_road.displayed_win(win)
		var message := "WIN %d TO EARN THIS REWARD" % number
		if count > 0:
			message = "REWARD STORAGE FULL — CLAIM WHEN SPACE IS AVAILABLE"
		elif number <= GameState.win_streak:
			message = "WIN %d REWARD ALREADY COLLECTED" % number
		_refresh_streak_screen(message)
		return
	var reward: Dictionary = GameState.claim_streak_node(win)
	if reward.is_empty():
		_refresh_streak_screen("COULD NOT SAVE. PLEASE TRY AGAIN.")
		return
	_refresh_values()
	var kind := String(reward.kind)
	var label := "KEYS" if kind == "key" else ("CASH" if kind == "cash" else "DIAMONDS")
	_refresh_streak_screen("+%d %s COLLECTED!" % [int(reward.amount), label])
	streak_road.celebrate(win)
	Sfx.play("streak_claim", -6.0)

func _process(_delta: float) -> void:
	# This also covers a balance change made by another system while a menu is
	# open; ad callbacks and purchases normally call _refresh_values directly.
	if is_instance_valid(overlay_cash_label) and overlay_cash_label.text != str(GameState.cash):
		_update_overlay_wallet()
	elif is_instance_valid(overlay_gems_label) and overlay_gems_label.text != str(GameState.gems):
		_update_overlay_wallet()
	elif is_instance_valid(overlay_keys_label) and overlay_keys_label.text != str(GameState.displayed_key_count()):
		_update_overlay_wallet()

func _setting_action_allowed() -> bool:
	return not _collection_moved and Time.get_ticks_msec() >= _collection_suppress_until

func _settings_frame(content: VBoxContainer) -> VBoxContainer:
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var panel := PanelContainer.new()
	panel.name = "SettingsReferenceFrame"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _raised_box(Color("003982"), Color("13c9ff"), 25, 5))
	content.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	panel.add_child(margin)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	margin.add_child(rows)
	return rows

func _settings_row(rows: VBoxContainer, label_text: String, texture: Texture2D, node_name: String, green: bool) -> Button:
	var row := PanelContainer.new()
	row.name = node_name + "Row"
	row.custom_minimum_size = Vector2(0, 92)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_stylebox_override("panel", _raised_box(Color("004397"), Color("062455"), 18, 3))
	rows.add_child(row)
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	row.add_child(layout)
	var icon := TextureRect.new()
	icon.name = node_name + "Icon"
	icon.texture = texture
	icon.custom_minimum_size = Vector2(90, 72)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(icon)
	var label := _reference_label(31, 4)
	label.name = node_name + "Label"
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	layout.add_child(label)
	var button := Button.new()
	button.name = node_name
	button.tooltip_text = label_text
	button.custom_minimum_size = Vector2(152, 72)
	button.add_theme_font_override("font", REFERENCE_FONT)
	button.add_theme_font_size_override("font_size", 31)
	button.add_theme_constant_override("outline_size", 4)
	button.add_theme_color_override("font_outline_color", Color("06234b"))
	for property in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		button.add_theme_color_override(property, Color.WHITE)
	_reference_button_style(button, "button_green.png" if green else "button_blue9.png")
	button.set_meta("settings_row", row)
	layout.add_child(button)
	return button

func _open_settings() -> void:
	var content := _reference_screen_base("Settings")
	var rows := _settings_frame(content)
	var sound := _settings_row(rows, "Sound", SETTINGS9_SOUND, "SoundToggleButton", true)
	sound.text = "ON" if GameState.sound_enabled else "OFF"
	sound.pressed.connect(func():
		if not _setting_action_allowed(): return
		GameState.sound_enabled = not GameState.sound_enabled
		GameState.save_game()
		sound.text = "ON" if GameState.sound_enabled else "OFF")
	var practice := _settings_row(rows, "Gun Range", SETTINGS9_SOUND, "GunRangeButton", false)
	practice.text = "Test"
	practice.pressed.connect(func():
		if _setting_action_allowed(): _open_range(0, false))
	var haptics := _settings_row(rows, "Haptics", SETTINGS9_HAPTICS, "HapticsToggleButton", true)
	haptics.text = "ON" if GameState.haptics_enabled else "OFF"
	haptics.pressed.connect(func():
		if not _setting_action_allowed(): return
		GameState.haptics_enabled = not GameState.haptics_enabled
		GameState.save_game()
		haptics.text = "ON" if GameState.haptics_enabled else "OFF")
	var privacy := _settings_row(rows, "Privacy Policy", SETTINGS9_PRIVACY, "PrivacyPolicyButton", false)
	privacy.text = "View"
	privacy.pressed.connect(func():
		if _setting_action_allowed(): _open_privacy_policy())
	privacy_options_button = _settings_row(rows, "Ad Privacy Choices", SETTINGS9_PRIVACY, "AdPrivacyOptionsButton", false)
	privacy_options_button.text = "View"
	privacy_options_row = privacy_options_button.get_meta("settings_row") as Control
	privacy_options_button.pressed.connect(func():
		if _setting_action_allowed(): Ads.show_privacy_options())
	_refresh_ad_ui()

func _open_privacy_policy() -> void:
	# The platform browser opens the public privacy policy.
	var error := OS.shell_open(PRIVACY_POLICY_URL)
	if error != OK:
		_popup("Privacy Policy", "Could not open your browser. Visit: " + PRIVACY_POLICY_URL)

func _open_shop() -> void:
	var content := _reference_screen_base("SHOP")
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var panel := PanelContainer.new()
	panel.name = "ShopReferenceFrame"
	panel.custom_minimum_size = Vector2(0, 820)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	panel.add_theme_stylebox_override("panel", _raised_box(Color("002c7d"), Color("10caff"), 27, 5))
	content.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)
	shop_key_balance = _reference_label(19, 2, Color("d7eaff"))
	shop_key_balance.name = "ShopKeyBalance"
	shop_key_balance.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(shop_key_balance)
	shop_key_button = _shop_ad_card(box, "KEYS", "Earn 1 key on reward.\nUp to 3 ad views per device day.", SHOP9_KEY, "key")
	shop_key_status = _shop_ad_status(box, "KeyAdStatus")
	shop_cash_button = _shop_ad_card(box, "CASH", "Earn 500 cash on reward.\nNo daily ad limit.", SHOP9_CASH, "cash")
	shop_cash_status = _shop_ad_status(box, "CashAdStatus")
	shop_diamond_button = _shop_ad_card(box, "DIAMONDS", "Earn 10 diamonds on reward.\nNo daily ad limit.", SHOP9_DIAMOND, "diamonds")
	shop_diamond_status = _shop_ad_status(box, "DiamondAdStatus")
	_offer_section(content)
	Ads.prepare_reward_ads()
	_refresh_ad_ui()

func _shop_ad_status(box: VBoxContainer, node_name: String) -> Label:
	var status := _reference_label(18, 2)
	status.name = node_name
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_color_override("font_color", Color("c9deff"))
	box.add_child(status)
	return status

func _shop_ad_card(box: VBoxContainer, title: String, message: String, _texture: Texture2D, kind: String) -> Button:
	var card := PanelContainer.new()
	card.name = "Shop" + title.capitalize() + "Info"
	card.custom_minimum_size = Vector2(0, 160)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _raised_box(Color("00419e"), Color("12ceff"), 22, 4))
	box.add_child(card)
	var row := HBoxContainer.new()
	row.name = "RewardRow"
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	var art_stage := Control.new()
	art_stage.name = "RewardArtStage"
	art_stage.custom_minimum_size = Vector2(138, 134)
	art_stage.clip_contents = true
	art_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(art_stage)
	# No opaque square tile: the bright rotating rays remain a separate layer
	# behind the transparent, gently floating foreground artwork.
	var lights := ColorRect.new()
	lights.name = "RotatingRewardLights"
	lights.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var light_material := ShaderMaterial.new()
	light_material.shader = SHOP_LIGHTS
	var light_color := Color("38ff72") if kind == "cash" else (Color("ffc62b") if kind == "key" else Color("27dfff"))
	# The shader writes COLOR itself, so opacity belongs in its uniform. Bright
	# rotating spokes stay below the separate, legible foreground icon.
	light_color.a = 0.85
	light_material.set_shader_parameter("light_color", light_color)
	light_material.set_shader_parameter("rotation_speed", -0.25 if kind == "diamonds" else 0.28)
	lights.material = light_material
	art_stage.add_child(lights)
	lights.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var icon := TextureRect.new()
	icon.name = "RewardArtwork"
	var foreground_kind := "diamond" if kind == "diamonds" else kind
	icon.texture = SHOP_KEY_ART if kind == "key" else load("res://assets/ui/shop_settings9/%s_foreground.png" % foreground_kind)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_stage.add_child(icon)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The canonical portrait-shaped key has much less transparent padding than
	# the cash/diamond art. Inset only the key so their visible sizes match.
	if kind == "key":
		icon.offset_left = 18.0; icon.offset_right = -18.0
		icon.offset_top = 34.0; icon.offset_bottom = -34.0
	else:
		icon.offset_top = 4.0; icon.offset_bottom = -4.0
	var float_time := 1.15 if kind == "key" else (1.35 if kind == "cash" else 1.5)
	var float_center := 34.0 if kind == "key" else 0.0
	# Bind to the icon so closing Shop also destroys its repeating tween.
	var bob := icon.create_tween().set_loops()
	bob.tween_property(icon, "position:y", float_center - 3.0, float_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(icon, "position:y", float_center + 4.0, float_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var text_col := VBoxContainer.new()
	text_col.name = "RewardDescription"
	text_col.custom_minimum_size = Vector2(180, 0)
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.alignment = BoxContainer.ALIGNMENT_CENTER
	text_col.add_theme_constant_override("separation", 0)
	row.add_child(text_col)
	var heading := _reference_label(32, 4)
	heading.name = "RewardHeading"
	heading.text = title.capitalize()
	heading.add_theme_color_override("font_color", Color.WHITE)
	text_col.add_child(heading)
	var description := _reference_label(18, 2)
	description.name = "RewardCopy"
	description.text = message
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_color_override("font_color", Color("f1f6ff"))
	text_col.add_child(description)
	var action := VBoxContainer.new()
	action.name = "RewardAction"
	action.custom_minimum_size = Vector2(184, 0)
	action.alignment = BoxContainer.ALIGNMENT_CENTER
	action.add_theme_constant_override("separation", 3)
	row.add_child(action)
	var reward := _reference_label(24, 4)
	reward.name = "RewardAmount"
	reward.text = "+1 KEY" if kind == "key" else ("+500 CASH" if kind == "cash" else "+10 DIAMONDS")
	reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reward.add_theme_color_override("font_color", Color("ffeb28") if kind == "key" else (Color("6af56b") if kind == "cash" else Color("20e3ff")))
	action.add_child(reward)
	var button := Button.new()
	button.name = "WatchKeyAdButton" if kind == "key" else ("WatchCashAdButton" if kind == "cash" else "WatchDiamondAdButton")
	button.custom_minimum_size = Vector2(0, 70)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	button.icon = SHOP_PLAY
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_constant_override("icon_max_width", 38)
	button.add_theme_constant_override("h_separation", 4)
	button.add_theme_font_override("font", REFERENCE_FONT)
	button.add_theme_font_size_override("font_size", 23)
	button.add_theme_constant_override("outline_size", 3)
	button.add_theme_color_override("font_outline_color", Color("241313"))
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color("e3e9f5"))
	var normal := _raised_box(Color("ffb409"), Color("6e2b05"), 16, 4)
	normal.shadow_color = Color("6e2004")
	normal.shadow_size = 4
	normal.shadow_offset = Vector2(0, 5)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", _raised_box(Color("ffca18"), Color("fff1a1"), 16, 4))
	button.add_theme_stylebox_override("pressed", _raised_box(Color("e38803"), Color("683207"), 16, 4))
	button.add_theme_stylebox_override("disabled", _box(Color("9a8248"), Color("554c38"), 16, 4))
	button.pressed.connect(_request_shop_ad.bind(kind))
	action.add_child(button)
	button.clip_contents = true
	var sweep := ColorRect.new()
	sweep.name = "WatchAdShine"
	sweep.color = Color.WHITE
	sweep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = ShineShader
	material.set_shader_parameter("rounded_button", true)
	material.set_shader_parameter("shine_color", Color(1.0, 1.0, 0.86, 0.34))
	sweep.material = material
	button.add_child(sweep)
	sweep.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return button

func _request_shop_ad(kind: String) -> void:
	# Scrolling over a card is not consent to open a fullscreen ad.
	if _collection_moved or Time.get_ticks_msec() < _collection_suppress_until: return
	match kind:
		"key": Ads.request_key_ad()
		"cash": Ads.request_cash_ad()
		"diamonds": Ads.request_diamond_ad()

func _refresh_ad_ui() -> void:
	if is_instance_valid(overlay):
		var offers := overlay.find_child("SpecialList",true,false)
		if offers != null and offers.visible:
			var selected := FiveLooks.read_selection()
			for card in offers.get_children(): card.refresh(selected)
	if is_instance_valid(privacy_options_row):
		privacy_options_row.visible = Ads.privacy_options_required()
	elif is_instance_valid(privacy_options_button):
		privacy_options_button.visible = Ads.privacy_options_required()
	if is_instance_valid(shop_key_button):
		if is_instance_valid(shop_key_balance):
			shop_key_balance.text = "Keys: %d/3" % GameState.displayed_key_count()
			if GameState.key_reserve > 0:
				shop_key_balance.text += "  •  %d saved for the next locker" % GameState.key_reserve
		for pair in [[shop_key_button, shop_key_status, "key"], [shop_cash_button, shop_cash_status, "cash"], [shop_diamond_button, shop_diamond_status, "diamonds"]]:
			var button: Button = pair[0]
			var status: Label = pair[1]
			var kind := String(pair[2])
			if not is_instance_valid(button): continue
			button.text = Ads.ad_button_text(kind)
			button.disabled = not Ads.can_press_reward_ad(kind)
			var shine := button.get_node_or_null("WatchAdShine") as Control
			if shine != null: shine.visible = not button.disabled
			if is_instance_valid(status): status.text = Ads.ad_status_text(kind)
		if is_instance_valid(shop_key_status):
			var privacy_detail: String = Ads.privacy_diagnostic_text()
			if not privacy_detail.is_empty(): shop_key_status.text += "\n" + privacy_detail
	# A late reward can arrive after Shop closes; home balances still refresh.
	_refresh_values()
	call_deferred("_try_ad_collection")
	if GameState.locker_ready() and Ads.can_present_ad_key_locker():
		call_deferred("_show_pending_locker")

# The Stat Upgrades screen has been removed from navigation. Existing saved
# upgrades remain in GameState and continue contributing their purchased stats.

func _open_level_select(page: int = -1) -> void:
	# Only instantiate one chapter on mobile.
	if page < 0: page = (GameState.unlocked_level - 1) / 100
	var first := page * 100 + 1
	var last := mini(first + 99, GameState.TOTAL_LEVELS)
	var box := _popup_base("Select Level")
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	var scroll := ScrollContainer.new()
	scroll.name = "LevelSelectScroll"
	scroll.custom_minimum_size = Vector2(480, 420)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.scroll_deadzone = 8
	scroll.add_child(grid)
	box.add_child(scroll)
	collection_scroll = scroll
	var pages := HBoxContainer.new()
	box.add_child(pages)
	for delta_page in [-1, 0, 1]:
		var nav := Button.new()
		nav.custom_minimum_size = Vector2(150, 56)
		nav.text = ["Previous", "%d–%d" % [first, last], "Next"][delta_page + 1]
		nav.disabled = delta_page == 0 or (delta_page < 0 and first == 1) or (delta_page > 0 and last == GameState.TOTAL_LEVELS)
		nav.pressed.connect(_open_level_select.bind(page + delta_page))
		pages.add_child(nav)
	for i in range(first, last + 1):
		var b := Button.new()
		var st := int(GameState.best_stars.get(str(i), 0))
		b.text = str(i) + ("\n" + "★".repeat(st) if st > 0 else "")
		b.custom_minimum_size = Vector2(84, 64)
		b.disabled = i > GameState.unlocked_level
		b.pressed.connect(func():
			if not _collection_moved and Time.get_ticks_msec() >= _collection_suppress_until:
				GameState.start_level(i))
		grid.add_child(b)
	_add_close(box)

func _popup(title: String, body: String) -> void:
	var box := _popup_base(title)
	var l := _font(24, 0)
	l.text = body
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(420, 80)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	_add_close(box)

func _popup_base(title: String) -> VBoxContainer:
	_close_overlay()
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var safe := ScreenUtil.safe_rect(get_viewport())
	var center := CenterContainer.new()
	overlay_safe = center
	center.minimum_size_changed.connect(_overlay_minimum_changed)
	overlay_inset = Vector2.ZERO
	_layout_overlay(safe)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _box(Color("2b2f45"), Color("14161f"), 20, 4))
	center.add_child(panel)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_theme_constant_override("margin_top", 20)
	m.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(m)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	m.add_child(box)
	var t := _font(36, 4)
	t.text = title
	t.add_theme_color_override("font_color", Color.WHITE)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	return box

func _add_close(box: VBoxContainer) -> void:
	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(300, 56)
	close.pressed.connect(_close_overlay)
	box.add_child(close)

func _restore_collection_position(target: ScrollContainer, value: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(target) and target == collection_scroll:
		target.scroll_vertical = value

func _input(event: InputEvent) -> void:
	# Never scroll the weapon collection through an active upgrade modal.
	if is_instance_valid(peak_upgrade_modal) and not peak_upgrade_modal.is_queued_for_deletion(): return
	# Do not start an underlying collection swipe through a modal purchase.
	if is_instance_valid(active_purchase_confirmation) and not active_purchase_confirmation.is_queued_for_deletion(): return
	if overlay == null and is_instance_valid(mission_scroll) and mission_scroll.is_visible_in_tree():
		_mission_input(event)
	if not is_instance_valid(collection_scroll) or overlay == null or not collection_scroll.is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed and _collection_touch == -1 and collection_scroll.get_global_rect().has_point(event.position):
			_collection_touch = event.index
			_collection_begin(event.position)
		elif not event.pressed and event.index == _collection_touch:
			_collection_finish()
			_collection_touch = -1
	elif event is InputEventScreenDrag and event.index == _collection_touch:
		_collection_drag(event.position)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and collection_scroll.get_global_rect().has_point(event.position):
			collection_scroll.scroll_vertical += -120 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 120
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and _collection_touch == -1 and collection_scroll.get_global_rect().has_point(event.position):
				_collection_mouse = true
				_collection_begin(event.position)
			elif not event.pressed and _collection_mouse:
				_collection_finish()
				_collection_mouse = false
	elif event is InputEventMouseMotion and _collection_mouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		_collection_drag(event.position)

func _mission_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _mission_touch == -1 and mission_scroll.get_global_rect().has_point(event.position):
			_mission_touch = event.index
			_mission_begin(event.position)
		elif not event.pressed and event.index == _mission_touch:
			_mission_finish()
			_mission_touch = -1
	elif event is InputEventScreenDrag and event.index == _mission_touch:
		_mission_drag(event.position)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and mission_scroll.get_global_rect().has_point(event.position):
			mission_scroll.scroll_vertical += -120 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 120
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and _mission_touch == -1 and mission_scroll.get_global_rect().has_point(event.position):
				_mission_mouse = true
				_mission_begin(event.position)
			elif not event.pressed and _mission_mouse:
				_mission_finish()
				_mission_mouse = false
	elif event is InputEventMouseMotion and _mission_mouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		_mission_drag(event.position)

func _mission_begin(point: Vector2) -> void:
	_mission_start_y = (mission_scroll.get_global_transform().affine_inverse() * point).y
	_mission_start_scroll = mission_scroll.scroll_vertical
	_mission_moved = false

func _mission_drag(point: Vector2) -> void:
	var local_y := (mission_scroll.get_global_transform().affine_inverse() * point).y
	var distance := local_y - _mission_start_y
	if absf(distance) < 8.0 and not _mission_moved:
		return
	_mission_moved = true
	_mission_suppress_until = Time.get_ticks_msec() + 250
	mission_scroll.scroll_vertical = _mission_start_scroll - roundi(distance)
	get_viewport().set_input_as_handled()

func _mission_finish() -> void:
	if _mission_moved:
		_mission_suppress_until = Time.get_ticks_msec() + 250
	_mission_moved = false

func _collection_begin(point: Vector2) -> void:
	_collection_start_y = (collection_scroll.get_global_transform().affine_inverse() * point).y
	_collection_start_scroll = collection_scroll.scroll_vertical
	_collection_moved = false

func _collection_drag(point: Vector2) -> void:
	var local_y := (collection_scroll.get_global_transform().affine_inverse() * point).y
	var distance := local_y - _collection_start_y
	if absf(distance) < 8.0 and not _collection_moved:
		return
	_collection_moved = true
	_collection_suppress_until = Time.get_ticks_msec() + 250
	collection_scroll.scroll_vertical = _collection_start_scroll - roundi(distance)
	get_viewport().set_input_as_handled()

func _collection_finish() -> void:
	if _collection_moved:
		_collection_suppress_until = Time.get_ticks_msec() + 250
	_collection_moved = false

func _close_overlay() -> void:
	_stop_range()
	_close_peak_upgrade()
	var was_streak := is_instance_valid(overlay) and overlay.name == "WinStreakOverlay"
	streak_status = null
	streak_cards.clear()
	overlay_cash_label = null
	overlay_gems_label = null
	overlay_keys_label = null
	streak_road = null
	shop_key_button = null
	shop_key_status = null
	shop_key_balance = null
	shop_cash_button = null
	shop_cash_status = null
	shop_diamond_button = null
	shop_diamond_status = null
	privacy_options_button = null
	privacy_options_row = null
	overlay_safe = null
	overlay_inset = Vector2.ZERO
	overlay_extra_top = 0.0
	collection_scroll = null
	_collection_touch = -1
	_collection_mouse = false
	_collection_moved = false
	if overlay:
		overlay.queue_free()
		overlay = null
		_refresh_values()
		_sync_wheel_badge()
		_sync_streak_badge()
	if was_streak and GameState.locker_ready() and Ads.can_present_ad_key_locker():
		call_deferred("_show_pending_locker")

func _toast(_msg: String) -> void:
	# User preference: no transient notices over the home or collection menu.
	# Intentional Settings and purchase-confirmation controls remain usable.
	pass

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if is_instance_valid(active_purchase_confirmation):
			if not active_purchase_confirmation.is_queued_for_deletion(): active_purchase_confirmation.canceled.emit()
			return
		if is_instance_valid(peak_upgrade_modal):
			_close_peak_upgrade()
			return
		if overlay:
			_close_overlay()

func _special_pressed(id: String) -> void:
	if not FiveLooks.Special.owned(id):
		Ads.request_special(id)
		return
	var current := FiveLooks.read_selection()
	if FiveLooks.Special.HEROES.has(id): current.look = id
	else: current.weapon = id
	if FiveLooks.save_selection(current.look, current.weapon):
		Sfx.play("upgrade")
		_refresh_values()
		_refresh_card()
		_refresh_ad_ui()
	else:
		_purchase_notice("SpecialSaveError", "Equip failed", "Try again. Your unlock is saved.")

func _offer_section(content: VBoxContainer) -> void:
	var offers := VBoxContainer.new()
	offers.name = "SpecialList"
	content.add_child(offers)
	for id in FiveLooks.Special.ITEMS:
		var card := preload("res://scripts/ui/special_card.gd").new()
		card.setup(id,_special_pressed)
		offers.add_child(card)
