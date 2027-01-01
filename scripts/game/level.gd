extends Node2D
## Apex Assassin core stealth loop.
## Tap floor to move, tap a guard to hunt. Auto-blade in range. Guards patrol,
## investigate noise, chase on sight, fire line-of-sight bullets, and search.
## Cover blocks sight/bullets; flashlight contact triggers immediate fire.
## Nearby guards hear gunfire. Kills award money and rare diamonds.

const CELL := 32.0
## Increase each existing obstacle footprint by 20%, about its own centre.
## The repaired authored layouts leave space for this larger art and collision.
const OBSTACLE_GROW := 3.0
const OBSTACLE_SCALE := 1.20
const ORIGIN := Vector2(24, 140)
const FONT := preload("res://assets/fonts/Baloo2.ttf")
const PAUSE_FONT := preload("res://assets/fonts/LilitaOne-Regular.ttf")
const FLOOR := preload("res://assets/environment/depot/floor_real.png")
## Real pixels cut from the approved depot concept (tools/extract_depot_art.py).
const DEPOT := "res://assets/environment/depot/"
const CONTAINER_KEYS := ["blue", "red", "olive"]
const SRC_THICK := 91.0          # container width in the concept art
## Bright, colourful original depot art, while beams stay legible.
const GRADE_FLOOR := Color(1.0, 1.0, 1.0)
const GRADE_OUTSIDE := Color(0.52, 0.54, 0.56)
const GRADE_WALL := Color(1.0, 0.98, 1.0)
const GRADE_CRATE := Color(1.0, 0.98, 0.94)
const GRADE_PROP := Color(0.95, 0.97, 1.0)
## Camera: visible grid cells across the width. 15 shows 25% more world
## than the old 12-cell view (actors are 20% smaller), and still follows the player.
const CAM_VIEW_CELLS := 15.0
var cam_scale := 1.0
const FLOOR_TILE := 320.0         # 256px concept tile at world scale
var _c_cap_a := {}
var _c_cap_b := {}
var _c_cap_l := {}
var _c_cap_r := {}
var _c_mid := {}
var _c_mid_h := {}
var _c_depth := {}
var _c_depth_h := {}
const CRATE_TOP := preload("res://assets/environment/depot/crate_real_top.png")
const CRATE_DEPTH := preload("res://assets/environment/depot/crate_real_depth.png")
const DRAIN_TEX := preload("res://assets/environment/depot/drain_real.png")
const ARROW_TEX := preload("res://assets/environment/depot/arrow_real.png")
const TARGET_TEX := preload("res://assets/ui/target.png")
const GEM_TEX := preload("res://assets/ui/gem_drop.png")
const MONEY_TEX := preload("res://assets/ui/cash.png")
const CASH_LOOT_SIZE := 40.0
const GEM_LOOT_SIZE := 24.0
const CASH_FLOAT_TEXT_SIZE := 34
const CASH_FLOAT_ICON_SIZE := 40.0
const KEY_TEX := preload("res://assets/ui/v72/key.png")
const LockerRewards := preload("res://scripts/ui/locker_rewards.gd")
const RewardCollection := preload("res://scripts/ui/reward_collection.gd")
const SLASH_TEX := preload("res://assets/fx/slash.png")
const SPARK_TEX := preload("res://assets/fx/spark.png")
const BLOOD_TEX := preload("res://assets/fx/blood_splatter_game.png")
const BLOOD_FOOTPRINT_TEX := preload("res://assets/fx/blood_footprint.png")
const BLOOD_DECAL_SIZE := 132.0
const BLOOD_PICKUP_RADIUS := 28.0
const BLOOD_PRINT_SPACING := 24.0
const BLOOD_PRINT_LIMIT := 180
const GRASS_TILE := 32.0
# One grass unit is four individual tiles, arranged in a 2x2 square.
const GRASS_UNIT := GRASS_TILE * 2.0
# Patch sizes count whole grass units, not individual tiles.
const GRASS_SHAPES := [Vector2i(4, 4), Vector2i(1, 3), Vector2i(2, 3)]
const ActorRigScript := preload("res://scripts/game/six_enemy_rig.gd")
# Ten selectable characters. Guards keep their approved gun rig.
const FiveLookPlayerRig := preload("res://scripts/game/ten_character_player.gd")
const FiveLookSelection := preload("res://scripts/game/ten_character_selection.gd")
const FOOTSTEP_FILE := "res://assets/audio/footsteps.mp3"
const WorldBackplate := preload("res://scripts/game/world_backplate.gd")
const BloodDecals := preload("res://scripts/game/blood_decals.gd")
const GrassCanopy := preload("res://scripts/game/grass_canopy.gd")
const LevelResult := preload("res://scripts/ui/level_result.gd")
const OutcomeScreen15 := preload("res://scripts/ui/outcome_screen15.gd")
const DeathVignette15 := preload("res://scripts/ui/outcome_vignette15.gdshader")
const VisibilityRouter := preload("res://scripts/game/visibility_router.gd")
const PeakSkillControl := preload("res://scripts/ui/peak_skill_control.gd")
const PeakSkillVisuals := preload("res://scripts/game/peak_skill_visuals.gd")
# Initial tuning: an ordinary guard falls within a cover-blocked blast; smoke
# obscures sight for six seconds. Neither effect changes map collision.
const PEAK_BLAST_RADIUS := 100.0
const PEAK_SMOKE_RADIUS := 85.0
const PEAK_SMOKE_SECONDS := 6.0
# Roughly half the former throw speed (0.42s) so the flight is easy to follow.
const PEAK_GRENADE_FLIGHT_SECONDS := 0.90
# The canister travels briefly to the release-time player position, then the
# original smoke cloud and its six-second rules begin on landing.
const PEAK_SMOKE_FLIGHT_SECONDS := 0.55
# Account for the guard artwork's visible footprint, not just its centre.
const GUARD_GAP := 78.0
# Body clearance beyond the universal four-unit blocker: wider than before.
const GUARD_WALL_MARGIN := 20.0
const GUARD_AVOID_HOLD := 0.55
const PLAYER_SCALE := 2.05 * 1.08
const SHOT_ALERT_RADIUS := 420.0
const ArrivalFX := preload("res://scripts/game/arrival_and_strikes.gd")
const Gate := preload("res://scripts/game/map_gate.gd")
var gates: Array[Gate] = []
var arrival_fx: ArrivalFX
var striped_entry := Vector2.INF
var _entry_roster_pending := false
const ENTRY_CLEARANCE := 320.0
const START_SEPARATION := 160.0
const PLAYER_HIT_RADIUS := 16.0
const PLAYER_LIGHT_RADIUS := 22.0
# Body-to-body touch, not the much larger flashlight/vision cone.
const GUARD_TOUCH_RADIUS := ActorRigScript.BODY_WIDTH * 0.5
const ENEMY_DAMAGE_MULTIPLIER := 1.25
const BULLET_DAMAGE := 125.0 # 25% above the former 100-point fallback
const BULLET_SPEED := 660.0 # faster than v0.6.2's 420 world units/second
const ALERT_SPEED_MULTIPLIER := 2.07  # v0.6.3 chase speed * 1.15
const CHASE_MEMORY_SECONDS := 7.0  # countdown while the player is not visible
const ALERT_FREEZE := 0.25
const FIRST_SHOT_DELAY := 0.50       # sight first; a real shot spreads the alarm
const KILL_ALERT_RADIUS := 320.0    # ten 32-unit cells; all takedowns
const INVESTIGATE_SPEED_MULTIPLIER := 1.45
const ALERT_STOP_DISTANCE := 36.0  # close pursuit, not the old 128-unit stand-off
const DIAMOND_LEVEL_CHANCE := 0.60 # at most one carrier per level
const MONEY_STANDARD := 10
const MONEY_HEAVY := 20
const MONEY_SILENT_BONUS := 5
const HEALTH_BAR_SIZE := Vector2(64, 8)
const SPECIALIST_DEBUT := {"breacher": 121, "tracker": 241, "sentry": 421}
const ENEMY_PROFILES := {
	"breacher": {"weapon": "Twin-12", "damage": 230.0, "interval": 1.34, "speed": 50.0, "vision": 195.0, "hp": 3, "spread": 2.8},
	"tracker": {"weapon": "Lynx Crossbow", "damage": 260.0, "interval": 1.18, "speed": 65.0, "vision": 260.0, "hp": 1, "spread": 0.4},
	"sentry": {"weapon": "Arc Coil", "damage": 320.0, "interval": 1.52, "speed": 41.0, "vision": 260.0, "hp": 3, "spread": 0.2},
	# Damage, fire interval, run speed and aim spread are gameplay properties,
	# not cosmetic names. Sniper hits are very damaging, but not automatically fatal.
	"guard":   {"weapon": "AR-9",   "damage": 100.0, "interval": 0.50, "speed": 58.0, "vision": 250.0, "hp": 1, "spread": 2.0},
	"soldier": {"weapon": "AK-47X", "damage": 190.0, "interval": 0.60, "speed": 56.0, "vision": 255.0, "hp": 2, "spread": 2.5},
	"officer": {"weapon": "M4A1-S", "damage": 120.0, "interval": 0.48, "speed": 61.0, "vision": 260.0, "hp": 2, "spread": 0.3},
	"heavy":   {"weapon": "MG-500", "damage": 100.0, "interval": 0.18, "speed": 45.0, "vision": 225.0, "hp": 3, "spread": 4.0},
	"swat":    {"weapon": "Vector-X", "damage": 145.0, "interval": 0.26, "speed": 68.0, "vision": 250.0, "hp": 2, "spread": 1.5},
	"sniper":  {"weapon": "SR-98",  "damage": 500.0, "interval": 1.65, "speed": 40.0, "vision": 340.0, "hp": 1, "spread": 0.02},
	# Special enemies retain one-hit melee. Health here only permits Medic to
	# heal already-wounded living allies; it never protects against the knife.
	"medic":    {"weapon": "Med-Gun",      "damage": 105.0, "interval": 0.72, "speed": 56.0, "vision": 250.0, "hp": 2, "spread": 1.5},
	"engineer": {"weapon": "Tesla-Gun",    "damage": 125.0, "interval": 1.10, "speed": 52.0, "vision": 250.0, "hp": 2, "spread": 1.0},
	"bomber":   {"weapon": "GL-40",        "damage": 220.0, "interval": 1.45, "speed": 47.0, "vision": 245.0, "hp": 3, "spread": 1.2},
	"shield":   {"weapon": "Pulse-SMG",    "damage": 130.0, "interval": 0.43, "speed": 48.0, "vision": 250.0, "hp": 3, "spread": 1.1},
	"mutant":   {"weapon": "Bio-Rifle",    "damage": 110.0, "interval": 0.90, "speed": 61.0, "vision": 260.0, "hp": 2, "spread": 1.2},
	"boss":     {"weapon": "Plasma-Rifle", "damage": 550.0, "interval": 1.85, "speed": 48.0, "vision": 300.0, "hp": 5, "spread": 0.25},
}
const DRAG_REPATH_INTERVAL := 0.045

enum GState { PATROL, INVESTIGATE, ALERT, SEARCH, DEAD }

var data: Dictionary = {}
var grid := AStarGrid2D.new()
# Guards need a wider navigation clearance than the player.
var guard_grid := AStarGrid2D.new()
var wall_rects: Array[Rect2] = []
var crate_rects: Array[Rect2] = []
# Pre-grown once; used by movement, bullet blocking and the analytic vision rays.
var blocking_rects: Array[Rect2] = []
# Separate wider guard-clearance geometry; player, bullet and light collision stay unchanged.
var guard_blocking_rects: Array[Rect2] = []
var shadow_rects: Array[Rect2] = []
# Complete 32-unit grass tiles, grouped into compact open or prop-edge rectangles.
# They never add collision or modify either navigation grid.
var grass_rects: Array[Rect2] = []
var grass_groups: Array[Dictionary] = []
var grass_entry_serial := 0
var grass_entry_point := Vector2(INF, INF)
var grass_entry_direction := Vector2.ZERO
var active_look := "standard"
var player_pos := Vector2.ZERO
var player_velocity := Vector2.ZERO
var player_face := -PI / 2
var player_path := PackedVector2Array()
var player_router: RefCounted
var player_hp := 1000.0
var invuln := 0.0
# Volatile combat states; never written to the player's save.
var poison_ticks := 0
var poison_timer := 0.0
var poison_damage := 0.0
var shock_slow_left := 0.0
var attack_cd := 0.0
# A melee strike is wind-up/impact/recovery, not an instant hidden kill.
# State is attempt-local; it is never written to the player's save.
const PLAYER_TURN_RATE16 := 1080.0 * PI / 180.0
var attack_target16 := -1
var rear_strike16 := false
var attack_started16 := false
var attack_elapsed16 := 0.0
var hunt_target := -1
var repath := 0.0
var player_rig: Node2D
var guards: Array[Dictionary] = []
var bullets: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var loot_particles: Array[Dictionary] = []
# Currency feedback is cosmetic and never credits the wallet.
var blood_splats: Array[Dictionary] = []
var blood_footprints: Array[Dictionary] = []
var blood_steps_remaining := 0
var blood_step_distance := 0.0
var blood_left_foot := false
var key_on_floor := false
var key_magnet_active := false
const KEY_MAGNET_RADIUS := 120.0
const KEY_MAGNET_SPEED := 320.0
var is_bonus_level := false
var bonus_milestone := 0
var bonus_badge: Label
var key_position := Vector2.ZERO
var key_icon: TextureRect
var key_label: Label
var key_guide: Button
var locker_ui: Control
var kills := 0
var total := 0
var gems_collected := 0 # legacy name; these are diamonds
var money_collected := 0
var victory_delay := -1.0
var attempt_id15 := 0
var revived_once15 := false
var initial_keys15 := 0
var new_keys15 := 0
var revive_shield_left15 := 0.0
var _prior_time_scale15 := 1.0
var _slow_active15 := false
var _outcome_locker_pending15 := false
var damage_taken := 0
var was_alerted := false
var finished := false
# Only a failed completion may be retried; a second tap cannot pay twice.
var completion_retry_pending := false
var loss_retry_pending := false
var _pause_action_busy := false
var elapsed := 0.0
var counter: Label
var gem_label: Label
var money_label: Label
var money_caption: Label
var gem_caption: Label
var money_panel: Panel
var gem_panel: Panel
var status_label: Label
var overlay: Control
var end_center: CenterContainer
var hud: Control
var hint: Label
var player_health_anchor: Control
var player_health_bar: ProgressBar
var player_health_label: Label
# During the first three seconds, patrol target selection keeps the idle
# spawn clear; sight, damage and alert pursuit are never suppressed.
var _opening_patrol_time := 0.0
var rng := RandomNumberGenerator.new()
var floor_details: Array[Dictionary] = []
var shake := 0.0
# Screen motion must not advance the gameplay/patrol random generator.
var shake_rng := RandomNumberGenerator.new()
var hit_stop := 0.0
var base_position := Vector2.ZERO
var dragging := false
var drag_target := Vector2.ZERO
var drag_repath := 0.0
var drag_dirty := false
var walkable_regions: Array = []
var region_by_cell := {}
var guard_walkable_regions: Array = []
var guard_region_by_cell := {}
var map_backplate: Node2D
var map_blood: Node2D
var map_cover: Node2D
var map_grass: Node2D
var fx_font: FontVariation
var backstabs := 0
var pause_btn: Button
var target_icon: TextureRect
var gem_icon: TextureRect
var money_icon: TextureRect
var strike_flash := 0.0
var strike_point := Vector2.ZERO
var strike_angle := 0.0
var strike_silent := false
var peak_control: Control
var peak_visual: Node2D
var peak_aim_help: Label
var peak_help_time := 0.0
# A fresh attempt automatically equips up to the purchased carry capacity.
# Everything else remains in GameState's saved stock for later attempts.
var peak_carried := {"grenade": 0, "smoke": 0}
var peak_flights: Array[Dictionary] = []
var peak_smoke: Array[Dictionary] = []
var peak_explosions: Array[Dictionary] = []
var footsteps_player: AudioStreamPlayer
var _footsteps_focused := true
var _footsteps_suspended := false

func _load_depot() -> void:
	var shared := GameState.depot_textures()
	for k in CONTAINER_KEYS:
		_c_cap_a[k] = shared[k + "_cap_a"]
		_c_cap_b[k] = shared[k + "_cap_b"]
		_c_cap_l[k] = shared[k + "_cap_l"]
		_c_cap_r[k] = shared[k + "_cap_r"]
		_c_mid[k] = shared[k + "_mid"]
		_c_mid_h[k] = shared[k + "_mid_h"]
		_c_depth[k] = shared[k + "_depth"]
		_c_depth_h[k] = shared[k + "_depth_h"]

