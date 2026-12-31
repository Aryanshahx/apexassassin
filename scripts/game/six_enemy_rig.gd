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

# Legs sit under the existing torso. A full left/right cycle covers 68 units.
var stride_phase := 0.0
var stride_weight := 0.0
var foot_axis := Vector2.DOWN

func advance_stride(displacement: Vector2, delta: float) -> void:
	var distance := displacement.length()
	if distance > 0.01:
		stride_phase = fposmod(stride_phase + TAU * distance / 68.0, TAU)
		foot_axis = -displacement.normalized().rotated(-rotation)
	elif stride_weight == 0.0:
		return
	stride_weight = move_toward(stride_weight, clampf(distance / maxf(delta * 110.0,0.001),0.0,1.0),delta*10.0)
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
	var width := 1.13 if kind in ["heavy","shield","boss"] else 1.0
	for side in [-1.0,1.0]:
		var phase: float = stride_phase + (PI if side < 0 else 0.0)
		var lift := maxf(0.0,cos(phase))*stride_weight
		var hip := Vector2(side*8.0,6.0)
		var boot := Vector2(side*11.0,21.0) + foot_axis*sin(phase)*15.0*stride_weight
		var knee := hip.lerp(boot,0.53) + Vector2(side*(2.0+3.0*lift),-3.0*lift)
		var ink := Color("101421")
		draw_circle(boot+Vector2(1,3),6.0*width,Color(0,0,0,0.24))
		draw_line(hip,knee,ink,12.0*width,true)
		draw_line(knee,boot,ink,10.0*width,true)
		draw_line(hip,knee,Color("414c62"),9.0*width,true)
		draw_line(knee,boot,Color("293346"),7.0*width,true)
		draw_circle(knee,5.5*width,ink,true,-1.0,true)
		draw_circle(knee,4.0*width,Color("546077"),true,-1.0,true)
		draw_set_transform(boot,side*0.13+sin(phase)*0.18*stride_weight,Vector2(width,1.0+0.15*lift))
		draw_line(Vector2(0,-4),Vector2(0,4),ink,11.0,true)
		draw_circle(Vector2(0,4),5.5,ink,true,-1.0,true)
		draw_circle(Vector2(0,-4),5.5,ink,true,-1.0,true)
		draw_line(Vector2(0,-4),Vector2(0,4),Color("30394a"),7.0,true)
		draw_line(Vector2(-3,-2),Vector2(3,-2),Color("8492a4"),1.5,true)
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
