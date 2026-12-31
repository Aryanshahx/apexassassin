extends "res://scripts/game/v72_sprite_rig.gd"
## Twelve reference-guided enemy redraws. Existing guard AI and animation API are
## retained; each image depicts its own gun already held between both fists.

const Art := preload("res://scripts/game/six_enemy_art_meta.gd")
const BODY_WIDTH := 54.0

func setup(p_kind: String, p_role: String = "guard") -> void:
	# Reuse the original guard animation, aim state and muzzle-flash system.
	super.setup("guard", "guard")
	role = "guard"
	kind = p_kind if Art.ENEMY_ART.has(p_kind) else "guard"
	look = kind
	var spec: Dictionary = Art.ENEMY_ART[kind]
	art.texture = load(String(spec.file))
	var image_size: Vector2 = art.texture.get_size()
	var pivot := Vector2(float(spec.center[0]), float(spec.center[1]))
	var tip := Vector2(float(spec.tip[0]), float(spec.tip[1]))
	var to_tip := tip - pivot
	# Graphics face down in their reference; game rig rest direction faces up.
	# Align the pictured gun barrel with the real guard firing direction.
	var correction := atan2(to_tip.x, to_tip.y)
	if absf(correction) < 0.015:
		correction = 0.0
	var angle := PI + correction
	var factor := BODY_WIDTH / float(spec.width)
	art.scale = Vector2.ONE * factor
	art.rotation = angle
	art.position = -(pivot - image_size * 0.5).rotated(angle) * factor
	muzzle.position = to_tip.rotated(angle) * factor
	muzzle.z_index = 2

const Gait := preload("res://scripts/game/procedural_pose16.gd")
const LEG := preload("res://assets/characters/red-scarf-preview/test-v2-leg.png")
const FOOT := preload("res://assets/characters/red-scarf-preview/test-v2-foot.png")
var stride_phase := 0.0
var stride_weight := 0.0
var stride_reach := 0.0

func advance_stride(displacement: Vector2, delta: float, run_speed: float = 160.0) -> void:
	var fraction := clampf(displacement.length() / maxf(delta * run_speed, 0.001), 0.0, 1.0)
	if fraction == 0.0 and stride_weight == 0.0: return
	stride_weight = move_toward(stride_weight, minf(1.0, fraction * 2.0), delta * 9.0)
	stride_phase = fposmod(stride_phase + TAU * delta / Gait.gait_cycle(fraction), TAU)
	stride_reach = BODY_WIDTH * Gait.gait_reach(fraction)
	queue_redraw()

func set_moving(value: bool) -> void:
	super.set_moving(value)
	if not value and stride_weight > 0.0:
		stride_weight = 0.0
		queue_redraw()

func die() -> void:
	super.die()
	queue_redraw()

func _draw() -> void:
	super._draw()
	if dead: return
	# Slide each rigid leg and boot together along the body's forward axis.
	var stride := sin(stride_phase) * stride_weight * stride_reach
	var width := 1.13 if kind in ["heavy","shield","boss"] else 1.0
	for side in [-1.0, 1.0]:
		var ankle := Vector2(side * 9.0, 16.0 + side * stride)
		draw_set_transform(ankle, PI / 2.0, Vector2(1.0, width))
		draw_texture_rect(LEG, Rect2(-29,-7,33,13), false)
		draw_set_transform(ankle, -PI / 2.0, Vector2(1.0, width))
		draw_texture_rect(FOOT, Rect2(-9,-6,21,11), false)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