func _ready() -> void:
	for kind in ["grenade", "smoke"]:
		peak_carried[kind] = mini(GameState.peak_skill_count(kind), GameState.peak_upgrade_level(kind, "capacity"))
	_load_depot()
	bonus_milestone = GameState.active_bonus_level
	is_bonus_level = bonus_milestone > 0
	attempt_id15 = GameState.begin_attempt15()
	initial_keys15 = GameState.displayed_key_count()
	Ads.prepare_outcome_ads15()
	# Use a different authored arena from the just-cleared milestone, so the
	# extra stage is not simply the same level repeated.
	var map_number := maxi(1, bonus_milestone - 5) if is_bonus_level else GameState.current_level
	rng.seed = 9000 + map_number
	_load_level(map_number)
	_build_grid()
	_build_walkable_regions()
	_build_shadows()
	_build_floor_details()
	_build_grass()
	# The floor and cover remain fixed; artwork never shifts with player motion.
	map_backplate = WorldBackplate.new()
	map_backplate.setup(self)
	map_backplate.show_behind_parent = true
	add_child(map_backplate)
	# The original permanent stains are a retained layer between floor and
	# dynamic paths/lights, so unchanged decals are not rebuilt every frame.
	map_blood = BloodDecals.new()
	map_blood.setup(self)
	add_child(map_blood)
	arrival_fx = ArrivalFX.new()
	add_child(arrival_fx.ground)
	# A separate retained cover layer sits above path/flashlights and below
	# actors, so the original obstacle/lighting appearance remains unchanged.
	map_cover = WorldBackplate.new()
	map_cover.setup(self, true)
	add_child(map_cover)
	fx_font = FontVariation.new()
	fx_font.base_font = FONT
	fx_font.variation_embolden = 1.0
	_build_guards()
	_place_level_key()
	_build_player()
	_setup_footsteps()
	# Above both actor rigs and cover, but below health/alert labels and HUD.
	map_grass = GrassCanopy.new()
	map_grass.setup(self)
	add_child(map_grass)
	add_child(arrival_fx)
	arrival_fx.enter(player_pos)
	arrival_fx.plan_entrance(self)
	arrival_fx.enabled = not is_bonus_level and map_number >= 32 and (map_number - 32) % 3 == 0
	_install_gates(map_number)
	player_rig.modulate.a = 0.0
	peak_visual = PeakSkillVisuals.new()
	peak_visual.setup(self)
	add_child(peak_visual)
	_build_hud()
	Ads.ad_key_locker_ready.connect(_on_ad_key_locker_ready)
	Ads.changed.connect(_on_ads_changed)
	player_hp = _player_max_health()
	_build_player_health_bar()
	get_viewport().size_changed.connect(_fit_world)
	get_viewport().size_changed.connect(_layout_hud)
	ScreenUtil.watch(self, _on_safe_area_changed)
	_fit_world()
	_layout_hud()
	if GameState.locker_ready() and Ads.can_present_ad_key_locker():
		call_deferred("_show_locker")
	if is_bonus_level:
		hint.text = "BONUS LEVEL — ENEMIES CANNOT DAMAGE YOU"
		var banner := Label.new()
		banner.name = "BonusIntro"
		banner.text = "BONUS LEVEL"
		banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		banner.add_theme_font_override("font",PAUSE_FONT)
		banner.add_theme_font_size_override("font_size",86)
		banner.add_theme_color_override("font_color",Color("ffdf47"))
		banner.add_theme_color_override("font_outline_color",Color("331649"))
		banner.add_theme_constant_override("outline_size",16)
		hud.add_child(banner)
		banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		banner.position.y = 340
		var intro := banner.create_tween()
		intro.tween_property(banner,"position:y",285.0,0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		intro.tween_interval(1.6)
		intro.tween_property(banner,"modulate:a",0.0,0.4)
		intro.tween_callback(banner.queue_free)
	elif GameState.current_level == 1:
		hint.text = "Tap to move  •  Tap a guard to hunt  •  Hide in grass"
		var tw := create_tween()
		tw.tween_interval(5.0)
		tw.tween_property(hint, "modulate:a", 0.0, 0.8)
	queue_redraw()

func _on_safe_area_changed() -> void:
	_fit_world()
	_layout_hud()

func _fit_world() -> void:
	if data.is_empty():
		return
	var safe := ScreenUtil.safe_rect(get_viewport())
	# Zoom in on the player instead of shrinking the whole arena to fit.
	cam_scale = maxf(0.1, safe.size.x / (CAM_VIEW_CELLS * CELL))
	scale = Vector2.ONE * cam_scale
	_update_camera(1.0)
	queue_redraw()

func _update_camera(delta: float) -> void:
	if data.is_empty():
		return
	var safe := ScreenUtil.safe_rect(get_viewport())
	var map_rect := Rect2(ORIGIN, Vector2(float(data.width), float(data.height)) * CELL)
	var opening := is_instance_valid(arrival_fx) and arrival_fx.age < 0.95
	var framing := lerpf(0.79, 1.0, smoothstep(0.0, 0.95, arrival_fx.age)) if opening else 1.0
	cam_scale = maxf(0.1, safe.size.x / (CAM_VIEW_CELLS * CELL)) * framing
	scale = Vector2.ONE * cam_scale
	# Keep the player a little below centre so the HUD does not cover them.
	var focus := safe.position + Vector2(safe.size.x * 0.5, safe.size.y * 0.54)
	var target := focus - player_pos * cam_scale
	# Clamp so the arena always covers the screen; centre it if it is smaller.
	var min_x := safe.end.x - map_rect.end.x * cam_scale
	var max_x := safe.position.x - map_rect.position.x * cam_scale
	target.x = (min_x + max_x) * 0.5 if min_x > max_x else clampf(target.x, min_x, max_x)
	var min_y := safe.end.y - map_rect.end.y * cam_scale
	var max_y := safe.position.y - map_rect.position.y * cam_scale
	target.y = (min_y + max_y) * 0.5 if min_y > max_y else clampf(target.y, min_y, max_y)
	base_position = target if opening else base_position.lerp(target, minf(1.0, delta * 9.0))
	position = base_position

func _apply_shake(delta: float) -> void:
	if shake > 0.0:
		shake = maxf(0.0, shake - delta * 26.0)
		position = base_position + Vector2(shake_rng.randf_range(-shake, shake), shake_rng.randf_range(-shake, shake))
	elif position != base_position:
		position = base_position

func _layout_hud() -> void:
	_layout_hud_for_rect(ScreenUtil.safe_rect(get_viewport()))

var _wallet_scale := 1.0

func _layout_hud_for_rect(safe: Rect2) -> void:
	# Three equally spaced slots with aligned icon/value centres. Everything
	# shrinks together on narrow safe areas instead of overlapping the pause.
	_wallet_scale = minf(1.0, safe.size.x / 720.0)
	var s := _wallet_scale
	var wallet_left := safe.position.x + safe.size.x * 0.275
	var wallet_right := safe.end.x - 92.0 * s
	var slot := maxf(1.0, (wallet_right - wallet_left) / 3.0)
	var money_x := wallet_left
	var diamond_x := wallet_left + slot
	var key_x := wallet_left + slot * 2.0
	if money_panel:
		money_panel.position = Vector2(money_x - 4.0 * s, safe.position.y + 18.0 * s)
		money_panel.size = Vector2(slot - 4.0 * s, 62.0 * s)
	if gem_panel:
		gem_panel.position = Vector2(diamond_x - 4.0 * s, safe.position.y + 18.0 * s)
		gem_panel.size = Vector2(slot - 4.0 * s, 62.0 * s)
	if target_icon:
		target_icon.position = safe.position + Vector2(24, 26) * s
		target_icon.size = Vector2(64, 64) * s
	if counter:
		counter.position = safe.position + Vector2(88, 25) * s
		counter.size = Vector2(92, 64) * s
		counter.clip_text = true
		counter.add_theme_font_size_override("font_size", maxi(10, roundi(52.0 * s)))
	var y := safe.position.y + 26.0 * s
	for pair in [[money_icon,money_label,money_x], [gem_icon,gem_label,diamond_x], [key_icon,key_label,key_x]]:
		var icon: TextureRect = pair[0]
		var amount: Label = pair[1]
		if icon:
			icon.position = Vector2(float(pair[2]), y)
			icon.size = Vector2.ONE * 40.0 * s
		if amount:
			# Scale a fixed-height label as a whole. Godot otherwise retains the
			# previous font's minimum height when a phone viewport shrinks.
			amount.scale = Vector2.ONE * s
			amount.position = Vector2(float(pair[2]) + 43.0 * s, y - 6.0 * s)
			amount.size = Vector2(maxf(1.0, (slot - 46.0 * s) / s), 52.0)
			amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			amount.clip_text = true
	if status_label:
		status_label.position = safe.position + Vector2(30, 96) * s
	if bonus_badge:
		bonus_badge.position = safe.position + Vector2(30, 130) * s
	if key_guide:
		key_guide.position = key_icon.position if key_icon else Vector2.ZERO
		key_guide.size = Vector2.ONE * 40.0 * s
	if pause_btn:
		pause_btn.position = Vector2(safe.end.x - 84.0 * s, safe.position.y + 24.0 * s)
		pause_btn.size = Vector2.ONE * 60.0 * s
		pause_btn.add_theme_font_size_override("font_size", maxi(10, roundi(28.0 * s)))
	if hint:
		hint.position = Vector2(safe.position.x, safe.end.y - 50)
		hint.size = Vector2(safe.size.x, 40)
	if is_instance_valid(peak_control):
		var skill_scale := minf(s, safe.size.y / 420.0)
		peak_control.scale = Vector2.ONE * skill_scale
		peak_control.position = Vector2(safe.position.x + 16.0 * skill_scale, safe.end.y - (peak_control.size.y + 16.0) * skill_scale)
	if is_instance_valid(peak_aim_help):
		peak_aim_help.scale = Vector2.ONE * s
		peak_aim_help.position = Vector2(safe.position.x + 150.0 * s, safe.end.y - 102.0 * s)
		peak_aim_help.size = Vector2(maxf(10.0, safe.size.x / s - 170.0), 70.0)
	if is_instance_valid(end_center):
		ScreenUtil.fit_container(end_center, safe)
	_refresh_wallet()

func _load_level(n: int) -> void:
	for gate in gates: gate.queue_free()
	gates.clear()
	data = GameState.level_data(n).duplicate()
	if data.is_empty():
		return
	# The hazard stripe belongs to the perimeter wall, including on flipped
	# layouts. Keep the wall closed after the one-way entrance animation.
	_entry_roster_pending = false
	striped_entry = Vector2.INF
	for key in data.get("wall_kinds", {}):
		if data.wall_kinds[key] != "gate": continue
		striped_entry = _cover_rect(data.walls[int(key)]).get_center()
		var mark := _to_cell(striped_entry)
		var inward := 2 if mark.y < int(data.height) * 0.5 else -2
		data.spawn = [mark.x, mark.y + inward]
		_entry_roster_pending = true
		break
	player_pos = _cell_center(data.spawn[0], data.spawn[1])
	for w in data.walls:
		wall_rects.append(_cover_rect(w))
	for c in data.crates:
		crate_rects.append(_cover_rect(c))
	blocking_rects.clear()
	for rect in wall_rects:
		blocking_rects.append(rect.grow(4.0))
	for rect in crate_rects:
		blocking_rects.append(rect.grow(4.0))
	guard_blocking_rects.clear()
	for rect in blocking_rects:
		guard_blocking_rects.append(rect.grow(GUARD_WALL_MARGIN))

func _cover_rect(item: Array) -> Rect2:
	# Keep the old obstacle centre fixed while enlarging both dimensions by 20%.
	var previous := Rect2(ORIGIN + Vector2(item[0], item[1]) * CELL, Vector2(item[2], item[3]) * CELL).grow(OBSTACLE_GROW)
	var new_size := previous.size * OBSTACLE_SCALE
	return Rect2(previous.get_center() - new_size * 0.5, new_size)

func _cell_center(x: int, y: int) -> Vector2:
	return ORIGIN + Vector2(x + 0.5, y + 0.5) * CELL

func _to_cell(p: Vector2) -> Vector2i:
	return Vector2i(int(floor((p.x - ORIGIN.x) / CELL)), int(floor((p.y - ORIGIN.y) / CELL)))

func _configure_grid(target: AStarGrid2D, diagonals: int) -> void:
	# A level may be reloaded into an existing instance during tests/tools.
	target.clear()
	target.region = Rect2i(0, 0, int(data.width), int(data.height))
	target.cell_size = Vector2.ONE * CELL
	target.offset = ORIGIN + Vector2.ONE * CELL * 0.5
	target.diagonal_mode = diagonals
	target.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	target.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	target.update()

func _build_grid() -> void:
	# Cover is static between rebuilds, so invalidate cached visibility edges.
	player_router = null
	_configure_grid(grid, AStarGrid2D.DIAGONAL_MODE_NEVER)
	_configure_grid(guard_grid, AStarGrid2D.DIAGONAL_MODE_NEVER)
	# Supplied maps may have 100 rectangles. Paint their bounded cells instead
	# of testing every cell against every obstacle. has_point preserves the
	# original exact cell-centre rule, including the existing safety margins.
	for rect in blocking_rects:
		_paint_grid_rect(grid, rect)
	for rect in guard_blocking_rects:
		_paint_grid_rect(guard_grid, rect)

func _paint_grid_rect(target: AStarGrid2D, rect: Rect2) -> void:
	# Conservative bounds plus has_point preserve the former inclusive/exclusive
	# edge behavior exactly, including fractional-size source rectangles.
	var x0 := clampi(floori((rect.position.x - ORIGIN.x) / CELL) - 1, 0, int(data.width) - 1)
	var y0 := clampi(floori((rect.position.y - ORIGIN.y) / CELL) - 1, 0, int(data.height) - 1)
	var x1 := clampi(ceili((rect.end.x - ORIGIN.x) / CELL) + 1, 0, int(data.width) - 1)
	var y1 := clampi(ceili((rect.end.y - ORIGIN.y) / CELL) + 1, 0, int(data.height) - 1)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if rect.has_point(_cell_center(x, y)):
				target.set_point_solid(Vector2i(x, y), true)

# Separate connected regions stop patrol and search from selecting a cell
# that is player-accessible but too narrow for a guard body.
func _build_walkable_regions() -> void:
	_fill_regions(grid, walkable_regions, region_by_cell)
	_fill_regions(guard_grid, guard_walkable_regions, guard_region_by_cell)
	if _entry_roster_pending:
		_entry_roster_pending = false
		_fit_entry_roster()

# The stripe can be far from the original spawn. Reserve safe authored
# starts first, then translate only conflicting patrols on this map copy.
func _fit_entry_roster() -> void:
	var reserved := PackedVector2Array()
	var conflicts: Array[int] = []
	for i in data.guards.size():
		var guard: Dictionary = data.guards[i]
		var start := _cell_center(int(guard.x), int(guard.y))
		if start.distance_to(player_pos) < ENTRY_CLEARANCE:
			conflicts.append(i)
		else:
			reserved.append(start)
	if conflicts.is_empty(): return
	data.guards = data.guards.duplicate(true)
	var region := int(region_by_cell.get(_to_cell(player_pos), -1))
	for i in conflicts:
		var guard: Dictionary = data.guards[i]
		var origin := Vector2i(int(guard.x), int(guard.y))
		var area := int(guard_region_by_cell.get(origin, -1))
		if area < 0: continue
		var best := INF
		var chosen := origin
		var endpoint := origin
		var heading := Vector2i.RIGHT
		if guard.route.size() > 1:
			heading = Vector2i(guard.route[1][0], guard.route[1][1]) - origin
		for cell: Vector2i in guard_walkable_regions[area]:
			var cost := float(cell.distance_squared_to(origin))
			if cost >= best or region_by_cell.get(cell, -2) != region: continue
			var point := _cell_center(cell.x, cell.y)
			if point.distance_to(player_pos) < ENTRY_CLEARANCE: continue
			var free := true
			for other in reserved:
				if point.distance_to(other) < START_SEPARATION:
					free = false
					break
			if not free: continue
			for step: Vector2i in [heading, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
				var to := cell + step
				if to == cell or guard_region_by_cell.get(to, -1) != area: continue
				if not _guard_line_clear(point, _cell_center(to.x, to.y)): continue
				chosen = cell
				endpoint = to
				best = cost
				break
		if is_finite(best):
			guard.x = chosen.x
			guard.y = chosen.y
			guard.route = [[chosen.x, chosen.y], [endpoint.x, endpoint.y]]
			reserved.append(_cell_center(chosen.x, chosen.y))

func _fill_regions(source: AStarGrid2D, regions: Array, lookup: Dictionary) -> void:
	regions.clear()
	lookup.clear()
	var directions := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	for y in range(int(data.height)):
		for x in range(int(data.width)):
			var cell := Vector2i(x, y)
			if source.is_point_solid(cell) or lookup.has(cell):
				continue
			var rid := regions.size()
			var queue: Array[Vector2i] = [cell]
			lookup[cell] = rid
			var cursor := 0
			while cursor < queue.size():
				var here := queue[cursor]
				cursor += 1
				for d in directions:
					var next: Vector2i = here + d
					if source.is_in_boundsv(next) and not source.is_point_solid(next) and not lookup.has(next):
						lookup[next] = rid
						queue.append(next)
			regions.append(queue)

func _guard_solid(p: Vector2) -> bool:
	for rect in guard_blocking_rects:
		if rect.has_point(p):
			return true
	return false

func _solid(p: Vector2) -> bool:
	for rect in blocking_rects:
		if rect.has_point(p):
			return true
	return false

# Exact ray/rectangle intersections replace repeated 64-step point sampling.
# The light still uses 40 rays, but this eliminates thousands of rectangle
# checks per guard per frame, a major source of mobile frame-time spikes.
func _raycast_distance(origin: Vector2, direction: Vector2, max_distance: float, nearby: Array[Rect2] = []) -> float:
	var closest := max_distance
	var candidates: Array[Rect2] = nearby if not nearby.is_empty() else blocking_rects
	# Conservative segment bounding box: reject distant cover without division.
	# The small padding keeps tangent/corner cases in the exact slab test below.
	var finish := origin + direction * max_distance
	var min_x := minf(origin.x, finish.x) - 0.001
	var max_x := maxf(origin.x, finish.x) + 0.001
	var min_y := minf(origin.y, finish.y) - 0.001
	var max_y := maxf(origin.y, finish.y) + 0.001
	for rect in candidates:
		if rect.end.x < min_x or rect.position.x > max_x or rect.end.y < min_y or rect.position.y > max_y:
			continue
		var enter := 0.0
		var leave := closest
		if absf(direction.x) < 0.000001:
			if origin.x < rect.position.x or origin.x >= rect.end.x:
				continue
		else:
			var ax := (rect.position.x - origin.x) / direction.x
			var bx := (rect.end.x - origin.x) / direction.x
			enter = maxf(enter, minf(ax, bx))
			leave = minf(leave, maxf(ax, bx))
			if enter > leave:
				continue
		if absf(direction.y) < 0.000001:
			if origin.y < rect.position.y or origin.y >= rect.end.y:
				continue
		else:
			var ay := (rect.position.y - origin.y) / direction.y
			var by := (rect.end.y - origin.y) / direction.y
			enter = maxf(enter, minf(ay, by))
			leave = minf(leave, maxf(ay, by))
			if enter > leave:
				continue
		if leave >= 0.0 and enter <= closest:
			closest = maxf(0.0, enter)
	return closest

func _build_shadows() -> void:
	# Cast short soft shadows down-right from every obstacle.
	for r in wall_rects + crate_rects:
		var s := Rect2(r.position + Vector2(6, 10), r.size + Vector2(10, 14))
		shadow_rects.append(s)

func _build_floor_details() -> void:
	# Scatter drains/arrows on open floor only, using the level RNG for stability.
	var tries := 0
	var placed := 0
	while placed < 9 and tries < 220:
		tries += 1
		var cx := rng.randi_range(1, int(data.width) - 2)
		var cy := rng.randi_range(1, int(data.height) - 2)
		var p := _cell_center(cx, cy)
		if _solid(p) or in_shadow(p):
			continue
		var too_close := false
		for d in floor_details:
			if d.pos.distance_to(p) < 150:
				too_close = true
				break
		if too_close:
			continue
		if placed % 3 == 0:
			floor_details.append({"kind": "drain", "pos": p, "rot": 0.0})
		else:
			floor_details.append({"kind": "arrow", "pos": p, "rot": float(rng.randi_range(0, 3)) * PI / 2.0})
		placed += 1

func _gallery_is_corridor(point: Vector2) -> bool:
	# Short cross-axis and a longer open axis identify real walkable passages,
	# not just prop edges. Grid cells and collision stay completely unchanged.
	var cell := _to_cell(point)
	if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell): return false
	var spans := [1, 1]
	for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		for step in range(1, 13):
			var at: Vector2i = cell + d * step
			if not grid.is_in_boundsv(at) or grid.is_point_solid(at): break
			spans[0 if d.x != 0 else 1] += 1
	return mini(spans[0], spans[1]) <= 10 and maxi(spans[0], spans[1]) >= 5

func _gallery_clear_of_props(patch: Rect2) -> bool:
	# An open gallery must not touch a prop; prop-side patches use the exact
	# shared edge below. Do not add an artificial margin around prop artwork.
	for prop: Rect2 in crate_rects:
		if patch.intersects(prop, true): return false
	return true

func _has_free_gallery() -> bool:
	for group in grass_groups:
		if _gallery_clear_of_props(group.bounds): return true
	return false

func _grass_has_narrow_prop_gap(patch: Rect2) -> bool:
	# A patch may touch a prop, or be clearly separate from it. Reject short
	# gaps in every direction, including diagonal/corner-to-corner gaps that a
	# projected-edge-only test misses. Point-only corner contact is also not
	# a real flush edge and cannot be bridged to transparent artwork reliably.
	var near_gap_limit := GRASS_TILE * 2.0 - 0.01
	for prop: Rect2 in crate_rects:
		var gap_x := maxf(maxf(prop.position.x - patch.end.x, patch.position.x - prop.end.x), 0.0)
		var gap_y := maxf(maxf(prop.position.y - patch.end.y, patch.position.y - prop.end.y), 0.0)
		var distance_sq := gap_x * gap_x + gap_y * gap_y
		if distance_sq > 0.0001 and distance_sq < near_gap_limit * near_gap_limit: return true
		var overlap_x := minf(patch.end.x, prop.end.x) - maxf(patch.position.x, prop.position.x)
		var overlap_y := minf(patch.end.y, prop.end.y) - maxf(patch.position.y, prop.position.y)
		if distance_sq <= 0.0001 and overlap_x <= 0.01 and overlap_y <= 0.01: return true
	return false

func _try_gallery_grass(position: Vector2, shape: Vector2i, player_region: int, bounds: Rect2, require_free: bool = false, prop_index: int = -1, rotated: bool = false) -> bool:
	if not GRASS_SHAPES.has(shape): return false
	# Enforce the per-level limit even if a future caller tries a third size.
	var used_shapes: Array[Vector2i] = []
	for group: Dictionary in grass_groups:
		var current := Vector2i(group.shape)
		if not used_shapes.has(current): used_shapes.append(current)
	if used_shapes.size() >= 2 and not used_shapes.has(shape): return false
	var unit_shape := Vector2i(shape.y, shape.x) if rotated else shape
	var patch := Rect2(position, Vector2(unit_shape) * GRASS_UNIT)
	if not bounds.encloses(patch) or patch.grow(24.0).has_point(player_pos): return false
	if require_free and not _gallery_clear_of_props(patch): return false
	if _grass_has_narrow_prop_gap(patch): return false
	# Never cover a wall or move a blocker. Props may sit over the grass: the
	# floor layer continues underneath them and the canopy is clipped around
	# their real artwork. This prevents bare strips along adjacent prop edges.
	for cover: Rect2 in wall_rects:
		if patch.intersects(cover, false): return false
	var covered_area := 0.0
	for prop: Rect2 in crate_rects:
		var hit := patch.intersection(prop)
		covered_area += hit.size.x * hit.size.y
		if hit.has_area():
			# Do not allow a prop to cut one patch into smaller separate
			# visible pieces, even though the full patch continues below it.
			var cuts_across_x := hit.position.x <= patch.position.x + 0.01 and hit.end.x >= patch.end.x - 0.01 and hit.position.y > patch.position.y + 0.01 and hit.end.y < patch.end.y - 0.01
			var cuts_across_y := hit.position.y <= patch.position.y + 0.01 and hit.end.y >= patch.end.y - 0.01 and hit.position.x > patch.position.x + 0.01 and hit.end.x < patch.end.x - 0.01
			if cuts_across_x or cuts_across_y: return false
	# Keep at least three quarters of every complete patch visible. Otherwise
	# an obscured 1x3 unit patch could look like the removed 1x1 patch.
	if covered_area > patch.size.x * patch.size.y * 0.25 + 0.01: return false
	for group in grass_groups:
		if patch.grow(16.0).intersects(group.bounds, true): return false
	var tiles: Array[Rect2] = []
	var cells: Array[Vector2i] = []
	for y in range(unit_shape.y * 2):
		for x in range(unit_shape.x * 2):
			var tile := Rect2(position + Vector2(x,y) * GRASS_TILE, Vector2.ONE * GRASS_TILE)
			var cell := _to_cell(tile.get_center())
			if int(region_by_cell.get(cell,-2)) != player_region:
				# A full tile can continue beneath a prop, but no inaccessible
				# uncovered floor may be included in the patch.
				var under_prop := false
				for prop: Rect2 in crate_rects:
					if prop.has_point(tile.get_center()):
						under_prop = true
						break
				if not under_prop: return false
			tiles.append(tile); cells.append(cell)
	# Require an approach on the real enlarged guard grid and a reachable
	# interior tile. This preserves search behavior even for free-standing grass.
	var chosen_side := -1
	var long_side := -1
	for side in range(4):
		var dir: Vector2 = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT][side]
		for fraction in [0.25, 0.5, 0.75]:
			var edge := patch.get_center()
			match side:
				0: edge = Vector2(lerpf(patch.position.x,patch.end.x,fraction),patch.end.y)
				1: edge = Vector2(lerpf(patch.position.x,patch.end.x,fraction),patch.position.y)
				2: edge = Vector2(patch.end.x,lerpf(patch.position.y,patch.end.y,fraction))
				3: edge = Vector2(patch.position.x,lerpf(patch.position.y,patch.end.y,fraction))
			var outside := edge - dir * 18.0
			var inside := edge + dir * 5.0
			if _guard_solid(outside) or _guard_solid(inside): continue
			var rid := int(guard_region_by_cell.get(_to_cell(outside),-1))
			if rid < 0: continue
			var reachable := false
			for tile: Rect2 in tiles:
				var center := tile.get_center()
				if int(guard_region_by_cell.get(_to_cell(center),-2)) == rid and not _guard_solid(center) and (center-inside).dot(dir) >= -2.0:
					reachable = true; break
			if not reachable: continue
			if chosen_side < 0: chosen_side = side
			if is_equal_approx(fraction,0.5):
				var far := edge - dir * 85.0
				var c := _to_cell(far)
				if guard_grid.is_in_boundsv(c) and not guard_grid.is_point_solid(c) and not _guard_solid(far) and _guard_line_clear(far,inside):
					long_side = side
	if chosen_side < 0: return false
	grass_rects.append_array(tiles)
	grass_groups.append({"layout":"%s-%dx%d" % ["prop" if prop_index >= 0 else "gallery", shape.x,shape.y], "tiles":tiles, "cells":cells,
		"bounds":patch, "shape":shape, "rotated":rotated, "prop_index":prop_index, "side":long_side if long_side >= 0 else chosen_side, "gallery":prop_index < 0})
	return true

func _try_prop_grass(shape: Vector2i, prop_order: Array[int], region: int, bounds: Rect2) -> bool:
	# Search the whole edge, not only its centre. A narrow patch may rotate to
	# fit a corridor, but every patch still touches a real prop with no spacer.
	for rotated: bool in [false, true]:
		if rotated and shape.x == shape.y: continue
		var units := Vector2i(shape.y, shape.x) if rotated else shape
		var size := Vector2(units) * GRASS_UNIT
		for prop_index in prop_order:
			var prop: Rect2 = crate_rects[prop_index]
			for offset in range(4):
				var side := (offset + int(data.id) + prop_index) % 4
				var vertical := side >= 2
				var edge_start := prop.position.y if vertical else prop.position.x
				var edge_end := prop.end.y if vertical else prop.end.x
				var span := size.y if vertical else size.x
				var positions: Array[float] = [(edge_start + edge_end - span) * 0.5]
				var along := edge_start - span + GRASS_TILE * 0.5
				while along <= edge_end - GRASS_TILE * 0.5:
					positions.append(along)
					along += GRASS_TILE * 0.5
				for at in positions:
					var position := Vector2.ZERO
					match side:
						0: position = Vector2(at, prop.end.y)
						1: position = Vector2(at, prop.position.y - size.y)
						2: position = Vector2(prop.end.x, at)
						_: position = Vector2(prop.position.x - size.x, at)
					if _try_gallery_grass(position, shape, region, bounds, false, prop_index, rotated):
						return true
	return false

func _try_open_grass(shape: Vector2i, anchors: Array, region: int, bounds: Rect2) -> bool:
	# Keep intentional open-floor patches distinct from prop-edge patches.
	# Bound the search so a crowded map does not stall a mobile level load;
	# if no sampled safe location fits, the caller uses another prop edge.
	var limit := mini(anchors.size(), 180)
	for index in range(limit):
		var anchor := Vector2(anchors[index])
		for shift: Vector2 in [Vector2(0.5,0.5), Vector2(0.0,0.0)]:
			var start: Vector2 = ORIGIN + (anchor + shift) * GRASS_TILE
			if _try_gallery_grass(start, shape, region, bounds, true, -1, false): return true
			if shape.x != shape.y and _try_gallery_grass(start, shape, region, bounds, true, -1, true): return true
	return false

func _build_grass() -> void:
	grass_rects.clear()
	grass_groups.clear()
	var bounds := Rect2(ORIGIN, Vector2(float(data.width),float(data.height)) * CELL)
	var region := int(region_by_cell.get(_to_cell(player_pos),-1))
	if region < 0 or region >= walkable_regions.size(): return
	var desired := 3 if int(data.id) == 8 else 2 + (int(data.id) % 2)
	if not is_bonus_level and int(data.id) <= 5: desired = 2
	var local_rng := RandomNumberGenerator.new()
	local_rng.seed = 782031 + int(data.id) * 1871
	var prop_order: Array[int] = []
	for i in range(crate_rects.size()): prop_order.append(i)
	for i in range(prop_order.size() - 1, 0, -1):
		var j := local_rng.randi_range(0, i)
		var temp := prop_order[i]; prop_order[i] = prop_order[j]; prop_order[j] = temp
	var open_order: Array = walkable_regions[region].duplicate()
	for i in range(open_order.size() - 1, 0, -1):
		var j := local_rng.randi_range(0, i)
		var temp = open_order[i]; open_order[i] = open_order[j]; open_order[j] = temp

	# Start with an attached patch, then prefer a truly open-floor patch when
	# one of the sampled whole-unit locations fits. Keep the existing safe
	# prop-edge fallback on tighter maps and never use more than two sizes.
	for slot in range(desired):
		var choices: Array[Vector2i] = []
		if slot == 0:
			choices = [Vector2i(4,4), Vector2i(2,3), Vector2i(1,3)]
		else:
			var used: Array[Vector2i] = []
			for group: Dictionary in grass_groups:
				var shape := Vector2i(group.shape)
				if not used.has(shape): used.append(shape)
			if used.size() == 2:
				choices = used.duplicate()
				choices.reverse()
			elif used.has(Vector2i(4,4)):
				choices = [Vector2i(2,3), Vector2i(1,3), Vector2i(4,4)]
			elif used.has(Vector2i(2,3)):
				choices = [Vector2i(1,3), Vector2i(2,3)]
			else:
				choices = [Vector2i(2,3), Vector2i(1,3)]
		var placed := false
		if slot == 1:
			# The narrow size is likeliest to fit an open corridor. Limiting
			# this optional search also keeps dense-map load times reasonable.
			var open_shape := Vector2i(1,3)
			if choices.has(open_shape):
				placed = _try_open_grass(open_shape, open_order, region, bounds)
		if not placed:
			for shape in choices:
				if _try_prop_grass(shape, prop_order, region, bounds):
					placed = true
					break
		if not placed: break

func _grass_probe_for_guard(g: Dictionary, point: Vector2, direction: Vector2) -> Vector2:
	# Search a reachable tile inside the entered patch. Guards remember the
	# observed entry, not the hidden player's live location or future movement.
	var region := int(guard_region_by_cell.get(_to_cell(g.pos), -1))
	if region < 0:
		return Vector2(INF, INF)
	var best := Vector2(INF, INF)
	var best_score := INF
	for group in grass_groups:
		if not (group.bounds as Rect2).grow(0.1).has_point(point):
			continue
		for tile: Rect2 in group.tiles:
			var candidate := tile.get_center()
			var cell := _to_cell(candidate)
			if int(guard_region_by_cell.get(cell, -2)) != region or _guard_solid(candidate):
				continue
			var along := (candidate - point).dot(direction)
			if along < -2.0:
				continue
			# Reach a real interior tile without clairvoyantly following the player.
			var score := candidate.distance_squared_to(point + direction * GRASS_TILE * 1.4)
			if score < best_score:
				best = candidate
				best_score = score
	return best

func in_grass(p: Vector2) -> bool:
	# Adjacent complete tiles have no artificial stealth gaps at their seams.
	for tile in grass_rects:
		if tile.has_point(p):
			return true
	return false

func in_shadow(p: Vector2) -> bool:
	for r in shadow_rects:
		if r.has_point(p):
			return true
	return false

func _place_level_key() -> void:
	key_on_floor = false
	key_magnet_active = false
	if is_bonus_level:
		return
	var number := int(data.id)
	if not GameState.key_available(number):
		return
	var region_id := int(region_by_cell.get(_to_cell(player_pos), -1))
	if region_id < 0:
		return
	var cells: Array = walkable_regions[region_id].duplicate()
	var key_rng := RandomNumberGenerator.new()
	key_rng.seed = 640500 + number * 139
	# Shuffle deterministically without affecting combat/patrol RNG.
	for i in range(cells.size() - 1, 0, -1):
		var j := key_rng.randi_range(0, i)
		var temp: Variant = cells[i]
		cells[i] = cells[j]
		cells[j] = temp
	for cell in cells:
		var p: Vector2 = _cell_center(cell.x, cell.y)
		if _guard_solid(p) or p.distance_to(player_pos) < 260.0:
			continue
		var close := false
		for guard in guards:
			if p.distance_to(guard.pos) < 150.0:
				close = true
				break
		if not close:
			key_position = p
			key_on_floor = true
			return

func _guide_to_key() -> void:
	# The larger warehouse can put a key outside the camera. This optional
	# button highlights the real walkable path; players can still skip the key.
	if not key_on_floor or finished or overlay != null or locker_ui != null:
		return
	dragging = false
	hunt_target = -1
	_path_to(key_position)

func _magnetize_key(delta: float) -> void:
	if not key_on_floor:
		return
	var distance := player_pos.distance_to(key_position)
	if distance <= KEY_MAGNET_RADIUS and _los(key_position, player_pos):
		key_magnet_active = true
	if key_magnet_active and _los(key_position, player_pos):
		key_position = key_position.move_toward(player_pos, maxf(0.0, delta) * KEY_MAGNET_SPEED)
	_collect_key_if_close()

func _collect_key_if_close() -> void:
	if not key_on_floor or player_pos.distance_to(key_position) > 28.0:
		return
	if GameState.collect_level_key(int(data.id)):
		new_keys15 += 1
		key_on_floor = false
		key_magnet_active = false
		Sfx.play("pickkey", -3.0)
		effects.append({"pos": key_position, "t": 1.0, "max": 1.0, "kind": "keytext"})
		_refresh_wallet()
		# The third key queues a persistent board; it never interrupts a level.

func _on_ad_key_locker_ready() -> void:
	call_deferred("_show_locker")

func _on_ads_changed() -> void:
	# A victory's locker appears only AFTER the saved collection animation.
	if _outcome_locker_pending15:
		if Ads.can_present_ad_key_locker(): call_deferred("_show_locker")
		return
	if is_instance_valid(overlay) and overlay.name in ["VictoryScreen", "DefeatScreen"]: return
	# Also recover a saved ready board if an ad closed during a scene change.
	if GameState.locker_ready() and Ads.can_present_ad_key_locker():
		call_deferred("_show_locker")

func _show_locker() -> void:
	if GameState.locker_deferred16: return
	if not GameState.locker_ready() or not Ads.can_present_ad_key_locker() or is_instance_valid(locker_ui) or hud == null:
		return
	if is_instance_valid(overlay) and overlay.name in ["VictoryScreen", "DefeatScreen"] and not _outcome_locker_pending15: return
	_clear_peak_gesture()
	_set_footsteps_active(false)
	dragging = false
	player_path.clear()
	locker_ui = LockerRewards.new()
	# Result cash-flight effects use z=100; the interactive locker must stay
	# above every result animation as soon as the saved win opens it.
	locker_ui.z_index = 101
	hud.add_child(locker_ui)
	locker_ui.completed.connect(_locker_finished)
	locker_ui.postponed.connect(_locker_postponed16)

func _locker_postponed16() -> void:
	locker_ui = null
	_refresh_wallet()
	if _outcome_locker_pending15: _return_home15()

func _locker_finished() -> void:
	locker_ui = null
	_refresh_wallet()
	if _outcome_locker_pending15:
		if GameState.locker_ready(): call_deferred("_show_locker")
		else: _return_home15()
		return
	if is_instance_valid(overlay) and overlay.name == "VictoryScreen":
		overlay.update_wallet_totals(GameState.cash, GameState.gems)
	if GameState.locker_ready(): call_deferred("_show_locker")

func _player_max_health() -> float:
	# Apply the pictured bonus on top of the untouched existing saved stats.
	return GameState.max_health() * FiveLookSelection.health_multiplier(active_look)

func _player_speed() -> float:
	return GameState.player_speed() * FiveLookSelection.speed_multiplier(active_look) * (0.68 if shock_slow_left > 0.0 else 1.0)

func _install_gates(number: int) -> void:
	# Optional door only in a narrow throat with opposing solid jambs.
	if number % 3 != 0 or int(data.source_door_count) == 0: return
	var cells: Array = walkable_regions[region_by_cell[_to_cell(player_pos)]]
	for n in cells.size():
		var cell: Vector2i = cells[(number*37+n)%cells.size()]
		var pos := _cell_center(cell.x,cell.y)
		if pos.distance_to(player_pos)<260 or in_grass(pos) or pos.distance_to(key_position)<100: continue
		for axis in [Vector2.DOWN,Vector2.RIGHT]:
			var side: Vector2 = axis.orthogonal()
			var a := _raycast_distance(pos,side,110)
			var b := _raycast_distance(pos,-side,110)
			if a+b < 54 or a+b > 121 or a >= 110 or b >= 110: continue
			var mid := pos + side*(a-b)*0.5
			if not _los(mid-axis*68,mid+axis*68) or in_grass(mid): continue
			var fits := true
			for signum in [-1.0,1.0]:
				var edge: Vector2 = mid + side*signum*(a+b)*0.5
				for offset in [-13.0,13.0]:
					if not _solid(edge+side*signum*6+axis*offset) or _solid(edge-side*signum*6+axis*offset): fits = false
			if not fits: continue
			var gate := Gate.new()
			gate.install(self,mid,axis,int(number/3)%4)
			gate.span = (a+b)*0.5+4
			gates.append(gate)
			return

func _gate_blocks(a: Vector2,b: Vector2) -> bool:
	for gate in gates:
		if gate.blocks(a,b): return true
	return false

func _build_player() -> void:
	var appearance := FiveLookSelection.read_selection()
	active_look = FiveLookSelection.playable(appearance.look)
	player_rig = FiveLookPlayerRig.new()
	player_rig.setup_equipped(active_look)
	player_rig.set_attack_speed(2.60)
	player_rig.set_knife(appearance.weapon)
	# Player art was smaller than the guards; enlarge only its visual rig.
	player_rig.scale = Vector2.ONE * PLAYER_SCALE
	player_rig.position = player_pos
	player_rig.rotation = player_face + PI / 2
	add_child(player_rig)

func _diamond_carrier_for_level(number: int, count: int) -> int:
	# Rare: only some levels have a carrier, and never more than one.
	# Separate seeded RNG leaves patrol/alert randomness unchanged.
	if count <= 0:
		return -1
	var loot_rng := RandomNumberGenerator.new()
	loot_rng.seed = 630000 + number * 31
	return loot_rng.randi_range(0, count - 1) if loot_rng.randf() < DIAMOND_LEVEL_CHANCE else -1

func _enemy_variant(number: int, index: int, _authored: Dictionary) -> String:
	# Do not change enemy counts or spawn positions. Old designs remain in the
	# rotation; the new specialists arrive gradually. One milestone Boss uses an
	# existing slot, and level 100 is a complete twelve-class showcase.
	if number == 100 and index < 12:
		return ["guard", "soldier", "officer", "heavy", "swat", "sniper", "medic", "engineer", "bomber", "shield", "mutant", "boss"][index]
	if index == 0:
		return "guard"
	if number >= 20 and number % 20 == 0 and index == data.guards.size() - 1:
		return "boss"
	# One specialist at most, in an existing slot, every sixth stage.
	if index == 1 and not is_bonus_level and number >= 121 and (number - 121) % 6 == 0:
		var available: Array[String] = []
		for unit: String in SPECIALIST_DEBUT:
			if number == SPECIALIST_DEBUT[unit]: return unit
			if number > SPECIALIST_DEBUT[unit]: available.append(unit)
		if not available.is_empty(): return available[int((number - 121) / 6) % available.size()]
	var pool: Array[String] = ["soldier", "officer", "heavy"]
	if number >= 4: pool.append("swat")
	if number >= 8: pool.append("sniper")
	if number >= 6: pool.append("medic")
	if number >= 10: pool.append("engineer")
	if number >= 14: pool.append("bomber")
	if number >= 18: pool.append("shield")
	if number >= 22: pool.append("mutant")
	return pool[(index - 1 + number - 1) % pool.size()]

# Distribute guards over reachable floor instead of spawning a group together.
# Preserve level geometry and guard count; the first authored guard is the seed
# and farthest-point selection spreads the remaining starts deterministically.
func _distributed_guard_starts() -> PackedVector2Array:
	var selected := PackedVector2Array()
	# Source-priority catalogs pre-adapt guard hints or fallback roster positions.
	# Honour positions only if all runtime safety checks pass; malformed or
	# older data still uses the original safe-distribution fallback.
	if bool(data.get("use_authored_guard_starts", false)):
		var authored_safe := true
		var player_region_id := int(region_by_cell.get(_to_cell(player_pos), -1))
		for raw in data.guards:
			var point := _cell_center(int(raw.get("x", 0)), int(raw.get("y", 0)))
			var cell := _to_cell(point)
			if point.distance_to(player_pos) < 280.0 or _guard_solid(point) or not guard_region_by_cell.has(cell) or int(region_by_cell.get(cell, -2)) != player_region_id:
				authored_safe = false
				break
			for prior in selected:
				if point.distance_to(prior) < 159.9:
					authored_safe = false
					break
			if not authored_safe:
				break
			selected.append(point)
		if authored_safe and selected.size() == data.guards.size():
			return selected
		selected.clear()
	var player_region := int(region_by_cell.get(_to_cell(player_pos), -1))
	for index in range(data.guards.size()):
		var authored: Dictionary = data.guards[index]
		var authored_cell := Vector2i(int(authored.x), int(authored.y))
		var area := int(guard_region_by_cell.get(authored_cell, -1))
		var authored_position := _cell_center(authored_cell.x, authored_cell.y)
		var best := authored_position
		var best_score := -INF
		if area < 0:
			selected.append(best)
			continue
		for cell in guard_walkable_regions[area]:
			if int(region_by_cell.get(cell, -2)) != player_region:
				continue
			var point := _cell_center(cell.x, cell.y)
			if point.distance_to(player_pos) < 280.0:
				continue
			var nearest := INF
			for other in selected:
				nearest = minf(nearest, point.distance_to(other))
			# Keep one known-good authored seed; then maximize nearest-neighbor
			# separation, using a small deterministic preference for its old area.
			var score := -point.distance_to(authored_position) if selected.is_empty() else nearest - point.distance_to(authored_position) * 0.02
			if score > best_score:
				best_score = score
				best = point
		selected.append(best)
	return selected

static func enemy_shot_interval(unit: String, number: int) -> float:
	var rank := float(mini(number, 100) - 1)
	var late := clampf((number - 100) / 1900.0, 0.0, 1.0)
	var difficulty := rank / 99.0 + late * 1.5
	return float(ENEMY_PROFILES[unit].interval) * (1.0 - difficulty * 0.08) / (1.30 * 1.40)

func _build_guards() -> void:
	var starts := _distributed_guard_starts()
	var diamond_carrier := _diamond_carrier_for_level(int(data.id), data.guards.size())
	var variants: Array[String] = []
	for index in range(data.guards.size()):
		variants.append(_enemy_variant(int(data.id), index, data.guards[index]))
	# Move the two long-range classes to an existing safe start, not a new
	# position. Swapping keeps every type on the level-100 showcase intact.
	for index in range(variants.size()):
		if variants[index] not in ["sniper", "boss"] or (starts[index] as Vector2).distance_to(player_pos) >= 410.0:
			continue
		var safer := -1
		for candidate in range(1, variants.size()):
			if variants[candidate] not in ["sniper", "boss"] and (starts[candidate] as Vector2).distance_to(player_pos) >= 410.0:
				safer = candidate
				break
		if safer >= 0:
			var swap := variants[index]
			variants[index] = variants[safer]
			variants[safer] = swap
		else:
			variants[index] = "officer"
	for index in range(data.guards.size()):
		var g: Dictionary = data.guards[index]
		var route := PackedVector2Array()
		for c in g.route:
			route.append(_cell_center(c[0], c[1]))
		var variant := variants[index]
		var profile: Dictionary = ENEMY_PROFILES[variant]
		var kind := "elite" if variant in ["heavy", "soldier", "swat", "bomber", "shield", "boss"] else "guard"
		# Keep authored enemy counts and the existing level scaling.
		var rank := float(mini(int(data.id), 100) - 1)
		var late := clampf((int(data.id) - 100) / 1900.0, 0.0, 1.0)
		var damage_scale := (1.0 + rank * 0.0055 + late * 0.45) * ENEMY_DAMAGE_MULTIPLIER
		var extra_armor := int(rank / 40) + int(late * 3)
		var rig := ActorRigScript.new()
		rig.setup(variant, "guard")
		rig.scale = Vector2.ONE * (0.98 if kind == "elite" else 0.92)
		# The supplied character colors replace the old monochrome tints.
		rig.modulate = Color.WHITE
		rig.position = starts[index]
		var facing := deg_to_rad(float(g.face))
		if rig.position.distance_to(player_pos) <= float(profile.vision) + PLAYER_LIGHT_RADIUS + CELL:
			facing = player_pos.angle_to_point(rig.position)
		rig.rotation = facing + PI / 2
		add_child(rig)
		# The red question mark is a world-space sibling, never rotated with the actor.
		var mark := _label(30, 5)
		mark.name = "GuardAlertMark%d" % index
		mark.text = "?"
		mark.size = Vector2(30, 36)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.add_theme_color_override("font_color", Color("ff2938"))
		mark.z_index = 101
		mark.visible = false
		add_child(mark)
		guards.append({
			"id": index, "variant": variant, "weapon": String(profile.weapon), "diamond_carrier": index == diamond_carrier, "shot_damage": float(profile.damage) * damage_scale,
			"shot_interval": enemy_shot_interval(variant, int(data.id)), "spread": float(profile.spread),
			"shots_fired": 0, "mark": mark,
			"pos": rig.position, "home_pos": rig.position, "face": facing,
			"route": route, "ri": 0, "wait": rng.randf_range(0.0, 1.2),
			"hp": int(profile.hp) + extra_armor, "max_hp": int(profile.hp) + extra_armor, "elite": kind == "elite",
			"support_left": 0.0, "med_cooldown": 1.5,
			"state": GState.PATROL, "alert": 0.0, "shoot": 0.0, "burst": 0,
			"alive": true, "path": PackedVector2Array(), "pi": 0,
			"last_seen": Vector2.ZERO, "search_t": 0.0, "rig": rig,
			"speed": float(profile.speed) * 1.68, "vision": float(profile.vision),
			"roam_target": Vector2.ZERO, "roam_valid": false,
			"blocked_t": 0.0, "avoid_side": 1.0, "avoid_time": 0.0,
			"avoid_direction": Vector2.ZERO, "walk_hold": 0.0, "sees_player": false,
			"travel_dir": Vector2.ZERO, "traffic_wait": false, "traffic_stall": 0.0,
			"alert_repath": 0.0, "chase_left": 0.0, "route_goal": Vector2(INF, INF),
			"stuck_time": 0.0, "progress_anchor": rig.position,
			"recover_left": 0.0, "recover_direction": Vector2.ZERO, "recover_count": 0, "recover_turns": 0,
			"yield_partner": -1, "yield_forward": Vector2.ZERO,
			"yield_side": Vector2.ZERO, "yield_left": 0.0,
			"light_valid": false, "light_age": 0.0, "light_pos": Vector2.ZERO,
			"light_face": 0.0, "light_segments": [],
		})
	total = guards.size()

func _sync_guard_marker(g: Dictionary) -> void:
	var mark: Label = g.mark
	mark.visible = bool(g.alive) and float(g.get("reaction_left", 0.0)) <= 0.0 and g.state in [GState.INVESTIGATE, GState.ALERT, GState.SEARCH]
	mark.position = g.pos + Vector2(-15, -62)

func _build_hud() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(hud)
	var icon := TextureRect.new()
	target_icon = icon
	icon.texture = TARGET_TEX
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.position = Vector2(28, 24)
	icon.size = Vector2(64, 64)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(icon)
	counter = _label(52, 10)
	counter.position = Vector2(100, 20)
	hud.add_child(counter)
	_update_counter()
	# Soft dark pills keep the two totals legible over bright floor and beams.
	var wallet_style := StyleBoxFlat.new()
	wallet_style.bg_color = Color(0.04, 0.07, 0.09, 0.72)
	wallet_style.set_corner_radius_all(10)
	money_panel = Panel.new()
	money_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	money_panel.visible = false  # No currency backgrounds during gameplay.
	money_panel.add_theme_stylebox_override("panel", wallet_style)
	hud.add_child(money_panel)
	gem_panel = Panel.new()
	gem_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gem_panel.visible = false
	gem_panel.add_theme_stylebox_override("panel", wallet_style)
	hud.add_child(gem_panel)
	var mi := TextureRect.new()
	money_icon = mi
	mi.texture = MONEY_TEX
	mi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mi.size = Vector2(40, 40)
	mi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mi.visible = false  # Saved balance returns on the victory screen, not the level HUD.
	hud.add_child(mi)
	money_caption = _label(19, 2)
	money_caption.text = "MONEY"
	money_caption.visible = false
	hud.add_child(money_caption)
	money_label = _label(32, 5)
	money_label.size = Vector2(120, 38)
	money_label.clip_text = true
	money_label.visible = false
	hud.add_child(money_label)
	var gi := TextureRect.new()
	gem_icon = gi
	gi.texture = GEM_TEX
	gi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gi.size = Vector2(40, 40)
	gi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gi.visible = false
	hud.add_child(gi)
	gem_caption = _label(19, 2)
	gem_caption.text = "DIAMONDS"
	gem_caption.visible = false
	hud.add_child(gem_caption)
	gem_label = _label(32, 5)
	gem_label.size = Vector2(120, 38)
	gem_label.clip_text = true
	gem_label.visible = false
	hud.add_child(gem_label)
	key_icon = TextureRect.new()
	key_icon.name = "KeyIcon"
	key_icon.texture = KEY_TEX
	key_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	key_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	key_icon.size = Vector2(40, 40)
	key_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(key_icon)
	key_label = _label(26, 4)
	key_label.name = "KeyCount"
	key_label.size = Vector2(82, 40)
	hud.add_child(key_label)
	key_guide = Button.new()
	key_guide.name = "FindKeyButton"
	# The existing key icon is the optional guide button; no FIND KEY message.
	key_guide.text = ""
	key_guide.flat = true
	key_guide.size = Vector2(40, 40)
	key_guide.focus_mode = Control.FOCUS_NONE
	key_guide.add_theme_font_override("font", FONT)
	key_guide.add_theme_font_size_override("font_size", 20)
	key_guide.add_theme_color_override("font_color", Color("ffda78"))
	key_guide.add_theme_color_override("font_outline_color", Color("181c20"))
	key_guide.add_theme_constant_override("outline_size", 3)
	key_guide.pressed.connect(_guide_to_key)
	hud.add_child(key_guide)
	_refresh_wallet()
	status_label = _label(24, 4)
	status_label.position = Vector2(30, 96)
	status_label.add_theme_color_override("font_color", Color("7CFC7C"))
	status_label.text = "HIDDEN"
	hud.add_child(status_label)
	if is_bonus_level:
		bonus_badge = _label(23, 4)
		bonus_badge.name = "BonusInvincibleBadge"
		bonus_badge.text = "BONUS %d  •  INVINCIBLE" % bonus_milestone
		bonus_badge.add_theme_color_override("font_color", Color("ffe263"))
		hud.add_child(bonus_badge)
	var pause := Button.new()
	pause_btn = pause
	pause.text = "II"
	pause.position = Vector2(636, 24)
	pause.size = Vector2(60, 60)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.11, 0.16, 0.8)
	sb.set_corner_radius_all(14)
	pause.add_theme_stylebox_override("normal", sb)
	pause.add_theme_font_size_override("font_size", 28)
	pause.pressed.connect(_pause)
	hud.add_child(pause)
	hint = _label(22, 4)
	hint.position = Vector2(0, 1230)
	hint.size = Vector2(720, 40)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(hint)
	peak_control = PeakSkillControl.new()
	peak_control.available_count = Callable(self, "peak_carried_count")
	peak_control.input_allowed = func(): return not finished and overlay == null and locker_ui == null
	peak_control.gesture_started.connect(_start_peak_gesture)
	peak_control.gesture_cancelled.connect(_peak_gesture_cancelled)
	peak_control.skill_chosen.connect(_use_peak_skill)
	hud.add_child(peak_control)
	peak_aim_help = _label(20, 3)
	peak_aim_help.name = "PeakSkillInstructions"
	peak_aim_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	peak_aim_help.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	peak_aim_help.visible = false
	hud.add_child(peak_aim_help)

func _build_player_health_bar() -> void:
	# Sibling of the rotating actor: stays horizontal and follows over their head.
	player_health_anchor = Control.new()
	player_health_anchor.name = "PlayerHealthBar"
	player_health_anchor.size = HEALTH_BAR_SIZE
	player_health_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player_health_anchor.z_index = 100
	add_child(player_health_anchor)
	player_health_bar = ProgressBar.new()
	player_health_bar.name = "Fill"
	player_health_bar.show_percentage = false
	player_health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("1b2a22")
	bg.border_color = Color("0b1611")
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("39de5a")
	fill.set_corner_radius_all(3)
	player_health_bar.add_theme_stylebox_override("background", bg)
	player_health_bar.add_theme_stylebox_override("fill", fill)
	player_health_anchor.add_child(player_health_bar)
	# Size after disabling percentage/applying theme: Godot's default font-based
	# minimum would otherwise leave the green bar 27 units tall.
	player_health_bar.size = HEALTH_BAR_SIZE
	player_health_label = _label(17, 3)
	player_health_label.name = "Value"
	# Keep the numeric health readable above the slim green fill.
	player_health_label.position = Vector2(0, -27)
	player_health_label.size = Vector2(HEALTH_BAR_SIZE.x, 27)
	player_health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	player_health_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	player_health_anchor.add_child(player_health_label)
	_update_player_health_bar()

func _update_player_health_bar() -> void:
	if player_health_anchor == null:
		return
	player_health_anchor.position = player_pos + Vector2(-HEALTH_BAR_SIZE.x * 0.5, -76)
	player_health_bar.max_value = _player_max_health()
	player_health_bar.value = clampf(player_hp, 0.0, player_health_bar.max_value)
	player_health_label.text = str(maxi(0, ceili(player_hp)))

func _label(size: int, outline: int) -> Label:
	var l := Label.new()
	var fv := FontVariation.new()
	fv.base_font = FONT
	fv.variation_embolden = 0.7
	l.add_theme_font_override("font", fv)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", outline)
	l.add_theme_color_override("font_outline_color", Color("101218"))
	l.add_theme_color_override("font_color", Color.WHITE)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _update_counter() -> void:
	counter.text = "%d/%d" % [kills, total]

func _fit_wallet_label(label: Label, value: String) -> void:
	label.text = value
	var font: Font = label.get_theme_font("font")
	var font_size := 29
	while font_size > 6 and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > label.size.x - 2.0:
		font_size -= 1
	label.add_theme_font_size_override("font_size", font_size)

func _refresh_wallet() -> void:
	if money_label:
		_fit_wallet_label(money_label, str(GameState.cash))
	if gem_label:
		_fit_wallet_label(gem_label, str(GameState.gems))
	if key_label:
		_fit_wallet_label(key_label, "%d/3" % GameState.displayed_key_count())
	if key_guide:
		key_guide.visible = key_on_floor

func _setup_footsteps() -> void:
	# A dedicated voice cannot interrupt pooled combat or interface effects.
	if not ResourceLoader.exists(FOOTSTEP_FILE):
		push_warning("Footstep recording is missing: " + FOOTSTEP_FILE)
		return
	var recording := load(FOOTSTEP_FILE) as AudioStreamMP3
	if recording == null or recording.get_length() <= 0.0:
		push_warning("Footstep recording is not a playable MP3")
		return
	recording.loop = true
	footsteps_player = AudioStreamPlayer.new()
	footsteps_player.name = "MovementFootsteps"
	footsteps_player.stream = recording
	footsteps_player.volume_db = -12.0
	add_child(footsteps_player)

func _set_footsteps_active(moved: bool) -> void:
	if not is_instance_valid(footsteps_player): return
	var audible := moved and not finished and overlay == null and locker_ui == null and _footsteps_focused and not _footsteps_suspended and GameState.sound_enabled and Sfx.enabled and not get_tree().paused
	if audible and not footsteps_player.playing:
		footsteps_player.play()
	elif not audible and footsteps_player.playing:
		footsteps_player.stop()

func _physics_process(delta: float) -> void:
	if finished or overlay != null or locker_ui != null:
		_set_footsteps_active(false)
		return
	# Micro hit-stop makes each takedown feel weighty.
	if hit_stop > 0.0:
		_set_footsteps_active(false)
		hit_stop -= delta
		_update_effects(delta)
		_update_camera(delta)
		_apply_shake(delta)
		queue_redraw()
		return
	_update_camera(delta)
	_apply_shake(delta)
	elapsed += delta
	invuln = maxf(0, invuln - delta)
	revive_shield_left15 = maxf(0.0, revive_shield_left15 - delta)
	_update_player_status(delta)
	if finished:
		_set_footsteps_active(false)
		return
	attack_cd = maxf(0, attack_cd - delta)
	repath = maxf(0, repath - delta)
	_update_peak_skills(delta)
	if finished: return
	# Continuous steering while dragging.
	if dragging and hunt_target < 0:
		drag_repath -= delta
		if drag_dirty and drag_repath <= 0.0:
			drag_repath = DRAG_REPATH_INTERVAL
			drag_dirty = false
			_path_to(drag_target)
	_update_hunt()
	var before_step := player_pos
	# Queue early taps until the runner has passed the entrance.
	if not is_instance_valid(arrival_fx) or not arrival_fx.arriving or arrival_fx.age >= 0.82 or player_pos != arrival_fx.entry:
		_move_player(delta)
	else:
		for gate in gates: gate.tick(self,delta)
	if is_instance_valid(arrival_fx):
		arrival_fx.tick(self, delta, before_step != player_pos)
		if finished: return
	_magnetize_key(delta)
	if locker_ui != null:
		return
	# Commit a passing backstab before the contact check can trigger a shot.
	if not player_path.is_empty() or hunt_target >= 0:
		_auto_attack()
		if finished: return
	_update_guards(delta)
	if is_instance_valid(arrival_fx): arrival_fx.sync_glows(self)
	if finished: return
	_auto_attack()
	if finished: return
	_update_bullets(delta)
	if finished: return
	_update_loot_particles(delta)
	_update_effects(delta)
	_update_stealth_hud()
	if total > 0 and kills >= total and not finished: _win()
	queue_redraw()

func _update_hunt() -> void:
	if hunt_target < 0 or hunt_target >= guards.size():
		return
	var g: Dictionary = guards[hunt_target]
	if not g.alive:
		hunt_target = -1
		return
	if repath <= 0:
		repath = 0.25
		_path_to(g.pos)

func _move_player(delta: float) -> void:
	for gate in gates: gate.tick(self,delta)
	var speed: float = _player_speed()
	var before := player_pos
	# Attack animation never consumes walking time.
	var time_left := maxf(0.0, delta)
	while player_path.size() > 0 and time_left > 0.000001 and speed > 0.0:
		var target: Vector2 = player_path[0]
		var d := player_pos.distance_to(target)
		if d <= 0.001:
			player_path.remove_at(0)
			continue
		var desired := (target - player_pos).angle()
		var difference := angle_difference(player_face, desired)
		var turn_time := absf(difference) / PLAYER_TURN_RATE16
		var used_turn := minf(turn_time, time_left)
		if turn_time > 0.000001:
			player_face = wrapf(player_face + signf(difference) * used_turn * PLAYER_TURN_RATE16, -PI, PI)
		time_left -= used_turn
		if used_turn + 0.000001 < turn_time: break
		player_face = desired
		var step := minf(d, speed * time_left)
		if step <= 0.000001: break
		var next := player_pos + (target - player_pos) / d * step
		# Never walk through solid cover even if a stale path is supplied.
		if not _los(player_pos, next):
			player_path.clear()
			break
		if _gate_blocks(player_pos,next): break
		player_pos = next
		time_left -= step / speed
		if d <= step + 0.001: player_path.remove_at(0)
	var displacement := player_pos - before
	var moved := displacement.length_squared() > 0.0001
	player_velocity = displacement / delta if moved and delta > 0.00001 else Vector2.ZERO
	if moved:
		_grass_boundary_events(before, player_pos)
		_update_bloody_steps(before, player_pos)
		if is_instance_valid(map_grass): map_grass.disturb(player_pos, displacement)
	player_rig.position = player_pos
	player_rig.rotation = player_face + PI / 2
	if player_health_anchor:
		player_health_anchor.position = player_pos + Vector2(-HEALTH_BAR_SIZE.x * 0.5, -76)
	player_rig.set_motion(player_velocity.length(), speed)
	_set_footsteps_active(moved)


func _grass_boundary_events(from: Vector2, to: Vector2) -> void:
	# Sample the path, so even a long frame crossing a complete patch produces
	# its enter and exit sound. Adjacent tiles count as one continuous canopy.
	var length := from.distance_to(to)
	var samples := maxi(1, ceili(length / 8.0))
	var previous := in_grass(from)
	var last := from
	for i in range(1, samples + 1):
		var point := from.lerp(to, float(i) / float(samples))
		var inside := in_grass(point)
		if inside != previous:
			if inside:
				grass_entry_serial += 1
				grass_entry_point = point
				grass_entry_direction = (to - from).normalized()
			Sfx.play("grass", -3.0)
			if is_instance_valid(map_grass):
				map_grass.disturb(point if inside else last, to - from)
		previous = inside
		last = point

func _visible_player_anchors(point: Vector2, only_region: int = -1) -> Array[Vector2i]:
	# A rectangular obstacle can clip a corner of a grid cell even when that
	# cell's centre is walkable. Connect the real position only to centres that
	# are actually visible, rather than drawing an impossible first segment.
	var nearby: Array[Vector2i] = []
	var cell := _to_cell(point)
	for radius in range(0, 4):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue
				var candidate := cell + Vector2i(dx, dy)
				if not grid.is_in_boundsv(candidate) or grid.is_point_solid(candidate):
					continue
				if only_region >= 0 and int(region_by_cell.get(candidate, -1)) != only_region:
					continue
				var centre := _cell_center(candidate.x, candidate.y)
				if _los(point, centre):
					nearby.append(candidate)
		if nearby.size() >= 3:
			break
	nearby.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return _cell_center(a.x, a.y).distance_squared_to(point) < _cell_center(b.x, b.y).distance_squared_to(point))
	if nearby.size() > 3:
		nearby.resize(3)
	return nearby

func _smooth_segment_clear(a: Vector2, b: Vector2) -> bool:
	# Do not shortcut exactly across a cover corner. Tiny floating-point drift
	# during real movement can otherwise turn a nominal tangent into a hit.
	var motion := b - a
	var distance := motion.length()
	if distance <= 0.001:
		return not _solid(a)
	var margin_rects: Array[Rect2] = []
	for rect in blocking_rects:
		var expanded: Rect2 = rect.grow(0.5)
		# Valid user endpoints may already be within the half-pixel margin.
		margin_rects.append(rect if expanded.has_point(a) or expanded.has_point(b) else expanded)
	return _raycast_distance(a, motion / distance, distance, margin_rects) >= distance - 0.001

func _simplify_player_route(points: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	var start := player_pos
	var index := 0
	while index < points.size():
		var last_visible := index
		for j in range(index + 1, points.size()):
			if not _smooth_segment_clear(start, points[j]):
				break
			last_visible = j
		var next: Vector2 = points[last_visible]
		if start.distance_squared_to(next) > 0.01:
			result.append(next)
		start = next
		index = last_visible + 1
	return result

func _player_anchor_options(point: Vector2, only_region: int = -1) -> Array[Dictionary]:
	# A valid point may be inside a narrow corner pocket with no visible grid
	# centre, even though it can escape by first walking around a cover corner.
	var options: Array[Dictionary] = []
	for cell in _visible_player_anchors(point, only_region):
		options.append({"cell": cell, "has_corner": false, "cost": point.distance_to(_cell_center(cell.x, cell.y))})
	if not options.is_empty():
		return options
	for rect in blocking_rects:
		if not rect.grow(CELL * 3.0).has_point(point):
			continue
		var r: Rect2 = rect.grow(1.25)
		for corner in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			if _solid(corner) or not _los(point, corner):
				continue
			for cell in _visible_player_anchors(corner, only_region):
				options.append({"cell": cell, "has_corner": true, "corner": corner,
					"cost": point.distance_to(corner) + corner.distance_to(_cell_center(cell.x, cell.y))})
	options.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.cost) < float(b.cost))
	if options.size() > 6:
		options.resize(6)
	return options

func _path_to(target: Vector2) -> void:
	player_path.clear()
	var map_rect := Rect2(ORIGIN, Vector2(float(data.width), float(data.height)) * CELL)
	if not map_rect.has_point(player_pos) or _solid(player_pos):
		return
	if map_rect.has_point(target) and not _solid(target):
		# Direct movement remains genuinely straight, with no grid centre detour.
		if _los(player_pos, target):
			if player_pos.distance_to(target) > 0.5:
				player_path.append(target)
			return
		if player_router == null:
			player_router = VisibilityRouter.new()
			player_router.setup(map_rect, blocking_rects)
		var candidate: PackedVector2Array = player_router.route(player_pos, target)
		var previous := player_pos
		var legal := not candidate.is_empty()
		for p in candidate:
			if not _los(previous, p):
				legal = false
				break
			previous = p
		if legal and previous.distance_to(target) < 0.1:
			player_path = _rounded_path(candidate)
			return
	# Cover taps or truly unreachable islands keep the established safe snap-to-
	# reachable-floor behavior; the grid is a fallback, never the primary route.
	_path_to_grid(target)

func _path_to_grid(target: Vector2) -> void:
	player_path.clear()
	var map_rect := Rect2(ORIGIN, Vector2(float(data.width), float(data.height)) * CELL)
	var target_is_floor := map_rect.has_point(target) and not _solid(target)
	if _solid(player_pos):
		return
	if target_is_floor and _los(player_pos, target):
		if player_pos.distance_to(target) > 0.5:
			player_path.append(target)
		return
	var starts := _player_anchor_options(player_pos)
	var best_route := PackedVector2Array()
	var best_distance := INF
	var region_ends := {}
	for start in starts:
		var first: Vector2i = start.cell
		var rid := int(region_by_cell.get(first, -1))
		if rid < 0:
			continue
		if not region_ends.has(rid):
			var ends: Array[Dictionary] = []
			if target_is_floor:
				ends = _player_anchor_options(target, rid)
			if ends.is_empty():
				# A tap on cover/outside/island ends at the nearest reachable
				# grid point, not at a fictional point behind the obstacle.
				var nearest := INF
				var nearest_cell := first
				for c in walkable_regions[rid]:
					var dist: float = _cell_center(c.x, c.y).distance_squared_to(target)
					if dist < nearest:
						nearest = dist
						nearest_cell = c
				ends.append({"cell": nearest_cell, "has_corner": false})
			region_ends[rid] = ends
		for end in region_ends[rid]:
			var last: Vector2i = end.cell
			var cells_route: PackedVector2Array = grid.get_point_path(first, last)
			if cells_route.is_empty():
				continue
			var route := PackedVector2Array()
			if bool(start.has_corner):
				route.append(start.corner)
			route.append_array(cells_route)
			var previous := player_pos
			var cost := 0.0
			var legal := true
			for waypoint in route:
				if not _los(previous, waypoint):
					legal = false
					break
				cost += previous.distance_to(waypoint)
				previous = waypoint
			if not legal:
				continue
			if target_is_floor and bool(end.has_corner) and _los(previous, end.corner):
				route.append(end.corner)
				cost += previous.distance_to(end.corner)
				previous = end.corner
			if target_is_floor and _los(previous, target):
				cost += previous.distance_to(target)
				route.append(target)
			else:
				# Prefer approaching a blocked tap as closely as possible.
				cost += previous.distance_to(target) * 4.0
			if cost < best_distance:
				best_distance = cost
				best_route = route
	player_path = _rounded_path(_simplify_player_route(best_route))

# Round once when planning. Movement and the highlighted path use identical
# samples. Reduce the bend until every segment clears the actual obstacles.
func _rounded_path(path: PackedVector2Array) -> PackedVector2Array:
	if path.size() < 2: return path
	var out := PackedVector2Array()
	var prev := player_pos
	for i in range(path.size() - 1):
		var corner := path[i]
		var after := path[i + 1]
		var cut := minf(76.0, 0.48 * minf(prev.distance_to(corner), after.distance_to(corner)))
		var accepted := false
		while cut >= 1.5:
			var a := corner.move_toward(prev, cut)
			var b := corner.move_toward(after, cut)
			# Bias the controls outwards on a tight corner so the
			# curve passes through the safe waypoint rather than inside it.
			var first := corner + (corner - a) / 3.0
			var last := corner + (corner - b) / 3.0
			var curve := PackedVector2Array([a])
			var steps := clampi(ceili(cut / 3.0), 8, 26)
			for j in range(1, steps + 1):
				var t := float(j) / float(steps)
				var q := a.bezier_interpolate(first, last, b, t)
				if not _los(curve[-1], q): break
				curve.append(q)
			if curve.size() == steps + 1:
				out.append_array(curve)
				accepted = true
				break
			cut *= 0.5
		if not accepted: out.append(corner)
		prev = corner
	out.append(path[-1])
	return out

func _route_visual_points() -> PackedVector2Array:
	# This is the actual remaining AStar route, not a straight-line guess.
	var points := PackedVector2Array()
	if player_path.is_empty():
		return points
	points.append(player_pos)
	for waypoint in player_path:
		if points[points.size() - 1].distance_squared_to(waypoint) > 0.01:
			points.append(waypoint)
	return points if points.size() > 1 else PackedVector2Array()

func _route_arrow_points(route := PackedVector2Array()) -> PackedVector2Array:
	if route.is_empty(): route = _route_visual_points()
	if route.size() < 2:
		return PackedVector2Array()
	var tip: Vector2 = route[route.size() - 1]
	# Find a point a fixed distance back ALONG the real route, rather than
	# scaling to the final tiny AStar fragment. Tiny end fragments used to make
	# the arrow flash, shrink and rotate erratically while the player walked.
	var remaining := 14.0
	var anchor := tip
	var length := 0.0
	for i in range(route.size() - 1, 0, -1):
		var end: Vector2 = route[i]
		var start: Vector2 = route[i - 1]
		var segment := end.distance_to(start)
		if segment <= 0.001:
			continue
		var used := minf(segment, remaining)
		anchor = end.lerp(start, used / segment)
		length += used
		remaining -= used
		if remaining <= 0.001:
			break
	var direction := (tip - anchor).normalized()
	if direction.length_squared() < 0.001 or length < 2.0:
		return PackedVector2Array()
	var size := minf(12.0, length * 0.80)
	var side := Vector2(-direction.y, direction.x) * size * 0.48
	var base := tip - direction * size
	return PackedVector2Array([tip, base + side, base - side])

func _draw_route() -> void:
	var points := _route_visual_points()
	if points.size() < 2:
		return
	draw_polyline(points, Color(0.34, 0.10, 0.00, 0.80), 7.0, true)
	draw_polyline(points, Color(1.0, 0.65, 0.08, 0.97), 3.2, true)
	# A small arrowhead belongs to the actual path endpoint, not a tap pulse.
	var arrow := _route_arrow_points(points)
	if arrow.size() == 3:
		draw_colored_polygon(arrow, Color(1.0, 0.67, 0.08, 0.98))

func _behind_guard(g: Dictionary) -> bool:
	var to_player: Vector2 = player_pos - g.pos
	return Vector2.from_angle(g.face).dot(to_player.normalized()) < -0.25

func _rear_target16(g: Dictionary) -> bool:
	return rear_strike16 and attack_target16 >= 0 and attack_target16 < guards.size() and is_same(guards[attack_target16], g)

func _cancel_melee16() -> void:
	rear_strike16 = false
	attack_target16 = -1
	attack_started16 = false
	attack_elapsed16 = 0.0

# Attack only an actual obstruction ahead. Preserve the destination (including
# a farther tapped guard) so the run continues when the swing finishes.
func _weapon_reach() -> float:
	return GameState.attack_range() * (1.5 if player_rig.current_weapon == "stingray" else 1.0)

func _route_intercept() -> int:
	if player_path.is_empty(): return -1
	var nearest := _weapon_reach()
	var picked := -1
	var start := player_pos
	var walked := 0.0
	for waypoint in player_path:
		var length := start.distance_to(waypoint)
		if length < 0.001: continue
		var axis := (waypoint - start) / length
		for i in guards.size():
			var g: Dictionary = guards[i]
			if not g.alive: continue
			var offset: Vector2 = g.pos - start
			var along := offset.dot(axis)
			if along <= 0.0 or along > length or walked + along >= nearest: continue
			if absf(offset.cross(axis)) > GUARD_TOUCH_RADIUS * absf(g.rig.scale.x): continue
			if player_pos.distance_to(g.pos) >= _weapon_reach() or not _los(player_pos,g.pos): continue
			nearest = walked + along
			picked = i
		walked += length
		if walked >= nearest: break
		start = waypoint
	return picked

# Speed, tracer colour, length and calibre per loadout.
const AMMO := {
	"breacher":[535,"ffb43e",11,5], "tracker":[765,"52ffdb",35,2], "sentry":[870,"cd82ff",42,4],
	"guard":[660,"ffda54",15,3], "soldier":[735,"ff8032",22,4], "officer":[810,"d5e7ff",12,2],
	"heavy":[620,"ff5328",28,5], "swat":[700,"ffd3a6",8,3], "sniper":[660,"ff97be",46,2],
	"medic":[555,"8bff90",18,3], "engineer":[590,"51edff",29,3], "bomber":[430,"ff9932",13,6],
	"shield":[605,"65acff",14,4], "mutant":[485,"bbff34",20,5], "boss":[520,"fc4582",26,7]
}

func _auto_attack() -> void:
	if finished:
		return
	var best := _route_intercept()
	if best < 0: best = hunt_target
	if best < 0 or best >= guards.size(): return
	var target: Dictionary = guards[best]
	if not target.alive or player_pos.distance_to(target.pos) >= _weapon_reach(): return
	if not _los(player_pos, target.pos) or _gate_blocks(player_pos,target.pos): return
	var index := best
	var g := target
	var from_behind := _behind_guard(g)
	player_rig.play_anim("attack", true)
	var unaware: bool = g.state != GState.ALERT
	strike_point = g.pos
	strike_angle = (strike_point - player_pos).angle()
	strike_silent = from_behind and unaware
	strike_flash = 0.09
	Sfx.play("stab")
	if strike_silent: Sfx.play("stealth_hit", -9.0)
	GameState.vibrate(18)
	if from_behind and unaware: backstabs += 1
	g.hp = 0
	_kill_guard(index, from_behind and unaware)

	if player_rig.current_weapon == "orbit_disc" and not finished:
		var second := -1
		var radius := 64.0
		for i in guards.size():
			if not guards[i].alive: continue
			var gap := strike_point.distance_to(guards[i].pos)
			if gap < radius and _los(strike_point, guards[i].pos) and _los(player_pos, guards[i].pos):
				second = i
				radius = gap
		if second >= 0:
			guards[second].hp = 0
			_kill_guard(second)

func _advance_melee16(_delta: float) -> void:
	# Legacy callers can advance time without applying a second hit.
	pass

func _kill_guard(index: int, silent := false) -> void:
	var g: Dictionary = guards[index]
	if not g.alive:
		return
	g.alive = false
	g.state = GState.DEAD
	_sync_guard_marker(g)
	g.rig.die()
	g.rig.visible = false  # No corpse, poof, kill ring or kill-only animation.
	kills += 1
	_update_counter()
	_add_blood_splatter(g.pos)
	# Saved credit is awarded once; visible icons/text are cosmetic only.
	var money := MONEY_HEAVY if g.elite else MONEY_STANDARD
	if silent:
		money += MONEY_SILENT_BONUS
	var diamonds := 1 if bool(g.get("diamond_carrier", false)) else 0
	money_collected += money
	gems_collected += diamonds
	if is_bonus_level:
		money *= 2
		money_collected += money / 2
	GameState.add_combat_loot(money, diamonds)
	_spawn_loot_effect(g.pos, money, diamonds)
	_refresh_wallet()
	# Any takedown, including a backstab, alerts nearby reachable guards.
	var area := int(guard_region_by_cell.get(_to_cell(g.pos), -1))
	for other in guards:
		if not other.alive or other.pos.distance_to(g.pos) > KILL_ALERT_RADIUS:
			continue
		if area < 0 or int(guard_region_by_cell.get(_to_cell(other.pos), -2)) != area:
			continue
		_alert_guard(other, player_pos)
		was_alerted = true
	if hunt_target == index:
		hunt_target = -1
	# Journal the clear immediately, before the visible transition begins.
	if total > 0 and kills >= total and not finished: _win()

func _loot_region(money: int, diamonds: int) -> Rect2:
	# Envelope includes the full rising text, its icon, outline, all particle
	# movement and bob. No part of a world effect leaves this rectangle.
	var money_text := "+%d" % money
	var gem_text := "+%d" % diamonds
	var money_width := float(money_text.length() * CASH_FLOAT_TEXT_SIZE)
	var gem_width := float(gem_text.length() * 27)
	if fx_font != null:
		money_width = fx_font.get_string_size(money_text, HORIZONTAL_ALIGNMENT_LEFT, -1, CASH_FLOAT_TEXT_SIZE).x
		gem_width = fx_font.get_string_size(gem_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
	var half_width := maxf(76.0, (money_width + CASH_FLOAT_ICON_SIZE + 4.0) * 0.5 + 9.0)
	if diamonds > 0: half_width = maxf(half_width, 20.0 + (gem_width + 30.0) * 0.5 + 9.0)
	return Rect2(Vector2(-half_width, -126.0), Vector2(half_width * 2.0, 168.0))

func _loot_area_clear(area: Rect2) -> bool:
	if not is_inside_tree() or data.is_empty() or cam_scale <= 0.0:
		return false
	var safe := ScreenUtil.safe_rect(get_viewport())
	# Stay below the resource row and inside the current visible world.
	var top_inset := minf(safe.size.y * 0.25, 92.0 * _wallet_scale)
	safe.position.y += top_inset
	safe.size.y -= top_inset
	var visible_world := Rect2((safe.position - position) / cam_scale, safe.size / cam_scale)
	var map_area := Rect2(ORIGIN, Vector2(float(data.width), float(data.height)) * CELL)
	if not visible_world.encloses(area) or not map_area.encloses(area): return false
	for blocker: Rect2 in blocking_rects:
		if blocker.intersects(area, true): return false
	return true

func _find_loot_anchor(point: Vector2, relative: Rect2) -> Dictionary:
	var bounds := Rect2(point + relative.position, relative.size)
	if _loot_area_clear(bounds): return {"anchor": point, "bounds": bounds}
	# Prefer the nearest open floor. If the full label cannot fit, the old
	# particles still play and are clipped only where props would cover them.
	for ring in range(1, 17):
		var distance := float(ring) * 24.0
		for step in range(16):
			var candidate := point + Vector2.from_angle(float(step) * TAU / 16.0) * distance
			bounds = Rect2(candidate + relative.position, relative.size)
			if _loot_area_clear(bounds): return {"anchor": candidate, "bounds": bounds}
	return {}

func _loot_text_region(kind: String, amount: int) -> Rect2:
	# Bound the original rising text, outline and icon for its entire lifetime.
	var diamond := kind == "diamond"
	var fs := 27 if diamond else CASH_FLOAT_TEXT_SIZE
	var icon_size := 26.0 if diamond else CASH_FLOAT_ICON_SIZE
	var text := "+%d" % amount
	var text_width := float(text.length() * fs)
	var ascent := float(fs)
	var descent := 8.0
	if fx_font != null:
		text_width = fx_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		ascent = fx_font.get_ascent(fs)
		descent = fx_font.get_descent(fs)
	var offset := Vector2(20, -46) if diamond else Vector2(0, -24)
	var width := text_width + icon_size + 4.0 + 14.0
	var top := -38.0 - maxf(ascent, icon_size - 3.0) - 7.0
	var bottom := maxf(descent, 3.0) + 7.0
	return Rect2(offset + Vector2(-width * 0.5, top), Vector2(width, bottom - top))

func _loot_visible_pieces(area: Rect2) -> Array[Rect2]:
	# Clip just the parts of the original sprites that would cover solid props.
	# The particles still originate and move exactly as before, with no HUD chip.
	var pieces: Array[Rect2] = [area]
	for blocker: Rect2 in blocking_rects:
		var next: Array[Rect2] = []
		for piece: Rect2 in pieces:
			var cut := piece.intersection(blocker)
			if not cut.has_area():
				next.append(piece)
				continue
			if cut.position.y > piece.position.y:
				next.append(Rect2(piece.position, Vector2(piece.size.x, cut.position.y - piece.position.y)))
			if cut.end.y < piece.end.y:
				next.append(Rect2(Vector2(piece.position.x, cut.end.y), Vector2(piece.size.x, piece.end.y - cut.end.y)))
			if cut.position.x > piece.position.x:
				next.append(Rect2(Vector2(piece.position.x, cut.position.y), Vector2(cut.position.x - piece.position.x, cut.size.y)))
			if cut.end.x < piece.end.x:
				next.append(Rect2(Vector2(cut.end.x, cut.position.y), Vector2(piece.end.x - cut.end.x, cut.size.y)))
		pieces = next
		if pieces.is_empty(): break
	return pieces

func _draw_loot_on_open_floor(texture: Texture2D, area: Rect2, tint: Color = Color.WHITE) -> void:
	if texture == null or not area.has_area(): return
	var tex_size := texture.get_size()
	for piece: Rect2 in _loot_visible_pieces(area):
		var src := Rect2((piece.position - area.position) / area.size * tex_size, piece.size / area.size * tex_size)
		draw_texture_rect_region(texture, piece, src, tint)

func _spawn_loot_effect(point: Vector2, money: int, diamonds: int) -> void:
	# Keep the original three cash sprites, one possible diamond and the same
	# trajectories. Clip their pixels against cover rather than replacing the
	# effect with an unrelated top-of-screen reward panel.
	for i in range(3):
		var angle := -PI * 0.83 + float(i) * PI * 0.33
		loot_particles.append({"kind": "money", "pos": point, "vel": Vector2.from_angle(angle) * (105.0 + i * 15.0), "t": 0.0})
	# Feedback belongs to the takedown, even when the floor is crowded.
	_reward_popup(point, money, false)
	if diamonds > 0:
		loot_particles.append({"kind": "diamond", "pos": point, "vel": Vector2(65, -135), "t": 0.0})
		_reward_popup(point, diamonds, true)
	# The pickup animation remains cosmetic and deliberately silent on kills.

func _reward_popup(point: Vector2, amount: int, diamond: bool) -> void:
	var popup := Node2D.new()
	popup.name = "GemPopup" if diamond else "CashPopup"
	popup.position = point + Vector2(0, -80 if diamond else -24)
	popup.z_index = 98
	add_child(popup)
	var text := "+%d" % amount
	var font_size := 27 if diamond else CASH_FLOAT_TEXT_SIZE
	var icon_size := 26.0 if diamond else CASH_FLOAT_ICON_SIZE
	var font: Font = fx_font if fx_font != null else FONT
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + icon_size + 4.0
	var ink := Color("86f7ff") if diamond else Color("95ff70")
	popup.draw.connect(func():
		var x := -width * 0.5
		var base := Vector2(x + icon_size + 4, font_size * 0.34)
		popup.draw_texture_rect(GEM_TEX if diamond else MONEY_TEX, Rect2(x, -icon_size * 0.5, icon_size, icon_size), false)
		popup.draw_string_outline(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 7, Color("071927"))
		popup.draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)
	)
	popup.scale = Vector2.ONE * 0.68
	effects.append({"pos": popup.position, "popup": popup, "t": 0.95, "max": 0.95,
		"kind": "diamondtext" if diamond else "moneytext", "amount": amount})

func _add_blood_splatter(point: Vector2) -> void:
	var drops := []
	for i in range(12):
		var angle := rng.randf_range(0.0, TAU)
		var distance := rng.randf_range(7.0, 43.0)
		drops.append({"offset": Vector2.from_angle(angle) * distance, "radius": rng.randf_range(2.2, 6.4)})
	# Stains belong to this level instance and are never faded or capped. A new
	# level/restart constructs a fresh instance and thus clears them naturally.
	blood_splats.append({"pos": point, "drops": drops, "size": BLOOD_DECAL_SIZE})
	if is_instance_valid(map_blood):
		map_blood.queue_redraw()
	# Cover is retained, so only re-record it when a new stain can land on it.
	if is_instance_valid(map_cover):
		map_cover.queue_redraw()

func _update_bloody_steps(from: Vector2, to: Vector2) -> void:
	var movement := to - from
	var distance := movement.length()
	if distance <= 0.0001:
		return
	var direction := movement / distance
	var first_contact := INF
	for splat in blood_splats:
		var toward: Vector2 = Vector2(splat.pos) - from
		var projection := toward.dot(direction)
		var across_squared := toward.length_squared() - projection * projection
		var radius_squared := BLOOD_PICKUP_RADIUS * BLOOD_PICKUP_RADIUS
		if across_squared <= radius_squared:
			var entry := maxf(0.0, projection - sqrt(maxf(0.0, radius_squared - across_squared)))
			var exit := projection + sqrt(maxf(0.0, radius_squared - across_squared))
			if exit >= 0.0 and entry <= distance:
				first_contact = minf(first_contact, entry)
	var start := 0.0
	if not is_inf(first_contact):
		if blood_steps_remaining <= 0:
			start = first_contact
			blood_step_distance = 0.0
		blood_steps_remaining = 12
	if blood_steps_remaining <= 0:
		blood_step_distance = 0.0
		return
	var consumed := start
	var advance := BLOOD_PRINT_SPACING - blood_step_distance
	var stamped := false
	while blood_steps_remaining > 0 and consumed + advance <= distance + 0.0001:
		consumed += advance
		var side := -1.0 if blood_left_foot else 1.0
		var point := from + direction * consumed + Vector2(-direction.y, direction.x) * side * 5.0
		if not _solid(point):
			blood_footprints.append({"pos": point, "angle": direction.angle() + PI / 2.0,
				"left": blood_left_foot, "opacity": clampf(0.28 + float(blood_steps_remaining) * 0.045, 0.28, 0.82)})
			stamped = true
			if blood_footprints.size() > BLOOD_PRINT_LIMIT:
				blood_footprints.pop_front()
		blood_left_foot = not blood_left_foot
		blood_steps_remaining -= 1
		blood_step_distance = 0.0
		advance = BLOOD_PRINT_SPACING
	if blood_steps_remaining > 0:
		blood_step_distance += distance - consumed
	else:
		blood_step_distance = 0.0
	if stamped and is_instance_valid(map_blood):
		map_blood.queue_redraw()

func _alert_guard(g: Dictionary, reported: Vector2) -> void:
	var target_changed: bool = g.last_seen.distance_squared_to(reported) > CELL * CELL * 4.0
	var entering: bool = g.state != GState.ALERT
	if entering and g.state != GState.SEARCH: g["reaction_left"] = ALERT_FREEZE
	g.state = GState.ALERT
	g.alert = 1.0
	g.last_seen = reported
	g.chase_left = _chase_duration(g)
	if entering or target_changed:
		g["escape_used"] = false
		g.recover_left = 0.0
		g.blocked_t = 0.0
		g.avoid_time = 0.0
		g.path.clear()
		g.pi = 0
		g.route_goal = Vector2(INF, INF)
	_sync_guard_marker(g)

func _any_guard_alerted() -> bool:
	# Includes investigation and search for the alarm HUD.
	for guard in guards:
		if guard.alive and guard.state in [GState.ALERT, GState.INVESTIGATE, GState.SEARCH]:
			return true
	return false

func _alarm_others(source: Dictionary) -> void:
	# Only a shot broadcasts, never receipt of the report.
	var area := int(guard_region_by_cell.get(_to_cell(source.pos), -1))
	if area < 0:
		return
	var reported: Vector2 = player_pos
	for other in guards:
		if int(other.id) == int(source.id) or not other.alive:
			continue
		if source.pos.distance_to(other.pos) > SHOT_ALERT_RADIUS: continue
		if int(guard_region_by_cell.get(_to_cell(other.pos), -2)) != area:
			continue
		# Reinforcements can refresh a nearby pursuer's stale target, but
		# cannot recruit another wave and chain the alarm across the map.
		if other.state != GState.ALERT:
			if source.get("responding_to_shot", false): continue
			other["responding_to_shot"] = true
		_alert_guard(other, reported)

func _investigate(g: Dictionary, p: Vector2) -> void:
	g.state = GState.INVESTIGATE
	g.last_seen = p
	g.search_t = 3.0
	g.blocked_t = 0.0
	g.avoid_time = 0.0
	g.path.clear()

func _chase_duration(g: Dictionary) -> float:
	# Different guards stop chasing at different times, not in a single wave.
	return CHASE_MEMORY_SECONDS + float(int(g.id) % 5) * 0.45

func _search_duration(g: Dictionary) -> float:
	return 3.0 + float(int(g.id) % 5) * 0.55

func _pursuit_goal(g: Dictionary, target: Vector2) -> Vector2:
	# Give nearby pursuers different approach lanes instead of sending everyone
	# to the exact same point. A lone guard follows the actual last-known point.
	var nearby := 0
	for other in guards:
		if int(other.id) == int(g.id) or not other.alive:
			continue
		if other.state in [GState.ALERT, GState.INVESTIGATE] and other.last_seen.distance_to(target) < 145.0:
			nearby += 1
	if nearby == 0:
		return target
	var radial: Vector2 = g.pos - target
	if radial.length_squared() < 1.0:
		radial = Vector2.from_angle(float(int(g.id) % 8) * TAU / 8.0)
	# Stay on the guard's current approach ray. Rotating this ray every frame
	# makes an arrived guard orbit the player forever instead of settling.
	var lane := target + radial.normalized() * 40.0
	# Never stop on the opposite side of cover from the target.
	if not _los(lane,target) or _guard_solid(lane): return target
	return lane

func _request_traffic_space(stuck: Dictionary) -> void:
	# A guard can be pinned between cover and a row of teammates. Ask nearby
	# alert guards that have room to step away; moving a guard farther back in
	# the queue can release space for the entire line. No teleporting/pushing.
	var helpers := 0
	for other in guards:
		if not other.alive or int(other.id) == int(stuck.id) or other.state != GState.ALERT:
			continue
		if float(other.speed) <= 0.0 or float(other.recover_left) > 0.0 or other.pos.distance_to(stuck.pos) > GUARD_GAP * 2.5:
			continue
		var away: Vector2 = (other.pos - stuck.pos).normalized()
		var chosen := Vector2.ZERO
		var best := 0.15
		for probe_length in [80.0, 48.0, 24.0]:
			for i in range(16):
				var direction := Vector2.from_angle(float(i) * TAU / 16.0)
				var score := direction.dot(away)
				if score > best and _guard_step_clear(other, other.pos + direction * probe_length):
					best = score
					chosen = direction
			if chosen != Vector2.ZERO:
				break
		if chosen == Vector2.ZERO:
			continue
		other.recover_direction = chosen
		other.recover_left = 0.55
		other.recover_turns = 0
		other.stuck_time = 0.0
		other.progress_anchor = other.pos
		other.yield_left = 0.0
		other.avoid_time = 0.0
		other.path.clear()
		other.pi = 0
		helpers += 1
		if helpers >= 2:
			break

func _begin_traffic_recovery(g: Dictionary, target: Vector2) -> bool:
	# A queue can otherwise wait forever behind a stationary guard. Pick a
	# collision-checked escape direction and commit briefly, making room before
	# retrying pursuit. Never move through another guard or through cover.
	var away: Vector2 = (g.pos - target).normalized()
	var home_dir: Vector2 = (Vector2(g.get("home_pos", g.pos)) - g.pos).normalized()
	var best := -INF
	var chosen := Vector2.ZERO
	var chosen_length := 0.0
	for probe_length in [80.0, 48.0, 24.0, 8.0, 2.0]:
		for i in range(16):
			var direction := Vector2.from_angle(float(i) * TAU / 16.0)
			var probe: Vector2 = g.pos + direction * probe_length
			if not _guard_step_clear(g, probe):
				continue
			var side_preference := 1.0 if (int(g.id) + int(g.recover_count)) % 2 == 0 else -1.0
			var lateral := Vector2(-away.y, away.x) * side_preference
			var score := direction.dot(away) * 2.0 + direction.dot(home_dir) * 0.35 + direction.dot(lateral) * 0.65
			if score > best:
				best = score
				chosen = direction
				chosen_length = probe_length
		if chosen != Vector2.ZERO:
			break
	if chosen_length < 24.0:
		_request_traffic_space(g)
	if chosen == Vector2.ZERO:
		# Avoid requesting help on every frame if the jam cannot yet move.
		g.stuck_time = 0.0
		return false
	g.recover_direction = chosen
	g.recover_left = 0.65
	for blocker in guards:
		if blocker != g and blocker.alive and float(blocker.speed) <= 0.0 and blocker.pos.distance_to(g.pos) < GUARD_GAP * 2.5:
			g.recover_left = 1.0
			break
	g.recover_turns = 0
	g.recover_count = int(g.recover_count) + 1
	g.stuck_time = 0.0
	g.progress_anchor = g.pos
	g.yield_partner = -1
	g.yield_side = Vector2.ZERO
	g.yield_left = 0.0
	g.avoid_time = 0.0
	g.traffic_stall = 0.0
	g.blocked_t = 0.0
	g.path.clear()
	g.pi = 0
	return true

func _redirect_traffic_recovery(g: Dictionary, target: Vector2) -> bool:
	# A safe escape ray can eventually meet the end of a wall. Follow the
	# corridor instead of instantly turning back into the original queue.
	var away: Vector2 = (g.pos - target).normalized()
	for probe_length in [80.0, 48.0, 24.0, 8.0]:
		var chosen := Vector2.ZERO
		var best := 0.0
		for i in range(16):
			var direction := Vector2.from_angle(float(i) * TAU / 16.0)
			var score := direction.dot(away)
			if score > best and _guard_step_clear(g, g.pos + direction * probe_length):
				best = score
				chosen = direction
		if chosen != Vector2.ZERO:
			g.recover_direction = chosen
			g.recover_turns = int(g.recover_turns) + 1
			return true
	return false

func _guard_touches_player(g: Dictionary) -> bool:
	# Guards are manually simulated Node2D rigs, so compare their real body
	# footprints. The center-to-center line must also be free of cover.
	if not bool(g.get("alive", false)):
		return false
	var radius := PLAYER_HIT_RADIUS + GUARD_TOUCH_RADIUS * absf(float(g.rig.scale.x))
	return g.pos.distance_squared_to(player_pos) <= radius * radius and _los(g.pos, player_pos)

func _grass_contact(g: Dictionary) -> bool:
	return (in_grass(player_pos) or in_grass(g.pos)) and _guard_touches_player(g)

func _start_search(g: Dictionary) -> void:
	g.state = GState.SEARCH
	g.search_t = _search_duration(g)
	# Face the reported point before sweeping out from the approach lane.
	if g.pos.distance_to(g.last_seen) > 1: g.face = g.pos.angle_to_point(g.last_seen)
	g["search_center"] = Vector2(g.pos)
	g["search_heading"] = float(g.face)
	g["search_scan"] = 0.0
	g["grass_search"] = false
	g["search_step"] = 0
	g["search_goal"] = Vector2(g.pos)
	g.path.clear()
	g.pi = 0
	g.blocked_t = 0.0
	g.stuck_time = 0.0
	g.recover_left = 0.0
	g.avoid_time = 0.0
	g.yield_partner = -1
	g.rig.set_aiming(false)

func _search_near_report(g: Dictionary, delta: float) -> void:
	# Walk two distinct lanes at most. Never retarget the report or double back.
	var goal: Vector2 = g.get("search_goal",g.pos)
	var origin: Vector2 = g.get("search_center",g.pos)
	var step := int(g.get("search_step",0))
	if goal.distance_to(g.pos) < 4 or g.blocked_t > 0.2 or g.path.is_empty():
		g.path.clear()
		g.pi = 0
		g.blocked_t = 0.0
		goal = g.pos
		if step < 2:
			var side := 1 if int(g.id)%2 == 0 else -1
			var forward: float = g.get("search_heading",g.face)
			for offset in ([0,1,-1,2,-2] if step == 0 else [2,-2,1,-1,0]):
				var ray := Vector2.from_angle(forward + side*offset*PI/4)
				for reach in [72.0,44.0]:
					var point: Vector2 = g.pos + ray * reach
					if point.distance_to(origin) < g.pos.distance_to(origin) + 8: continue
					if in_grass(g.pos) and not in_grass(point): continue
					if not _guard_step_clear(g,point): continue
					goal = point
					g["search_heading"] = ray.angle()
					break
				if goal != g.pos: break
			g["search_step"] = step+1 if goal != g.pos else 2
			g["search_goal"] = goal
	if goal != g.pos:
		_seek(g,goal,delta,g.speed)
	else:
		var scan := float(g.get("search_scan",0.0))
		if scan == 0.0: g["scan_base"] = g.face
		scan = minf(1.0,scan+delta/1.6)
		g["search_scan"] = scan
		g.face = float(g.scan_base) + sin(TAU*scan)*0.95

func _update_guards(delta: float) -> void:
	_opening_patrol_time += maxf(delta, 0.0)
	_update_medic_support(delta)
	var player_concealed := in_grass(player_pos)
	for g in guards:
		if not g.alive:
			_sync_guard_marker(g)
			continue
		var previous_position: Vector2 = g.pos
		if g.state != GState.ALERT:
			g["responding_to_shot"] = false
			g["reaction_left"] = 0.0
		g.light_age += delta
		# Shot lock tracks actual shots independently of the ordinary sight
		# reaction timer, even while vision is lost in the grass.
		g.shot_lock = maxf(0.0, float(g.get("shot_lock", 0.0)) - delta)
		# A rear approach cannot trigger a point-blank shot before the
		# melee impact. Only the guard being stabbed loses its reaction.
		if _rear_target16(g):
			g.sees_player = false
			g.touching_player = false
			g.rig.set_aiming(false)
			_sync_guard_marker(g)
			continue
		var rear_close: bool = _behind_guard(g) and g.pos.distance_to(player_pos) <= GameState.attack_range()
		var exposed := not player_concealed and not rear_close and not _grass_between(g.pos, player_pos)
		var body_touch := _guard_touches_player(g) and (exposed or player_concealed or in_grass(g.pos))
		var first_body_touch := body_touch and not bool(g.get("touching_player", false))
		g.touching_player = body_touch
		var smoke_screen := _peak_smoke_blocks(g.pos, player_pos)
		var clear_view := exposed and not smoke_screen
		var cone_sees := clear_view and _can_see(g.pos, g.face, player_pos, g.vision)
		# Only an actively chasing guard can turn toward and fire at a directly visible
		# player outside its old cone; walls and vision range still block shots.
		var informed_sees: bool = clear_view and g.state == GState.ALERT and not cone_sees and g.pos.distance_to(player_pos) <= float(g.vision) + PLAYER_LIGHT_RADIUS and _los(g.pos, player_pos)
		var sees: bool = cone_sees or informed_sees or body_touch
		var first_contact: bool = sees and not g.sees_player
		if sees:
			g["grass_search"] = false
			# A report can guide pursuit, but only personal contact earns a cue.
			if (cone_sees or body_touch) and not bool(g.get("alarm_sounded", false)):
				Sfx.play("suspect")
				g["alarm_sounded"] = true
			if first_contact:
				var newly_spotted: bool = g.state != GState.ALERT
				if newly_spotted:
					# Ordinary sight has the original reaction delay. A real body
					# collision can fire as soon as the last-shot lock allows.
					g.shoot = float(g.shot_lock) if body_touch else FIRST_SHOT_DELAY
				g.burst = 0
				g.path.clear()
				g.pi = 0
				g.alert_repath = 0.0
				g.route_goal = Vector2(INF, INF)
				was_alerted = true
			g.alert = 1.0
			g.last_seen = player_pos
			g.chase_left = _chase_duration(g)
			if g.state not in [GState.ALERT,GState.SEARCH]: g["reaction_left"] = ALERT_FREEZE
			g.state = GState.ALERT
			g["escape_used"] = false
			g.recover_left = 0.0
		else:
			g.alert = maxf(0, g.alert - delta * 0.7)
		if first_body_touch:
			# Touch overrules the sight reaction delay, but not a real gun's
			# cooldown; repeated separation/recontact cannot spam extra shots.
			g.shoot = minf(float(g.shoot), float(g.shot_lock))
		# An alert guard can investigate the patch the player was seen entering.
		# This fixes stopping just outside its border without revealing a hidden
		# player's live position, or making grass a movement blocker.
		if player_concealed and not sees and g.state == GState.ALERT and grass_entry_serial > 0 and int(g.get("grass_entry_serial", 0)) != grass_entry_serial:
			g["grass_entry_serial"] = grass_entry_serial
			if g.last_seen.distance_to(grass_entry_point) <= GRASS_TILE * 2.5 and _los(g.last_seen, grass_entry_point):
				var probe := _grass_probe_for_guard(g, grass_entry_point, grass_entry_direction)
				if is_finite(probe.x):
					g.last_seen = probe
					g["grass_search"] = true
					g.path.clear()
					g.pi = 0
					g.alert_repath = 0.0
					g.route_goal = Vector2(INF, INF)
		g.sees_player = sees
		# Remember reports immediately, but hold pose, pursuit and fire until reaction ends.
		var reaction := float(g.get("reaction_left", 0.0))
		if reaction > 0.000001:
			g.reaction_left = 0.0 if reaction <= delta + 0.000001 else reaction - delta
			g.shoot = maxf(0.0, float(g.shoot) - delta)
			g.rig.set_moving(false)
			g.rig.set_aiming(false)
			_sync_guard_marker(g)
			continue
		var waiting_at_goal := false
		match g.state:
			GState.PATROL:
				_patrol(g, delta)
			GState.INVESTIGATE:
				var investigate_goal := _pursuit_goal(g, g.last_seen)
				_seek(g, investigate_goal, delta, g.speed * INVESTIGATE_SPEED_MULTIPLIER)
				if g.pos.distance_to(investigate_goal) < 18 or g.blocked_t > 2.5:
					# If other guards occupy the target, search from here rather
					# than endlessly squeezing together and jittering.
					_start_search(g)
			GState.ALERT:
				# Navigation can follow an exposed runner around corners for the
				# alarm duration. Only real sightings enable aiming and firing.
				# A patch crossing the sight line blocks shots, but an exposed
				# runner is still tracked even when the pursuer is in grass.
				var tracking := not player_concealed and not smoke_screen and not rear_close
				var pursuit: Vector2 = player_pos if tracking else g.last_seen
				if not sees:
					g.chase_left = maxf(0.0, float(g.chase_left) - delta)
					if g.chase_left <= 0.0 or (not tracking and g.pos.distance_to(pursuit) < 12.0):
						_start_search(g)
				var target_angle: float = (player_pos - g.pos).angle()
				if sees and g.state == GState.ALERT:
					g.face = target_angle if first_contact else lerp_angle(g.face, target_angle, minf(1.0, delta * 10))
					g.rig.set_aiming(true, angle_difference(g.face, target_angle), first_contact)
					g.shoot -= delta
					if g.shoot <= 0 and float(g.shot_lock) <= 0.0:
						if _fire(g):
							g.shoot = float(g.shot_lock)
				else:
					g.rig.set_aiming(false)
				if g.state == GState.ALERT:
					if tracking != bool(g.get("tracking_runner",false)):
						g.path.clear()
						g.pi = 0
						g.alert_repath = 0.0
						g.recover_left = 0.0
						g["tracking_runner"] = tracking
					# Keep a committed path until its goal has moved materially. The
					# old unconditional 0.2-second reset caused doorway jitter/stalls.
					var entering_grass := not tracking and (bool(g.get("grass_search", false)) or in_grass(pursuit) or in_grass(g.pos))
					var goal: Vector2 = pursuit if entering_grass or (tracking and not sees) else _pursuit_goal(g, pursuit)
					var distance_left: float = g.pos.distance_to(g.last_seen if sees else goal)
					var stop_at := ALERT_STOP_DISTANCE if sees else (5.0 if entering_grass else 0.5)
					waiting_at_goal = distance_left <= stop_at
					if waiting_at_goal and not sees and g.pos.distance_to(pursuit) > 1.0:
						g.face = lerp_angle(g.face,g.pos.angle_to_point(pursuit),minf(1.0,delta*8.0))
					g.alert_repath -= delta
					if g.alert_repath <= 0.0:
						if g.route_goal.distance_squared_to(goal) > CELL * CELL * 0.25 or g.path.is_empty():
							g.path.clear()
							g.pi = 0
							g.route_goal = goal
						g.alert_repath = 0.35
					if float(g.recover_left) > 0.0:
						var escape: Vector2 = g.pos + Vector2(g.recover_direction) * g.speed * ALERT_SPEED_MULTIPLIER * delta
						if _guard_step_clear(g, escape):
							g.pos = escape
							g.face = lerp_angle(g.face, Vector2(g.recover_direction).angle(), minf(1.0, delta * 8.0))
							g.recover_left = maxf(0.0, float(g.recover_left) - delta)
						elif int(g.recover_turns) >= 2 or not _redirect_traffic_recovery(g, pursuit):
							g.recover_left = 0.0
					elif distance_left > stop_at:
						_seek(g, goal, delta, g.speed * ALERT_SPEED_MULTIPLIER)
						if sees:
							var aim_after_move: float = (player_pos - g.pos).angle()
							g.face = lerp_angle(g.face, aim_after_move, minf(1.0, delta * 10))
					if g.blocked_t > 1.2:
						# A timed retry clears stale traffic state, without teleporting.
						g.path.clear()
						g.pi = 0
						g.avoid_time = 0.0
						g.yield_partner = -1
						g.blocked_t = 0.0
			GState.SEARCH:
				g.search_t -= delta
				_search_near_report(g,delta)
				if g.search_t <= 0:
					g.state = GState.PATROL
					g["alarm_sounded"] = false
					g.alert = 0.0
					g.path.clear()
		g.rig.position = g.pos
		g.rig.rotation = g.face + PI / 2
		var did_move: bool = g.pos.distance_squared_to(previous_position) > 0.0001
		if did_move and is_instance_valid(map_grass):
			map_grass.disturb(g.pos, g.pos - previous_position)
		# A close guard with a clean firing lane may stand and shoot; do not
		# make it jitter just because a teammate blocks further approach.
		var escape_target: Vector2 = player_pos if g.get("tracking_runner",false) else g.last_seen
		if g.state == GState.ALERT and not sees and not waiting_at_goal and float(g.speed) > 0.0 and g.pos.distance_to(escape_target) > 20.0:
			# Tiny left/right oscillations are not progress. Require a real
			# displacement from a rolling anchor before resetting the timeout.
			if g.pos.distance_to(Vector2(g.progress_anchor)) >= 24.0:
				g.progress_anchor = g.pos
				g.stuck_time = 0.0
			else:
				g.stuck_time = float(g.stuck_time) + delta
			var retry_after := 0.5 if g.pos.distance_to(Vector2(g.progress_anchor)) < 2.0 else 1.8
			if float(g.stuck_time) >= retry_after and float(g.recover_left) <= 0.0:
				if g.get("escape_used",false) and not g.get("tracking_runner",false):
					_start_search(g)
				else:
					g["escape_used"] = _begin_traffic_recovery(g, escape_target)
		else:
			g.stuck_time = 0.0
			g.progress_anchor = g.pos
			if g.state != GState.ALERT:
				g.recover_left = 0.0
		g.walk_hold = 0.12 if did_move else maxf(0.0, g.walk_hold - delta)
		g.rig.set_moving(did_move or g.walk_hold > 0.0)
		g.rig.advance_stride(g.pos - previous_position, delta, g.speed * ALERT_SPEED_MULTIPLIER)
		var player_direction: Vector2 = player_pos - g.pos
		var aim_offset: float = angle_difference(g.face, player_direction.angle()) if player_direction.length_squared() > 0.001 else 0.0
		g.rig.set_aiming(sees, aim_offset)
		_sync_guard_marker(g)

func _update_medic_support(delta: float) -> void:
	# Living medics heal the nearest living ally and briefly improve its fire.
	# No resurrection, healing through cover, or immunity to one-hit melee.
	for ally in guards:
		ally["support_left"] = maxf(0.0, float(ally.get("support_left", 0.0)) - delta)
	for medic in guards:
		if not bool(medic.get("alive", false)) or String(medic.get("variant", "")) != "medic":
			continue
		medic["med_cooldown"] = maxf(0.0, float(medic.get("med_cooldown", 0.0)) - delta)
		if float(medic.med_cooldown) > 0.0:
			continue
		var chosen: Dictionary = {}
		var nearest := 185.0
		for ally in guards:
			if ally == medic or not bool(ally.get("alive", false)):
				continue
			var distance: float = Vector2(medic.pos).distance_to(Vector2(ally.pos))
			if distance <= nearest and _los(medic.pos, ally.pos):
				chosen = ally
				nearest = distance
		if not chosen.is_empty():
			chosen["hp"] = mini(int(chosen.get("max_hp", chosen.hp)), int(chosen.hp) + 2)
			chosen["support_left"] = 4.0
			medic["med_cooldown"] = 3.2
			effects.append({"pos": medic.pos, "to": chosen.pos, "t": 0.45, "max": 0.45, "kind": "med_beam"})

func _sniper_lead(g: Dictionary, target: Vector2, muzzle_offset: float) -> Vector2:
	# A straight projectile intercepts the player's measured walking velocity;
	# it never homes after launch, shoots through cover, or tracks hidden players.
	if String(g.get("variant", "")) != "sniper" or player_velocity.length_squared() < 1.0:
		return target
	var muzzle := clampf(muzzle_offset, 0.0, maxf(0.0, target.length() - PLAYER_HIT_RADIUS * 0.5))
	var a := player_velocity.length_squared() - BULLET_SPEED * BULLET_SPEED
	var b := 2.0 * (target.dot(player_velocity) - BULLET_SPEED * muzzle)
	var c := target.length_squared() - muzzle * muzzle
	var time := -1.0
	if absf(a) < 0.0001:
		if absf(b) > 0.0001:
			time = -c / b
	else:
		var discriminant := b * b - 4.0 * a * c
		if discriminant >= 0.0:
			var root := sqrt(discriminant)
			var t1 := (-b - root) / (2.0 * a)
			var t2 := (-b + root) / (2.0 * a)
			if t1 > 0.0:
				time = t1
			if t2 > 0.0 and (time < 0.0 or t2 < time):
				time = t2
	if time <= 0.0 or time > 1.6:
		return target
	var predicted := player_pos + player_velocity * time
	var arena := Rect2(ORIGIN, Vector2(float(data.width), float(data.height)) * CELL)
	if not arena.has_point(predicted) or _solid(predicted) or not _los(g.pos, predicted):
		return target
	return predicted - Vector2(g.pos)

func _fire(g: Dictionary) -> bool:
	if float(g.get("reaction_left", 0.0)) > 0.0: return false
	# Do not let a direct fire request bypass concealment or rear melee.
	if not _grass_contact(g):
		if in_grass(player_pos) or _grass_between(g.pos, player_pos): return false
		if _behind_guard(g) and g.pos.distance_to(player_pos) <= GameState.attack_range(): return false
	if _rear_target16(g): return false
	if not _los(g.pos, player_pos) or (_peak_smoke_blocks(g.pos, player_pos) and not _guard_touches_player(g)):
		return false
	var target: Vector2 = player_pos - g.pos
	var tip_offset: float = absf(g.rig.muzzle.position.y) * g.rig.scale.x
	var aim := _sniper_lead(g, target, tip_offset)
	var dir: Vector2 = aim.normalized() if aim.length_squared() > 0.001 else Vector2.from_angle(g.face)
	# A small deterministic spread makes the officer's high accuracy real,
	# without consuming global RNG or altering authored level generation.
	var shot_index := int(g.get("shots_fired", 0))
	var angle := deg_to_rad(float(g.get("spread", 0.0))) * sin(float(g.get("id", 0)) * 1.73 + float(shot_index) * 2.399 + 0.73)
	g["shots_fired"] = shot_index + 1
	dir = dir.rotated(angle)
	# The long rifle is drawn on the character; launch from its pictured tip,
	# but never teleport a projectile through cover or past a nearby player.
	var clear_distance: float = _raycast_distance(g.pos, dir, tip_offset)
	var muzzle: float = maxf(0.0, minf(tip_offset, minf(clear_distance - 0.1, target.length() - PLAYER_HIT_RADIUS * 0.5)))
	var variant := String(g.get("variant", "guard"))
	var shot_damage := float(g.get("shot_damage", BULLET_DAMAGE))
	if variant == "shield":
		# The original game has bonus health, not a separate armor bar. Pulse
		# shots pierce that bonus proportionally; they NEVER pierce solid cover.
		shot_damage *= maxf(1.0, _player_max_health() / GameState.BASE_HEALTH)
	var supported := float(g.get("support_left", 0.0)) > 0.0
	if supported:
		shot_damage *= 1.22
	var shot_speed := float(AMMO.get(variant, AMMO.guard)[0])
	bullets.append({"pos": g.pos + dir * muzzle, "vel": dir * shot_speed,
		"life": 1.6, "damage": shot_damage, "ability": variant})
	g.shot_lock = float(g.shot_interval) * (0.80 if supported else 1.0)
	g.rig.play_anim("shoot", true)
	if variant == "breacher":
		bullets.back().damage = shot_damage / 3.0
		for side in [-1.0, 1.0]:
			var pellet: Dictionary = bullets.back().duplicate()
			pellet.vel = dir.rotated(side * 0.12) * shot_speed
			bullets.append(pellet)
	Sfx.play_gun(variant)
	_alarm_others(g)
	return true

func _choose_roam_target(g: Dictionary) -> bool:
	var from := _to_cell(g.pos)
	var region := int(guard_region_by_cell.get(from, -1))
	if region < 0:
		return false
	var cells: Array = guard_walkable_regions[region]
	if cells.size() < 2:
		return false
	var home: Vector2 = g.get("home_pos", g.pos)
	var protect_idle_spawn := false
	var initial_spawn := Vector2(INF, INF)
	if _opening_patrol_time < 3.0 and data.has("spawn"):
		initial_spawn = _cell_center(int(data.spawn[0]), int(data.spawn[1]))
		protect_idle_spawn = player_pos.distance_squared_to(initial_spawn) < 1.0
	var candidates: Array[Dictionary] = []
	for attempt in range(mini(60, cells.size() * 2)):
		var cell: Vector2i = cells[rng.randi_range(0, cells.size() - 1)]
		var point := _cell_center(cell.x, cell.y)
		# A starting patrol may choose another destination for a few seconds,
		# but it can still immediately see/attack a player who moves into view.
		if protect_idle_spawn and point.distance_to(initial_spawn) < float(g.vision) + PLAYER_LIGHT_RADIUS + CELL:
			continue
		var distance: float = point.distance_to(g.pos)
		if distance < CELL * 2.5:
			continue
		var nearest := 400.0
		var occupied := false
		for other in guards:
			if other.rig == g.rig or not other.alive:
				continue
			var gap: float = point.distance_to(other.pos)
			nearest = minf(nearest, gap)
			if gap < GUARD_GAP * 1.30:
				occupied = true
				break
		if occupied:
			continue
		# Give patrols local territories and favor destinations away from one
		# another, but still roam meaningfully across guard-reachable floor.
		var score := minf(nearest, 350.0) * 1.4 + minf(distance, 300.0) * 0.65 - point.distance_to(home) * 0.55
		candidates.append({"cell": cell, "point": point, "score": score})
	if candidates.is_empty():
		return false
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.score) > float(b.score))
	var choice: Vector2i = candidates[0].cell
	for index in range(mini(12, candidates.size())):
		var cell: Vector2i = candidates[index].cell
		var route: PackedVector2Array = guard_grid.get_point_path(from, cell)
		if route.size() < 2:
			continue
		var initial: Vector2 = (route[1] - g.pos).normalized()
		var crowded := false
		for other in guards:
			if other.rig == g.rig or not other.alive:
				continue
			var offset: Vector2 = other.pos - g.pos
			if offset.length_squared() < (GUARD_GAP * 1.8) * (GUARD_GAP * 1.8) and initial.dot(offset.normalized()) > 0.35:
				crowded = true
				break
		if not crowded:
			choice = cell
			break
	g.roam_target = _cell_center(choice.x, choice.y)
	g.roam_valid = true
	g.blocked_t = 0.0
	g.path.clear()
	g.pi = 0
	return true

func _patrol(g: Dictionary, delta: float) -> void:
	if g.wait > 0:
		g.wait -= delta
		return
	if not g.roam_valid:
		if not _choose_roam_target(g):
			g.wait = 0.4
			g.face += delta * 0.45
			return
	# Keep the tested opening patrol pace until the player leaves spawn.
	var pace: float = g.speed
	if _opening_patrol_time <= 3.01 and data.has("spawn") and player_pos.distance_to(_cell_center(data.spawn[0],data.spawn[1])) < 1.0:
		pace /= 1.40
		# Patrol routes can cut through the entry even if both endpoints
		# are clear. Send close patrols outward until the player moves.
		if g.pos.distance_to(player_pos) < float(g.vision) + PLAYER_LIGHT_RADIUS + CELL:
			var away: Vector2 = player_pos.direction_to(g.pos)
			var next: Vector2 = g.pos + away * pace * delta
			if _guard_step_clear(g,next):
				g.pos = next
			g.face = away.angle()
			g.roam_valid = false
			g.path.clear()
			g.pi = 0
			return
	_seek(g, g.roam_target, delta, pace)
	if g.pos.distance_to(g.roam_target) < 10.0 or g.blocked_t > 2.0:
		g.roam_valid = false
		g.path.clear()
		g.wait = rng.randf_range(0.15, 0.65)

func _guard_line_clear(start: Vector2, finish: Vector2) -> bool:
	if not grid.is_in_boundsv(_to_cell(finish)):
		return false
	for rect in guard_blocking_rects:
		if rect.has_point(finish):
			return false
	var motion := finish - start
	var distance := motion.length()
	return distance <= 0.0001 or _raycast_distance(start, motion / distance, distance, guard_blocking_rects) >= distance - 0.001

func _guard_step_clear(g: Dictionary, candidate: Vector2) -> bool:
	# Guard bodies need more wall clearance than the player-centre ray.
	if not _guard_line_clear(g.pos, candidate):
		return false
	var destination_cell := _to_cell(candidate)
	if not guard_grid.is_in_boundsv(destination_cell) or guard_grid.is_point_solid(destination_cell):
		return false
	for other in guards:
		if not other.alive or other.rig == g.rig:
			continue
		var before: float = g.pos.distance_to(other.pos)
		var after := candidate.distance_to(other.pos)
		if before < GUARD_GAP:
			# If a prior placement was already close, only separate further.
			if after < before - 0.0001:
				return false
		elif _segment_circle(g.pos, candidate, other.pos, GUARD_GAP - 0.05):
			return false
	return true

# Is this a single-file passage for two guard-sized bodies? Test the actual
# expanded cover, not just the rendered tiles, so the result works at any gate.
func _narrow_gate_at(point: Vector2, forward: Vector2) -> bool:
	var side := Vector2(-forward.y, forward.x) * (GUARD_GAP * 0.8)
	var open := 0
	for probe in [point + side, point - side]:
		var cell := _to_cell(probe)
		if guard_grid.is_in_boundsv(cell) and not guard_grid.is_point_solid(cell) and _guard_line_clear(point, probe):
			open += 1
	return open == 0

func _gate_axis_at(point: Vector2) -> Vector2:
	var horizontal := _narrow_gate_at(point, Vector2.RIGHT)
	var vertical := _narrow_gate_at(point, Vector2.DOWN)
	if horizontal and not vertical:
		return Vector2.RIGHT
	if vertical and not horizontal:
		return Vector2.DOWN
	return Vector2.ZERO

func _blocking_guard(g: Dictionary, desired: Vector2) -> Dictionary:
	var nearest := INF
	var blocker: Dictionary = {}
	for other in guards:
		if not other.alive or other.rig == g.rig:
			continue
		if _segment_circle(g.pos, desired, other.pos, GUARD_GAP - 0.05):
			var distance: float = g.pos.distance_squared_to(other.pos)
			if distance < nearest:
				nearest = distance
				blocker = other
	return blocker

func _guard_by_id(id: int) -> Dictionary:
	for other in guards:
		if int(other.id) == id and other.alive:
			return other
	return {}

func _yield_at_gate(g: Dictionary, movement: Vector2) -> Vector2:
	var other := _guard_by_id(int(g.yield_partner))
	var forward: Vector2 = g.yield_forward
	if other.is_empty() or (other.pos - g.pos).dot(forward) < -GUARD_GAP * 0.30:
		# The priority guard has passed. Replan from this new location.
		g.yield_partner = -1
		g.yield_side = Vector2.ZERO
		g.yield_left = 0.0
		g.path.clear()
		g.pi = 0
		g.traffic_wait = true
		return g.pos
	var step := movement.length()
	if step < 0.0001:
		g.traffic_wait = true
		return g.pos
	var side: Vector2 = g.yield_side
	if side == Vector2.ZERO and not _narrow_gate_at(g.pos, forward):
		# Once clear of the doorway, move into a side pocket. Commit to this
		# direction until there is enough space; don't flip left/right per frame.
		var perpendicular := Vector2(-forward.y, forward.x)
		var preference := signf((g.pos - other.pos).dot(perpendicular))
		if is_zero_approx(preference):
			preference = 1.0 if int(g.id) % 2 == 0 else -1.0
		# A queue backing out of the same doorway needs separate passing
		# pockets. Reserve the opposite side of the guard ahead, even if
		# it is still backing up and has not picked a pocket yet.
		if other.yield_partner >= 0 and other.yield_forward == forward:
			var ahead_side := signf(perpendicular.dot(other.yield_side))
			if is_zero_approx(ahead_side):
				ahead_side = 1.0 if int(other.id) % 2 == 0 else -1.0
			preference = -ahead_side
		for sign in [preference, -preference]:
			var trial: Vector2 = perpendicular * sign
			var probe: Vector2 = g.pos + trial * (GUARD_GAP + 8.0)
			var probe_cell := _to_cell(probe)
			if guard_grid.is_in_boundsv(probe_cell) and not guard_grid.is_point_solid(probe_cell) and _guard_line_clear(g.pos, probe):
				g.yield_side = trial
				g.yield_left = GUARD_GAP + 8.0
				side = trial
				break
	if side != Vector2.ZERO and g.yield_left > 0.0:
		var lateral: Vector2 = g.pos + side * minf(step, g.yield_left)
		if _guard_step_clear(g, lateral):
			g.yield_left = maxf(0.0, g.yield_left - step)
			g.traffic_wait = true
			return lateral
		# The grid may conservatively block the next cell even when its exact
		# edge was clear. Back farther into the room before choosing a side.
		var lateral_cell := _to_cell(lateral)
		if guard_grid.is_in_boundsv(lateral_cell) and guard_grid.is_point_solid(lateral_cell):
			g.yield_side = Vector2.ZERO
			side = Vector2.ZERO
	# In a tight gate, back out without trying to pass through the other actor.
	# If parked at the side pocket, wait for the priority guard to finish passing.
	if side == Vector2.ZERO:
		var back: Vector2 = g.pos - forward * step
		if _guard_step_clear(g, back):
			g.traffic_wait = true
			return back
		# If another lower-priority guard is immediately behind, ask it to
		# back out as well. This propagates a queue rather than trapping a
		# yielding guard between a doorway and its own follower.
		var follower := _blocking_guard(g, back)
		if not follower.is_empty() and int(follower.id) > int(g.id) and int(follower.yield_partner) < 0:
			follower.yield_partner = int(g.id)
			follower.yield_forward = forward
			follower.yield_side = Vector2.ZERO
			follower.yield_left = 0.0
			follower.avoid_time = 0.0
	g.traffic_wait = true
	return g.pos

func _guard_step(g: Dictionary, desired: Vector2, delta: float) -> Vector2:
	var movement: Vector2 = desired - g.pos
	g.traffic_wait = false
	if movement.length_squared() < 0.000001:
		return g.pos
	if int(g.yield_partner) >= 0:
		return _yield_at_gate(g, movement)
	var blocker := _blocking_guard(g, desired)
	if not blocker.is_empty():
		# The depot gates are axis-aligned. Retire straight along the doorway,
		# not along a diagonal target line that can run into the jamb.
		var forward := Vector2(signf(movement.x), 0.0) if absf(movement.x) >= absf(movement.y) else Vector2(0.0, signf(movement.y))
		var other_forward: Vector2 = blocker.travel_dir
		var dot := forward.dot(other_forward)
		var single_file := _narrow_gate_at(g.pos, forward) or _narrow_gate_at(blocker.pos, forward)
		if single_file and other_forward.length_squared() > 0.20:
			g.avoid_time = 0.0
			if dot < 0.45 and int(g.id) > int(blocker.id):
				# Stable right-of-way for opposing or crossing traffic: the
				# higher ID yields and waits until the other has passed.
				g.yield_partner = int(blocker.id)
				g.yield_forward = forward
				g.yield_side = Vector2.ZERO
				g.yield_left = 0.0
				return _yield_at_gate(g, movement)
			# Same-direction followers and the priority guard wait in place.
			g.traffic_wait = true
			return g.pos
	# Commit to a brief passing direction rather than flipping sides each frame.
	# This hysteresis prevents two approaching guards from vibrating in place.
	if g.avoid_time > 0.0:
		var held: Vector2 = g.pos + g.avoid_direction * movement.length()
		g.avoid_time = maxf(0.0, g.avoid_time - delta)
		if _guard_step_clear(g, held):
			return held
		if _guard_step_clear(g, desired):
			g.avoid_time = 0.0
			return desired
		# A wall or another body blocked the committed side. Wait briefly
		# rather than instantly flipping to the opposite side every frame.
		return g.pos
	if _guard_step_clear(g, desired):
		return desired
	# Both oncoming guards choose their own right-hand side, so they pass on
	# opposite sides. A blocked wall/guard causes a brief wait, not an overlap.
	var side: float = g.avoid_side
	for angle in [side * PI / 3.0, side * PI / 2.0, -side * PI / 3.0, -side * PI / 2.0]:
		var candidate: Vector2 = g.pos + movement.rotated(angle)
		if _guard_step_clear(g, candidate):
			g.avoid_direction = (candidate - g.pos).normalized()
			g.avoid_time = GUARD_AVOID_HOLD
			g.avoid_side = signf(angle)
			return candidate
	return g.pos

func _guard_lane_clear(a: Vector2, b: Vector2) -> bool:
	# Shortcuts must respect both the physical footprint and the same solid
	# cells as _guard_step_clear. Walk grid crossings without fixed samples.
	if not _guard_line_clear(a,b): return false
	var cell := _to_cell(a)
	var end := _to_cell(b)
	var motion := b-a
	var step := Vector2i(signf(motion.x),signf(motion.y))
	var edge := ORIGIN + Vector2(cell)*CELL
	var tx := INF
	var ty := INF
	var dx := INF
	var dy := INF
	if step.x != 0:
		tx = (edge.x + (CELL if step.x > 0 else 0.0) - a.x) / motion.x
		dx = CELL / absf(motion.x)
	if step.y != 0:
		ty = (edge.y + (CELL if step.y > 0 else 0.0) - a.y) / motion.y
		dy = CELL / absf(motion.y)
	while cell != end:
		if cell.y == end.y or (cell.x != end.x and tx < ty):
			cell.x += step.x
			tx += dx
		else:
			cell.y += step.y
			ty += dy
		if not guard_grid.is_in_boundsv(cell) or guard_grid.is_point_solid(cell): return false
	return true

func _seek(g: Dictionary, target: Vector2, delta: float, speed: float) -> void:
	# An avoidance step or newly blocked lane can invalidate the next leg.
	if g.state == GState.ALERT and g.pi < g.path.size() and not _guard_lane_clear(g.pos,g.path[g.pi]):
		g.path.clear()
		g.pi = 0
		g.avoid_time = 0.0
	if g.path.size() == 0:
		var from := _to_cell(g.pos)
		var to := _to_cell(target)
		# A clear, guard-sized direct lane should not wait for a grid-centre
		# path or stop merely because target and guard share one cell.
		if guard_grid.is_in_boundsv(to) and not guard_grid.is_point_solid(to) and _guard_lane_clear(g.pos, target):
			g.path.append(target)
			g.pi = 0
		var region := int(guard_region_by_cell.get(from, -1))
		if region >= 0 and int(guard_region_by_cell.get(to, -1)) != region:
			# Investigate the nearest point a guard can actually reach when the
			# last-seen player is tight against cover or outside its clearance.
			var nearest := INF
			for cell in guard_walkable_regions[region]:
				var distance: float = _cell_center(cell.x, cell.y).distance_squared_to(target)
				if distance < nearest:
					nearest = distance
					to = cell
		if g.path.is_empty() and region >= 0 and guard_grid.is_in_boundsv(to) and not guard_grid.is_point_solid(to):
			g.path = guard_grid.get_point_path(from, to)
			if from == to:
				g.path.clear()
				if g.pos.distance_to(target) > 0.5 and _guard_lane_clear(g.pos, target):
					g.path.append(target)
			elif g.path.size() > 1 and _guard_lane_clear(g.pos, g.path[1]):
				g.path.remove_at(0)
			g.pi = 0
	# A sidestep may leave a cell-centre waypoint behind the guard. Skip any
	# obsolete waypoint once the next one is safely visible, instead of
	# repeatedly walking backward to that old centre and jittering.
	while g.pi + 1 < g.path.size() and _guard_lane_clear(g.pos, g.path[g.pi + 1]):
		g.pi += 1
	var budget := speed * delta
	while g.pi < g.path.size() and budget > 0.0:
		var waypoint: Vector2 = g.path[g.pi]
		var d: float = g.pos.distance_to(waypoint)
		if d < 0.001:
			g.pi += 1
			continue
		var start: Vector2 = g.pos
		var step := minf(d, budget)
		var direction := (waypoint - start).normalized()
		# Do not cut diagonally into the jamb of a narrow doorway; continue
		# through the gate's axis before turning toward the next waypoint.
		var gate_axis := _gate_axis_at(start)
		# A safe diagonal must stay on its tested line. Projecting it onto
		# the door axis can invalidate it and reverse the route every tick.
		if gate_axis != Vector2.ZERO and not (g.state == GState.ALERT and _guard_lane_clear(start, waypoint)):
			var along := (waypoint - start).dot(gate_axis)
			if absf(along) > 0.5:
				direction = gate_axis * signf(along)
				step = minf(step, absf(along))
		var wanted: Vector2 = start + direction * step
		g.travel_dir = direction
		var accepted := _guard_step(g, wanted, delta)
		g.pos = accepted
		var displacement := accepted - start
		if displacement.length_squared() > 0.00001:
			g.face = lerp_angle(g.face, displacement.angle(), minf(1.0, delta * 8.0))
		if accepted.distance_squared_to(wanted) > 0.0001:
			# Queueing is deliberate, but a doorway with no side pocket must
			# not strand a guard forever: after a stationary timeout, re-route
			# a patrol or search from the best currently reachable position.
			if g.traffic_wait:
				if displacement.length_squared() <= 0.00001:
					g.traffic_stall += delta
				else:
					g.traffic_stall = maxf(0.0, g.traffic_stall - delta * 2.0)
				if g.traffic_stall >= 2.5:
					g.traffic_stall = 0.0
					g.yield_partner = -1
					g.yield_side = Vector2.ZERO
					g.avoid_time = 0.0
					g.blocked_t = 3.0
					g.path.clear()
					g.pi = 0
			else:
				g.traffic_stall = 0.0
				g.blocked_t += delta
			budget = 0.0
		else:
			g.traffic_stall = maxf(0.0, g.traffic_stall - delta * 2.0)
			g.blocked_t = maxf(0.0, g.blocked_t - delta * 2.0)
			budget -= step
			if d <= step + 0.001:
				g.pi += 1
	if g.pi >= g.path.size():
		g.path.clear()

func _can_see(from: Vector2, face: float, target: Vector2, vision: float = 250.0) -> bool:
	var d := from.distance_to(target)
	# Detection matches the visible 30-degree half-cone, including when the
	# edge of the player's body touches it. Cover still blocks the whole ray.
	if d > vision + PLAYER_LIGHT_RADIUS:
		return false
	var ang := (target - from).angle()
	var body_margin := asin(clampf(PLAYER_LIGHT_RADIUS / maxf(d, 0.001), 0.0, 1.0))
	if absf(angle_difference(face, ang)) > deg_to_rad(30) + body_margin:
		return false
	return _los(from, target)

func _los(a: Vector2, b: Vector2) -> bool:
	var v := b - a
	var d := v.length()
	if d <= 0.001:
		return not _solid(a)
	return _raycast_distance(a, v / d, d) >= d - 0.001

func _damage_player(amount: float, poison_tick := false) -> bool:
	# All attacks, including poison and splash, honor the same invulnerability,
	# health display, sound and defeat path as the original projectile.
	if is_bonus_level or finished or invuln > 0.0 or amount <= 0.0:
		return false
	player_hp = maxf(0.0, player_hp - amount)
	damage_taken += 1
	invuln = 0.35
	_update_player_health_bar()
	if player_hp <= 0.0 or player_rig.state != "attack":
		_cancel_melee16()
		player_rig.play_anim("hurt", true)
	effects.append({"pos": player_pos, "t": 0.3, "max": 0.3, "kind": "poison_hurt" if poison_tick else "hurt"})
	Sfx.play("hurt")
	GameState.vibrate(60)
	if player_hp <= 0.0:
		player_rig.die()
		_lose()
	return true

func _update_player_status(delta: float) -> void:
	shock_slow_left = maxf(0.0, shock_slow_left - delta)
	if poison_ticks <= 0:
		return
	poison_timer -= delta
	while poison_ticks > 0 and poison_timer <= 0.0 and not finished:
		poison_ticks -= 1
		poison_timer += 0.75
		_damage_player(poison_damage, true)

func _detonate_projectile(b: Dictionary, point: Vector2) -> void:
	var ability := String(b.get("ability", ""))
	var shock := ability == "engineer"
	var radius := 56.0 if shock else 76.0
	var duration := 0.42 if shock else 0.55
	effects.append({"pos": point, "t": duration, "max": duration, "kind": "shock_area" if shock else "blast_area", "radius": radius})
	# The blast/shock is real area damage, but walls block its radius. A shot
	# already in flight may hit grass, just like the existing normal bullets.
	if point.distance_to(player_pos) <= radius + PLAYER_HIT_RADIUS and _los(point, player_pos):
		if _damage_player(float(b.get("damage", BULLET_DAMAGE))) and shock:
			shock_slow_left = maxf(shock_slow_left, 0.9)

func _update_bullets(delta: float) -> void:
	for i in range(bullets.size() - 1, -1, -1):
		var b: Dictionary = bullets[i]
		var old: Vector2 = b.pos
		var travel: Vector2 = b.vel * delta
		var distance := travel.length()
		var direction := travel / distance if distance > 0.0001 else Vector2.ZERO
		var wall_distance := _raycast_distance(old, direction, distance) if distance > 0.0001 else 0.0
		var blocked := distance > 0.0001 and wall_distance < distance - 0.001
		b.pos = old + (direction * wall_distance if blocked else travel)
		b.life -= delta
		var ability := String(b.get("ability", "guard"))
		var area := ability in ["engineer", "bomber"]
		var intersects_player: bool = float(b.life) > 0.0 and _segment_circle(old, b.pos, player_pos, PLAYER_HIT_RADIUS)
		var hit := false
		if area and intersects_player:
			# Compute the swept closest point so even a large frame step explodes
			# at the player rather than beyond them or through intervening cover.
			var segment: Vector2 = b.pos - old
			var fraction := clampf((player_pos - old).dot(segment) / maxf(segment.length_squared(), 0.001), 0.0, 1.0)
			_detonate_projectile(b, old + segment * fraction)
			hit = true
		elif not area and intersects_player and invuln <= 0.0:
			if _damage_player(float(b.get("damage", BULLET_DAMAGE))):
				if ability == "mutant" and not finished:
					poison_ticks = 3
					poison_timer = 0.75
					poison_damage = maxf(20.0, float(b.get("damage", BULLET_DAMAGE)) * 0.25)
				hit = true
		elif blocked or _solid(b.pos) or b.life <= 0.0:
			if area:
				# Stay infinitesimally on the firing side of the wall; cover still
				# blocks damage on its opposite side.
				var point: Vector2 = old + direction * maxf(0.0, wall_distance - 0.15) if blocked else b.pos
				_detonate_projectile(b, point)
			else:
				effects.append({"pos": b.pos, "t": 0.15, "max": 0.15, "kind": "spark"})
			hit = true
		if hit:
			bullets.remove_at(i)

func _segment_circle(a: Vector2, b: Vector2, c: Vector2, r: float) -> bool:
	var ab := b - a
	var t := clampf((c - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return (a + ab * t).distance_to(c) <= r

func _update_loot_particles(delta: float) -> void:
	for i in range(loot_particles.size() - 1, -1, -1):
		var part: Dictionary = loot_particles[i]
		part.t += delta
		part.pos += part.vel * delta
		part.vel = part.vel.lerp(Vector2.ZERO, minf(1.0, delta * 6))
		if part.t > 0.18 and part.pos.distance_to(player_pos) < 150:
			part.pos = part.pos.lerp(player_pos, minf(1.0, delta * 8))
		if part.t >= 1.0 or (part.t > 0.18 and part.pos.distance_to(player_pos) < 18):
			loot_particles.remove_at(i)

func _update_effects(delta: float) -> void:
	strike_flash = maxf(0.0, strike_flash - delta)
	# Blood is level-permanent; only transient, non-kill effects expire.
	for i in range(effects.size() - 1, -1, -1):
		effects[i].t -= delta
		if effects[i].has("popup"):
			var popup: Node2D = effects[i].popup
			var remaining := maxf(0.0, float(effects[i].t))
			var age := 0.95 - remaining
			popup.position.y = effects[i].pos.y - 38.0 * (1.0 - pow(remaining / 0.95, 2))
			popup.scale = Vector2.ONE * (0.68 + 0.32 * smoothstep(0.0, 0.14, age))
			popup.modulate.a = minf(1.0, remaining / 0.30)
			if remaining <= 0.0: popup.queue_free()
		if effects[i].t <= 0:
			effects.remove_at(i)

func _update_stealth_hud() -> void:
	var seen := false
	var touched := false
	var found_in_grass := false
	for g in guards:
		if g.alive and g.state == GState.ALERT:
			seen = true
		if _guard_touches_player(g):
			touched = true
			if _grass_contact(g) and not _rear_target16(g): found_in_grass = true
	var status := "EXPOSED"
	var colour := Color("ffd23f")
	if in_grass(player_pos) and not found_in_grass:
		status = "HIDDEN IN GRASS"
		colour = Color("7CFC7C")
	elif _peak_in_smoke(player_pos) and not touched:
		status = "HIDDEN IN SMOKE"
		colour = Color("7CFC7C")
	elif seen:
		status = "SPOTTED!"
		colour = Color("ff5a6e")
	elif in_shadow(player_pos):
		status = "IN SHADOW"
		colour = Color("7CFC7C")
	if status_label.text != status:
		status_label.text = status
		status_label.add_theme_color_override("font_color", colour)

func _unhandled_input(event: InputEvent) -> void:
	if finished or overlay != null or locker_ui != null:
		return
	if event.is_action_pressed("ui_cancel"):
		_pause()
		return
	var local := Vector2.ZERO
	var press := false
	var release := false
	var motion := false
	if event is InputEventScreenTouch:
		local = make_input_local(event).position
		press = event.pressed
		release = not event.pressed
	elif event is InputEventScreenDrag:
		local = make_input_local(event).position
		motion = true
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		# A touch can also emit an emulated mouse event; handle it only once.
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		local = make_input_local(event).position
		press = event.pressed
		release = not event.pressed
	elif event is InputEventMouseMotion and dragging:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		local = make_input_local(event).position
		motion = true
	else:
		return
	if press:
		for gate in gates:
			if gate.tap(local): return
		dragging = true
		drag_target = local
		var picked := -1
		var nearest := 44.0
		for i in range(guards.size()):
			if guards[i].alive and guards[i].pos.distance_to(local) < nearest:
				nearest = guards[i].pos.distance_to(local)
				picked = i
		if picked != attack_target16 and not attack_started16: _cancel_melee16()
		if picked >= 0:
			hunt_target = picked
			repath = 0.0
			dragging = false
			_path_to(guards[picked].pos)
		else:
			hunt_target = -1
			_path_to(local)
			drag_repath = DRAG_REPATH_INTERVAL
			drag_dirty = false
	elif motion and dragging:
		# Update the target immediately; the physics tick throttles replanning.
		if drag_target.distance_squared_to(local) > 1.0:
			drag_target = local
			drag_dirty = true
	elif release:
		# The camera may have moved between finger-down and finger-up.
		# Keep the last actual drag target in world space instead of silently
		# moving the destination underneath a stationary finger on release.
		if dragging and hunt_target < 0 and drag_dirty:
			_path_to(drag_target)
		dragging = false
		drag_dirty = false
		drag_repath = 0.0

func _start_peak_gesture() -> void:
	# The held control owns this pointer; it must not also initiate a walk.
	dragging = false
	drag_dirty = false
	hunt_target = -1
	player_path.clear()
	_peak_message("Hold and slide to GRENADE or SMOKE; release to use.", 0.0)

func _peak_gesture_cancelled() -> void:
	_peak_message("No skill used. Hold, slide to a skill and release.", 2.0)

func _clear_peak_gesture() -> void:
	if is_instance_valid(peak_control): peak_control.cancel_gesture(false)
	peak_help_time = 0.0
	if is_instance_valid(peak_aim_help): peak_aim_help.visible = false

func _peak_message(message: String, seconds: float) -> void:
	peak_help_time = seconds
	if is_instance_valid(peak_aim_help):
		peak_aim_help.text = message
		peak_aim_help.visible = true

func _nearest_peak_enemy() -> int:
	# Pick the nearest living enemy at the instant of release. This deliberately
	# does not exclude unseen guards or impose a new range or line-of-sight rule.
	var best := -1
	var best_distance := INF
	for i in range(guards.size()):
		var guard: Dictionary = guards[i]
		if not bool(guard.alive): continue
		var point: Vector2 = guard.pos
		if not is_finite(point.x) or not is_finite(point.y): continue
		var distance := player_pos.distance_squared_to(point)
		if distance < best_distance:
			best_distance = distance
			best = i
	return best

func peak_carried_count(kind: String) -> int:
	if kind not in ["grenade", "smoke"]: return 0
	return mini(maxi(0, int(peak_carried.get(kind, 0))), GameState.peak_skill_count(kind))

func peak_skill_radius(kind: String) -> float:
	var base := PEAK_BLAST_RADIUS if kind == "grenade" else PEAK_SMOKE_RADIUS
	return base * GameState.peak_coverage_multiplier(kind)

func _use_peak_skill(kind: String) -> void:
	if finished or overlay != null or locker_ui != null:
		_clear_peak_gesture()
		return
	if kind not in ["grenade", "smoke"]:
		return
	if GameState.peak_skill_count(kind) <= 0:
		_peak_message("No %s left. Refill in Knives." % kind, 2.5)
		return
	if peak_carried_count(kind) <= 0:
		_peak_message("Carry limit used. Reserve refills next attempt.", 2.5)
		return
	var target := -1
	if kind == "grenade":
		target = _nearest_peak_enemy()
		if target < 0:
			_peak_message("No enemy to target; grenade not used.", 2.5)
			return
	if not GameState.consume_peak_skill(kind):
		_peak_message("Could not save the skill. Nothing was used.", 2.5)
		return
	peak_carried[kind] = maxi(0, int(peak_carried[kind]) - 1)
	# Freeze the area at release so visuals, blast damage and sight agree even
	# if some other UI changes the upgrade while a projectile is in flight.
	var effect_radius := peak_skill_radius(kind)
	Sfx.play("throw_air", -9.0)
	if kind == "grenade":
		# Destination is the nearest enemy's position at release; enemies can
		# still move during the flight, and existing blast/cover rules apply.
		peak_flights.append({"kind": "grenade", "from": player_pos, "to": Vector2(guards[target].pos), "t": 0.0, "duration": PEAK_GRENADE_FLIGHT_SECONDS, "radius": effect_radius})
		_peak_message("Grenade thrown toward the nearest enemy.", 1.8)
	else:
		# No second aim: the release-time player position remains the cloud
		# centre. Show the canister leaving the hand and landing there first.
		peak_flights.append({"kind": "smoke", "from": player_pos + Vector2(-26, -22), "to": player_pos, "t": 0.0, "duration": PEAK_SMOKE_FLIGHT_SECONDS, "radius": effect_radius})
		_peak_message("Smoke canister thrown to your position.", 1.8)
	if is_instance_valid(peak_control): peak_control.refresh()
	if is_instance_valid(peak_visual): peak_visual.queue_redraw()

func _peak_in_smoke(point: Vector2) -> bool:
	for cloud: Dictionary in peak_smoke:
		if point.distance_to(cloud.pos) <= float(cloud.get("radius", PEAK_SMOKE_RADIUS)):
			return true
	return false

func _peak_smoke_blocks(a: Vector2, b: Vector2) -> bool:
	for cloud: Dictionary in peak_smoke:
		if _segment_circle(a, b, cloud.pos, float(cloud.get("radius", PEAK_SMOKE_RADIUS))):
			return true
	return false

func _update_peak_skills(delta: float) -> void:
	var dt := maxf(delta, 0.0)
	var had_effects := not peak_smoke.is_empty() or not peak_flights.is_empty() or not peak_explosions.is_empty()
	if peak_help_time > 0.0:
		peak_help_time = maxf(0.0, peak_help_time - dt)
		if peak_help_time <= 0.0 and is_instance_valid(peak_aim_help): peak_aim_help.visible = false
	for i in range(peak_smoke.size() - 1, -1, -1):
		peak_smoke[i].t = float(peak_smoke[i].t) - dt
		if float(peak_smoke[i].t) <= 0.0:
			peak_smoke.remove_at(i)
	for i in range(peak_explosions.size() - 1, -1, -1):
		peak_explosions[i].t = float(peak_explosions[i].t) - dt
		if float(peak_explosions[i].t) <= 0.0:
			peak_explosions.remove_at(i)
	for i in range(peak_flights.size() - 1, -1, -1):
		var flight: Dictionary = peak_flights[i]
		flight.t = float(flight.t) + dt
		if float(flight.t) >= float(flight.duration):
			peak_flights.remove_at(i)
			_peak_land(String(flight.kind), flight.to, float(flight.get("radius", peak_skill_radius(String(flight.kind)))))
	if is_instance_valid(peak_visual) and (had_effects or not peak_smoke.is_empty() or not peak_flights.is_empty() or not peak_explosions.is_empty()):
		peak_visual.queue_redraw()

func strike_sound() -> void:
	Sfx.play("airstrike", -5.0)

func strike_enemies(point: Vector2, radius: float) -> void:
	for i in range(guards.size()):
		var guard: Dictionary = guards[i]
		if guard.alive and point.distance_squared_to(guard.pos) <= radius * radius:
			guard.hp = 0
			_kill_guard(i)

func strike_impact() -> void:
	GameState.vibrate(35)

func _peak_land(kind: String, point: Vector2, effect_radius: float = -1.0) -> void:
	var radius := effect_radius if effect_radius > 0.0 else peak_skill_radius(kind)
	if kind == "smoke":
		peak_smoke.append({"pos": point, "t": PEAK_SMOKE_SECONDS, "radius": radius})
		Sfx.play("peak_smoke", -5.0)
	elif kind == "grenade":
		peak_explosions.append({"pos": point, "t": 0.8, "max": 0.8, "radius": radius})
		# A brief, small camera kick; the independent HUD and gameplay positions
		# never move, and repeated explosions cannot reduce an existing shake.
		shake = maxf(shake, 5.0)
		Sfx.play("peak_grenade", -5.0)
		GameState.vibrate(35)
		for i in range(guards.size()):
			var g: Dictionary = guards[i]
			if bool(g.alive) and Vector2(g.pos).distance_to(point) <= radius and _los(point, g.pos):
				g.hp = 0
				_kill_guard(i, false)
	if is_instance_valid(peak_visual): peak_visual.queue_redraw()

func _draw() -> void:
	# Permanent blood now lives in map_blood behind this dynamic layer.
	if key_on_floor:
		var bob := sin(elapsed * 4.0) * 3.0
		# Keep the new portrait-shaped icon from stretching in world space.
		var key_height := 48.0
		var key_width := key_height * float(KEY_TEX.get_width()) / float(KEY_TEX.get_height())
		draw_texture_rect(KEY_TEX, Rect2(key_position + Vector2(-key_width / 2.0, -key_height / 2.0 + bob), Vector2(key_width, key_height)), false)
	# A light blue shield is visual only; invuln is the actual damage gate.
	if revive_shield_left15 > 0.0:
		var pulse := 0.5 + 0.5 * sin((3.0 - revive_shield_left15) * 8.0)
		draw_circle(player_pos, 38.0, Color(0.10, 0.65, 1.0, 0.12 + pulse * 0.05))
		draw_arc(player_pos, 38.0 + pulse * 2.0, 0.0, TAU, 48, Color(0.32, 0.88, 1.0, 0.75), 3.0, true)
		if revive_shield_left15 > 2.55:
			var spread := (3.0 - revive_shield_left15) / 0.45
			draw_arc(player_pos, 24.0 + spread * 45.0, 0.0, TAU, 48, Color(0.55, 0.96, 1.0, (1.0 - spread) * 0.8), 4.0, true)
	# Highlight only the player's actual remaining path, below cover and actors.
	_draw_route()
	# Only cast cones that can actually reach the current viewport.
	var safe := ScreenUtil.safe_rect(get_viewport())
	var sc := maxf(scale.x, 0.001)
	var view_world := Rect2((safe.position - position) / sc, safe.size / sc).grow(16.0)
	for g in guards:
		var vision: float = g.vision
		var reach := Rect2(g.pos - Vector2.ONE * vision, Vector2.ONE * vision * 2.0)
		if g.alive and view_world.intersects(reach):
			_draw_cone(g)
	# Money flies out after every kill; a blue diamond appears only for carriers.
	for part in loot_particles:
		var icon: Texture2D = GEM_TEX if part.kind == "diamond" else MONEY_TEX
		var bob: float = sin(part.t * 6) * 3
		var icon_size := GEM_LOOT_SIZE if part.kind == "diamond" else CASH_LOOT_SIZE
		_draw_loot_on_open_floor(icon, Rect2(part.pos - Vector2.ONE * icon_size * 0.5 + Vector2(0, bob), Vector2.ONE * icon_size))
	# Bullets.
	for b in bullets:
		var ability := String(b.get("ability", "guard"))
		var spec: Array = AMMO.get(ability, AMMO.guard)
		var colour := Color(spec[1])
		var axis: Vector2 = b.vel.normalized()
		var tip: Vector2 = b.pos
		var tail: Vector2 = tip - axis * spec[2]
		var side := axis.orthogonal()
		draw_line(tail, tip, Color(colour,0.28), spec[3]*2.0)
		match ability:
			"engineer":
				draw_polyline(PackedVector2Array([tail,tail.lerp(tip,.4)+side*4,tail.lerp(tip,.65)-side*4,tip]),colour,2.5)
			"mutant","boss","bomber":
				draw_circle(tail,3,colour)
				draw_circle(tip,spec[3],colour)
				draw_circle(tip,3,Color("262134") if ability=="bomber" else Color.WHITE)
			"shield","medic":
				draw_line(tail,tip,colour,3)
				draw_line(tip-side*5,tip+side*5,colour,3)
				if ability=="shield": draw_arc(tip,7,0,TAU,12,colour,2)
			_:
				draw_line(tail,tip,colour,spec[3])
				draw_circle(tip,2,Color.WHITE)
	# A tight fan of glints at the actual hit point, independent of loot.
	if strike_flash > 0.0:
		var fade := strike_flash / 0.09
		var ink := Color("72fff0") if strike_silent else Color("ffdb74")
		ink.a = fade
		for ray in 5:
			var axis := Vector2.from_angle(strike_angle + (ray - 2) * 0.63)
			var tip := strike_point + axis * (10.0 + (1.0 - fade) * (32.0 if ray % 2 == 0 else 22.0))
			draw_line(tip - axis * (14.0 * fade), tip, ink, 1.0 + 3.0 * fade, true)
	# Effects.
	for e in effects:
		if e.has("popup"): continue
		var k: float = e.t / e.max
		if e.kind == "slash":
			draw_set_transform(e.pos, e.angle + PI / 2, Vector2.ONE * (1.2 - k * 0.3))
			draw_texture(SLASH_TEX, -SLASH_TEX.get_size() / 2, Color(1, 1, 1, k))
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		elif e.kind == "poof":
			draw_circle(e.pos, 30 * (1 - k), Color(0.9, 0.9, 0.9, k * 0.5))
		elif e.kind == "killring":
			var rr := 18.0 + (1.0 - k) * 62.0
			draw_arc(e.pos, rr, 0, TAU, 40, Color(1.0, 0.35, 0.3, k * 0.9), 7.0 * k + 1.5)
			draw_arc(e.pos, rr * 0.72, 0, TAU, 32, Color(1.0, 0.85, 0.5, k * 0.5), 3.0)
		elif e.kind == "backstab":
			var rise2 := (1.0 - k) * 26.0
			var fv2 := fx_font
			var t2 := "BACKSTAB!"
			var w2 := fv2.get_string_size(t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
			var p2: Vector2 = e.pos + Vector2(-w2 * 0.5, -rise2)
			draw_string_outline(fv2, p2, t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 6, Color(0.06, 0.07, 0.1, k))
			draw_string(fv2, p2, t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.55, 1.0, 0.65, k))
		elif e.kind == "keytext":
			var pos: Vector2 = e.pos + Vector2(-20, -28 - (1.0-k)*28.0)
			draw_string_outline(fx_font, pos, "+ KEY", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, 5, Color(0.08,0.05,0.01,k))
			draw_string(fx_font, pos, "+ KEY", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color(1.0,0.83,0.24,k))
		elif e.kind == "spark" or e.kind == "muzzle":
			draw_set_transform(e.pos, 0, Vector2.ONE * (0.6 + k))
			draw_texture(SPARK_TEX, -SPARK_TEX.get_size() / 2, Color(1, 1, 1, k))
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		elif e.kind == "hurt" or e.kind == "poison_hurt":
			var tint := Color(0.5, 1.0, 0.15, k * 0.5) if e.kind == "poison_hurt" else Color(1, 0.2, 0.2, k * 0.5)
			draw_circle(e.pos, 26, tint)
		elif e.kind == "med_beam":
			draw_line(e.pos, e.to, Color(0.4, 1.0, 0.5, k * 0.8), 5.0)
			draw_circle(e.to, 12.0, Color(0.5, 1.0, 0.5, k * 0.35))
		elif e.kind == "shock_area" or e.kind == "blast_area":
			var shock: bool = String(e.kind) == "shock_area"
			var tint := Color(0.25, 0.9, 1.0, k * 0.8) if shock else Color(1.0, 0.45, 0.12, k * 0.8)
			var radius := float(e.radius) * (0.35 + 0.65 * (1.0 - k))
			draw_circle(e.pos, radius, Color(tint.r, tint.g, tint.b, k * 0.18))
			draw_arc(e.pos, radius, 0.0, TAU, 32, tint, 3.0 + 2.0 * k)

	# Guard alerts are displayed by the upright red question-mark labels above
	# their sprites (see _sync_guard_marker), not as destination/tap rings.

func _wall_colour(r: Rect2) -> String:
	var original_size := r.size / OBSTACLE_SCALE - Vector2.ONE * OBSTACLE_GROW * 2.0
	var original_pos := r.get_center() - original_size * 0.5
	return CONTAINER_KEYS[int(abs(original_pos.x * 7 + original_pos.y * 13)) % CONTAINER_KEYS.size()]

# Foliage blocks vision only. Keep physical LOS for knives and projectiles.
func _grass_between(origin: Vector2, target: Vector2) -> bool:
	if grass_rects.is_empty(): return false
	var patches: Array[Rect2] = []
	for group in grass_groups:
		patches.append(group.bounds)
	if patches.is_empty(): patches = grass_rects
	var distance := origin.distance_to(target)
	if distance <= 0.001: return in_grass(origin)
	return _raycast_distance(origin, (target - origin) / distance, distance, patches) < distance - 0.001

func _draw_cone(g: Dictionary) -> void:
	# Light remains visible. Grass concealment is evaluated by guard AI.
	var rays := 40
	var vision: float = g.vision
	# Reuse the collision-clipped local light mesh for only a few frames. Move
	# and rotate it smoothly with the guard; recompute when it shifts a few
	# pixels, turns, or 75 ms elapse. Detection/LOS still run at full rate.
	if not g.light_valid or g.light_age >= 0.075 or g.pos.distance_squared_to(g.light_pos) > 6.25 or absf(angle_difference(g.light_face, g.face)) > 0.04:
		var reach := Rect2(g.pos - Vector2.ONE * vision, Vector2.ONE * vision * 2.0)
		var nearby: Array[Rect2] = []
		for rect in blocking_rects:
			if reach.intersects(rect, true):
				nearby.append(rect)
		var segments: Array[PackedVector2Array] = []
		var points := PackedVector2Array([Vector2.ZERO])
		for i in range(rays + 1):
			var a: float = g.face - deg_to_rad(30) + deg_to_rad(60) * i / rays
			var dir := Vector2.from_angle(a)
			var dist := _raycast_distance(g.pos, dir, vision, nearby)
			if dist < 0.25:
				if points.size() >= 3:
					segments.append(points)
				points = PackedVector2Array([Vector2.ZERO])
			else:
				var pt: Vector2 = dir * dist
				if pt.distance_squared_to(points[points.size() - 1]) > 0.01:
					points.append(pt)
		if points.size() >= 3:
			segments.append(points)
		g.light_segments = segments
		g.light_pos = g.pos
		g.light_face = g.face
		g.light_age = 0.0
		g.light_valid = true
	var col := Color(1.0, 0.93, 0.55, 0.30)
	var edge := Color(1.0, 0.96, 0.70, 0.55)
	if g.state == GState.ALERT and float(g.get("reaction_left", 0.0)) <= 0.0:
		col = Color(1.0, 0.30, 0.26, 0.40)
		edge = Color(1.0, 0.55, 0.45, 0.75)
	elif g.state in [GState.INVESTIGATE, GState.SEARCH]:
		col = Color(1.0, 0.72, 0.22, 0.36)
		edge = Color(1.0, 0.85, 0.45, 0.68)
	draw_set_transform(g.pos, angle_difference(g.light_face, g.face), Vector2.ONE)
	for segment in g.light_segments:
		_draw_light_fan(segment, col)
		var inner := PackedVector2Array([Vector2.ZERO])
		for i in range(1, segment.size()):
			inner.append(segment[i] * 0.62)
		_draw_light_fan(inner, Color(col.r, col.g, col.b, col.a * 0.75))
		draw_polyline(segment, edge, 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(g.pos, 5.0, Color(edge.r, edge.g, edge.b, 0.85))

func _draw_light_fan(points: PackedVector2Array, color: Color) -> void:
	# The rays are angle-ordered around the origin, so this is a triangle fan.
	# Supplying indices directly avoids the renderer's polygon triangulation and
	# remains valid even when a guard grazes a cover edge.
	if points.size() < 3:
		return
	var indices := PackedInt32Array()
	for i in range(1, points.size() - 1):
		var left: Vector2 = points[i] - points[0]
		var right: Vector2 = points[i + 1] - points[0]
		if absf(left.cross(right)) > 0.01:
			indices.append(0)
			indices.append(i)
			indices.append(i + 1)
	if indices.is_empty():
		return
	var colors := PackedColorArray()
	colors.resize(points.size())
	colors.fill(color)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colors)

# ---------------- End states ----------------
func _start_slow_motion15(seconds: float) -> void:
	if _slow_active15: return
	_prior_time_scale15 = Engine.time_scale
	_slow_active15 = true
	Engine.time_scale = 0.2
	var timer := create_tween().set_ignore_time_scale(true)
	timer.tween_interval(seconds)
	timer.tween_callback(_restore_time_scale15)

func _restore_time_scale15() -> void:
	if not _slow_active15: return
	Engine.time_scale = _prior_time_scale15
	_slow_active15 = false

func _exit_tree() -> void:
	_restore_time_scale15()

func _win() -> void:
	if finished or total <= 0 or kills < total: return
	_cancel_melee16()
	_set_footsteps_active(false)
	_clear_peak_gesture()
	finished = true
	dragging = false
	player_path.clear()
	bullets.clear()
	if is_instance_valid(player_rig): player_rig.set_moving(false)
	var level_no := bonus_milestone if is_bonus_level else GameState.current_level
	if is_bonus_level and (GameState.pending_bonus_level != bonus_milestone or bool(GameState.completed_bonus_levels.get(str(bonus_milestone), false))):
		_end_panel("ALREADY CLAIMED", Color("f5bd32"), "This bonus was already collected.", [["Home", _return_home15]])
		return
	var stars := 1 if damage_taken > 0 else (2 if was_alerted else 3)
	var pending: Dictionary = GameState.stage_victory15(level_no, is_bonus_level, kills, total, damage_taken == 0, stars, initial_keys15, new_keys15)
	if pending.is_empty():
		_completion_save_failed()
		return
	# Gameplay is already frozen. Slow only the remaining visual motion, then
	# wait in real time; the result itself fades in over 0.35 seconds.
	if is_instance_valid(hud):
		var cleared := _label(54, 8)
		cleared.name = "ClearedFeedback"
		cleared.text = "CLEARED!"
		cleared.add_theme_color_override("font_color", Color("74ff3b"))
		cleared.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cleared.position = to_global(player_pos) + Vector2(-135, -112)
		cleared.size = Vector2(270, 70)
		hud.add_child(cleared)
		var label_fade := create_tween().set_ignore_time_scale(true)
		label_fade.tween_interval(0.95)
		label_fade.tween_property(cleared, "modulate:a", 0.0, 0.25)
	_start_slow_motion15(0.5)
	var transition := create_tween().set_ignore_time_scale(true)
	transition.tween_interval(1.3)
	transition.tween_callback(_show_win15)

func _show_win15() -> void:
	if not is_inside_tree() or not finished or is_instance_valid(overlay) or GameState.pending_victory15.is_empty(): return
	var result := OutcomeScreen15.new()
	result.setup_victory(GameState.pending_victory15)
	result.victory_finished.connect(_victory_finished15)
	overlay = result
	hud.add_child(result)

func _victory_finished15() -> void:
	if _outcome_locker_pending15: return
	_outcome_locker_pending15 = true
	# A board postponed earlier in this session must not trap a subsequent
	# victory behind an intentionally suppressed locker overlay. It remains
	# saved and is still reopenable from the Home key control.
	if GameState.locker_ready() and not GameState.locker_deferred16:
		if Ads.can_present_ad_key_locker(): call_deferred("_show_locker")
	else:
		_return_home15()

func _return_home15() -> void:
	_restore_time_scale15()
	if is_inside_tree(): get_tree().change_scene_to_file("res://scenes/home/home.tscn")

func _completion_save_failed() -> void:
	completion_retry_pending = true
	_end_panel("SAVE FAILED", Color("e89b39"), "Completion was not saved. Please retry.", [
		["Retry Save", _retry_completion_save],
	])

func _retry_completion_save() -> void:
	if not completion_retry_pending: return
	completion_retry_pending = false
	if is_instance_valid(overlay):
		overlay.queue_free()
		overlay = null
		end_center = null
	finished = false
	_win()

func _lose() -> void:
	if finished: return
	_cancel_melee16()
	_set_footsteps_active(false)
	_clear_peak_gesture()
	finished = true
	dragging = false
	player_path.clear()
	if is_instance_valid(player_rig): player_rig.set_moving(false)
	Sfx.play("lose")
	# Streaks are reset only on final defeat, never on an offered revive.
	_start_slow_motion15(0.4)
	if is_instance_valid(hud):
		var vignette := ColorRect.new()
		vignette.name = "DeathVignette"
		vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var material := ShaderMaterial.new()
		material.shader = DeathVignette15
		vignette.material = material
		hud.add_child(vignette)
		var fade := create_tween().set_ignore_time_scale(true)
		fade.tween_interval(0.4)
		fade.tween_property(vignette, "modulate:a", 0.0, 0.35)
		fade.tween_callback(vignette.queue_free)
	var camera := create_tween().set_ignore_time_scale(true)
	for offset in [Vector2(3, -2), Vector2(-3, 2), Vector2(2, 1), Vector2.ZERO]:
		camera.tween_property(self, "position", base_position + offset, 0.05)
	_schedule_loss_result()

func _schedule_loss_result() -> void:
	get_tree().create_timer(0.8, true, false, true).timeout.connect(_show_loss_result, CONNECT_ONE_SHOT)

func _loss_save_failed() -> void:
	loss_retry_pending = true
	_end_panel("SAVE FAILED", Color("e89b39"), "Defeat was not saved. Please retry.", [["Retry Save", _retry_loss_save]])

func _retry_loss_save() -> void:
	if not loss_retry_pending: return
	if not GameState.reset_win_streak_after_loss(): return
	loss_retry_pending = false
	if is_instance_valid(overlay):
		overlay.queue_free(); overlay = null; end_center = null
	_show_loss_result()

func _show_loss_result() -> void:
	if not is_inside_tree() or not finished or is_instance_valid(overlay) or loss_retry_pending: return
	var result := OutcomeScreen15.new()
	result.setup_failure({"level": bonus_milestone if is_bonus_level else int(data.id),
		"kills": kills, "total": total, "attempt": attempt_id15}, not revived_once15)
	result.revive_requested.connect(_resume_from_revive15)
	result.home_requested.connect(_return_home15)
	overlay = result
	hud.add_child(result)

func _nearest_safe_revive15() -> Vector2:
	var region := int(region_by_cell.get(_to_cell(player_pos), -1))
	if region < 0 or region >= walkable_regions.size(): return player_pos
	var best := player_pos
	var best_distance := INF
	var backup := player_pos
	var backup_score := -INF
	var candidates: Array[Vector2] = [player_pos]
	for cell in walkable_regions[region]: candidates.append(_cell_center(cell.x, cell.y))
	for point in candidates:
		if _solid(point): continue
		var closest := INF
		for guard in guards:
			if bool(guard.alive): closest = minf(closest, point.distance_to(guard.pos))
		var distance := point.distance_to(player_pos)
		if closest >= 100.0 and distance < best_distance:
			best = point; best_distance = distance
		var score := minf(closest, 200.0) - distance * 0.05
		if score > backup_score: backup = point; backup_score = score
	return best if best_distance < INF else backup

func _resume_from_revive15(attempt: int, paid: bool) -> void:
	if not finished or revived_once15 or attempt <= 0 or attempt != attempt_id15: return
	revived_once15 = true
	player_pos = _nearest_safe_revive15()
	if is_instance_valid(arrival_fx): arrival_fx.enter(player_pos)
	player_velocity = Vector2.ZERO
	player_path.clear()
	hunt_target = -1
	dragging = false
	player_hp = _player_max_health()
	invuln = 3.0
	revive_shield_left15 = 3.0
	poison_ticks = 0
	shock_slow_left = 0.0
	if is_instance_valid(player_rig):
		player_rig.position = player_pos
		player_rig.revive()
	_update_player_health_bar()
	if is_instance_valid(overlay): overlay.queue_free()
	overlay = null
	end_center = null
	finished = false
	_restore_time_scale15()
	# If this confirmation write fails, the persisted escrow is safely refunded
	# on the next launch; it is never charged a second time.
	if paid: GameState.confirm_revive15(attempt)
	_update_camera(1.0)
	queue_redraw()

func _pause() -> void:
	if overlay != null or finished:
		return
	_set_footsteps_active(false)
	_clear_peak_gesture()
	_show_pause_panel()

func _pause_style(fill: Color, edge: Color, radius: int = 20) -> StyleBoxFlat:
	# No baked-in icons, stripes or corner marks. Text is a real centered label.
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(5)
	style.set_corner_radius_all(radius)
	style.shadow_color = Color(0.0, 0.04, 0.13, 0.45)
	style.shadow_size = 4
	style.shadow_offset = Vector2(0, 3)
	style.content_margin_left = 0; style.content_margin_right = 0
	style.content_margin_top = 0; style.content_margin_bottom = 0
	return style

func _show_pause_panel() -> void:
	_pause_action_busy = false
	overlay = Control.new()
	overlay.name = "PauseScreen"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(overlay)
	var dim := ColorRect.new()
	dim.name = "PauseDim"
	dim.color = Color(0, 0, 0, 0.70)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var center := CenterContainer.new()
	center.name = "PauseSafeCenter"
	end_center = center
	center.minimum_size_changed.connect(func(): call_deferred("_layout_hud"))
	ScreenUtil.fit_container(center, ScreenUtil.safe_rect(get_viewport()))
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.name = "PauseBluePanel"
	panel.custom_minimum_size = Vector2(550, 520)
	var panel_style := _pause_style(Color("0755ad"), Color("22d7ff"), 29)
	panel_style.content_margin_left = 38; panel_style.content_margin_right = 38
	panel_style.content_margin_top = 24; panel_style.content_margin_bottom = 32
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var title := Label.new()
	title.name = "PauseTitle"
	title.text = "PAUSED"
	title.custom_minimum_size = Vector2(0, 120)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", PAUSE_FONT)
	title.add_theme_font_size_override("font_size", 74)
	title.add_theme_constant_override("outline_size", 7)
	title.add_theme_color_override("font_color", Color("f1feff"))
	title.add_theme_color_override("font_outline_color", Color("03346f"))
	title.add_theme_color_override("font_shadow_color", Color("002a64"))
	title.add_theme_constant_override("shadow_offset_y", 6)
	box.add_child(title)
	var actions := [
		["RESUME", "PauseResumeButton", Color("20bccb"), Color("08798d")],
		["RETRY", "PauseRetryButton", Color("ffbf32"), Color("b27312")],
		["HOME", "PauseHomeButton", Color("55cd45"), Color("258436")],
	]
	for item in actions:
		var button := Button.new()
		button.name = String(item[1])
		button.text = String(item[0])
		button.tooltip_text = String(item[0]).capitalize()
		button.custom_minimum_size = Vector2(460, 96)
		button.focus_mode = Control.FOCUS_ALL
		button.add_theme_font_override("font", PAUSE_FONT)
		button.add_theme_font_size_override("font_size", 39)
		button.add_theme_constant_override("outline_size", 5 if button.name != "PauseRetryButton" else 2)
		button.add_theme_color_override("font_outline_color", Color("092848") if button.name != "PauseRetryButton" else Color("ffdb67"))
		var ink := Color("35200d") if button.name == "PauseRetryButton" else Color.WHITE
		for property in ["font_color", "font_hover_color", "font_pressed_color"]:
			button.add_theme_color_override(property, ink)
		var fill: Color = item[2]; var edge: Color = item[3]
		button.add_theme_stylebox_override("normal", _pause_style(fill, edge))
		button.add_theme_stylebox_override("hover", _pause_style(fill.lightened(0.10), edge))
		button.add_theme_stylebox_override("pressed", _pause_style(fill.darkened(0.16), edge))
		button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		button.pressed.connect(_pause_action.bind(button.name))
		box.add_child(button)

func _pause_action(action: String) -> void:
	if _pause_action_busy or not is_instance_valid(overlay) or overlay.name != "PauseScreen": return
	_pause_action_busy = true
	match action:
		"PauseResumeButton":
			overlay.queue_free(); overlay = null; end_center = null
		"PauseRetryButton": get_tree().reload_current_scene()
		"PauseHomeButton": get_tree().change_scene_to_file("res://scenes/home/home.tscn")
		_: _pause_action_busy = false

func _end_panel(title: String, color: Color, sub: String, buttons: Array, cash_reward: int = 0, result_data: Dictionary = {}) -> void:
	if not result_data.is_empty():
		var result := LevelResult.new()
		var presentation_data := result_data.duplicate(true)
		if bool(presentation_data.get("won", false)):
			presentation_data["cash_balance"] = GameState.cash
			presentation_data["diamond_balance"] = GameState.gems
		result.setup(presentation_data, buttons)
		overlay = result
		hud.add_child(result)
		end_center = result.safe_center
		end_center.minimum_size_changed.connect(func(): call_deferred("_layout_hud"))
		ScreenUtil.fit_container(end_center, ScreenUtil.safe_rect(get_viewport()))
		if result.reward_source != null:
			_begin_win_rewards.call_deferred(result)
		return
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var center := CenterContainer.new()
	end_center = center
	center.minimum_size_changed.connect(func(): call_deferred("_layout_hud"))
	ScreenUtil.fit_container(center, ScreenUtil.safe_rect(get_viewport()))
	overlay.add_child(center)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("2b2f45")
	sb.border_color = Color("14161f")
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(20)
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 26
	sb.content_margin_bottom = 26
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var t := _label(40, 6)
	t.text = title
	t.add_theme_color_override("font_color", color)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var reward_source: Control = null
	if sub != "":
		var s := _label(26, 0)
		s.text = sub
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(s)
		reward_source = s
	for b in buttons:
		var btn := Button.new()
		btn.text = b[0]
		btn.custom_minimum_size = Vector2(300, 60)
		var fv := FontVariation.new()
		fv.base_font = FONT
		fv.variation_embolden = 0.7
		btn.add_theme_font_override("font", fv)
		btn.add_theme_font_size_override("font_size", 26)
		var bs := StyleBoxFlat.new()
		bs.bg_color = color
		bs.set_corner_radius_all(14)
		bs.border_color = Color("14161f")
		bs.set_border_width_all(3)
		btn.add_theme_stylebox_override("normal", bs)
		btn.add_theme_color_override("font_color", Color("14161f"))
		btn.pressed.connect(b[1])
		box.add_child(btn)
	if cash_reward > 0 and reward_source != null:
		_animate_win_cash.call_deferred(overlay, reward_source, cash_reward)

func _begin_win_rewards(result: Control) -> void:
	if not is_inside_tree(): return
	await get_tree().process_frame
	if is_inside_tree() and is_instance_valid(result) and result == overlay:
		result.begin_reward_presentation(result)

func _animate_win_cash(target_overlay: Control, source: Control, amount: int) -> void:
	# A player may leave immediately after winning, before this deferred call
	# executes. Skip the cosmetic effect if its level is no longer in the tree;
	# the reward was already saved independently of this animation.
	if not is_inside_tree(): return
	var tree := get_tree()
	await tree.process_frame
	if not is_inside_tree(): return
	if is_instance_valid(target_overlay) and target_overlay == overlay and is_instance_valid(source) and is_instance_valid(money_icon):
		RewardCollection.show_reward(target_overlay, source, money_icon, amount)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_pause()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_footsteps_focused = false
		_set_footsteps_active(false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_footsteps_focused = true
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		_footsteps_suspended = true
		_set_footsteps_active(false)
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_footsteps_suspended = false
	elif what == NOTIFICATION_PAUSED:
		_set_footsteps_active(false)
