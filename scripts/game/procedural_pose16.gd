extends RefCounted
## One transform-only pose controller for the whole selectable roster.
## Art assembly supplies neutral upper-body parts, a head and two foot groups;
## compact rigs also consume the signed thrust to pose their knife arm.

class SlashArc extends Node2D:
	var length := 520.0
	var forward := 1.0
	func _draw() -> void:
		# Draw once when attached. Visibility is changed only during impact.
		var middle := Vector2(forward * length * 0.34, 0.0)
		var center_angle := 0.0 if forward > 0.0 else PI
		draw_arc(middle, length * 0.36, center_angle - 0.68, center_angle + 0.68, 16, Color(0.75, 0.96, 1.0, 0.85), length * 0.022, true)
		draw_arc(middle, length * 0.39, center_angle - 0.52, center_angle + 0.52, 16, Color(1.0, 1.0, 1.0, 0.92), length * 0.008, true)

var visual: Node2D
var upper: Array[Node2D] = []
var upper_positions: Array[Vector2] = []
var upper_rotations: Array[float] = []
var upper_scales: Array[Vector2] = []
var head: Node2D
var foot_left: Array[Node2D] = []
var foot_right: Array[Node2D] = []
var foot_left_positions: Array[Vector2] = []
var foot_right_positions: Array[Vector2] = []
var length := 520.0
var forward := 1.0
var base_visual_rotation := 0.0
var base_visual_position := Vector2.ZERO
var breath_time := 0.0
var thrust := 0.0
var stride_phase := 0.0
var gait_blend := 0.0
var speed := 0.0
var run_speed := 1.0
var attack_speed := 1.0
var slash: SlashArc
var compact_runner := false

func configure(root: Node2D, body_parts: Array, head_part: Node2D, left_parts: Array, right_parts: Array, options: Dictionary) -> void:
	visual = root
	compact_runner = options.get("compact_runner", false)
	head = head_part
	length = maxf(1.0, float(options.get("body_length", 520.0)))
	forward = 1.0 if float(options.get("forward", 1.0)) >= 0.0 else -1.0
	base_visual_rotation = visual.rotation
	base_visual_position = visual.position
	for part in body_parts:
		var node := part as Node2D
		if node == null: continue
		upper.append(node)
		upper_positions.append(node.position)
		upper_rotations.append(node.rotation)
		upper_scales.append(node.scale)
	for part in left_parts:
		var node := part as Node2D
		if node == null: continue
		foot_left.append(node)
		foot_left_positions.append(node.position)
	for part in right_parts:
		var node := part as Node2D
		if node == null: continue
		foot_right.append(node)
		foot_right_positions.append(node.position)
	slash = SlashArc.new()
	slash.name = "ImpactSlash"
	slash.length = length
	slash.forward = forward
	slash.visible = false
	visual.add_child(slash)

func set_motion(actual_speed: float, maximum_speed: float) -> void:
	speed = maxf(0.0, actual_speed)
	run_speed = maxf(0.001, maximum_speed)

func set_attack_speed(value: float) -> void:
	attack_speed = clampf(value, 0.25, 4.0)

func reset() -> void:
	thrust = 0.0
	speed = 0.0
	gait_blend = 0.0
	if is_instance_valid(visual):
		visual.position = base_visual_position
		visual.rotation = base_visual_rotation
		visual.modulate = Color.WHITE
	if is_instance_valid(slash): slash.visible = false
	_apply_pose(0.0, 0.0, 1.0, Vector2.ZERO, 0.0)

# `state_time` is measured in seconds. Attack timing scales uniformly with the
# configurable attack speed; damage is dispatched by gameplay at t=0.15.
static func gait_cycle(fraction: float) -> float:
	return lerpf(0.66, 0.44, clampf((fraction - 0.5) * 2.0, 0.0, 1.0))

static func gait_reach(fraction: float) -> float:
	return lerpf(0.19, 0.30, clampf(fraction, 0.0, 1.0))

func advance(delta: float, state: String, state_time: float) -> void:
	if not is_instance_valid(visual) or delta < 0.0: return
	breath_time = fposmod(breath_time + delta, 1.5)
	var desired_blend := clampf(speed / run_speed * 2.0, 0.0, 1.0) if state != "death" else 0.0
	gait_blend = move_toward(gait_blend, desired_blend, delta * 9.0)
	var speed_fraction := clampf(speed / run_speed, 0.0, 1.0)
	# Half maximum speed is a .66 s walk. Full speed is a .44 s run.
	var cycle := gait_cycle(speed_fraction)
	if gait_blend > 0.0001:
		stride_phase = fposmod(stride_phase + TAU * delta / cycle, TAU)
	var stride := sin(stride_phase) * gait_blend
	var idle := 1.0 - gait_blend
	var breathing := 1.0 + 0.01 * (1.0 - cos(TAU * breath_time / 1.5)) * idle
	var head_motion := length * (0.006 * sin(TAU * breath_time / 1.5) * idle + 0.003 * sin(stride_phase) * gait_blend)
	var torso_rotation := deg_to_rad(4.0) * stride
	var offset := Vector2(0.0, -length * 0.006 * absf(sin(stride_phase)) * gait_blend)
	if compact_runner:
		# Counter-swing the shoulders and let the head lead slightly on
		# each step. Keep the weapon and body on the same transform.
		torso_rotation = -deg_to_rad(4.0) * stride
		offset = Vector2(length * 0.018 * absf(stride), length * 0.012 * stride)
		head_motion += length * 0.009 * absf(stride)
	var local_time := state_time * attack_speed
	var slash_on := false
	thrust = 0.0
	if state == "attack":
		var lunge := 0.0
		var twist := 0.0
		if local_time < 0.05:
			var t := clampf(local_time / 0.05, 0.0, 1.0)
			lunge = -0.025 * t
			twist = -5.0 * t
		elif local_time < 0.13:
			var t := clampf((local_time - 0.05) / 0.08, 0.0, 1.0)
			lunge = lerpf(-0.025, 0.12, t)
			twist = lerpf(-5.0, 25.0, t)
		elif local_time < 0.18:
			lunge = 0.12
			twist = 25.0
			slash_on = true
		elif local_time < 0.30:
			var t := clampf((local_time - 0.18) / 0.12, 0.0, 1.0)
			lunge = 0.12 * (1.0 - t)
			twist = 25.0 * (1.0 - t)
		thrust = twist / 25.0
		offset.x += forward * length * lunge
		torso_rotation += deg_to_rad(twist) * forward * (-1.0 if compact_runner else 1.0)
	elif state == "hurt":
		var t := clampf(state_time / 0.15, 0.0, 1.0)
		offset.x -= forward * length * 0.035 * sin(PI * t)
		var red := sin(PI * t)
		visual.modulate = Color(1.0, 1.0 - 0.65 * red, 1.0 - 0.65 * red, 1.0)
	else:
		visual.modulate = Color.WHITE
	if state == "death":
		var fall := clampf(state_time / 0.35, 0.0, 1.0)
		var ease := sin(fall * PI * 0.5)
		visual.rotation = base_visual_rotation + 0.35 * ease
		visual.position = base_visual_position + Vector2(-forward * length * 0.045 * ease, 0.0).rotated(base_visual_rotation) * visual.scale.x
		visual.modulate = Color(1.0 - 0.27 * ease, 1.0 - 0.27 * ease, 1.0 - 0.27 * ease, 1.0)
	else:
		visual.rotation = base_visual_rotation
		visual.position = base_visual_position
	if is_instance_valid(slash): slash.visible = slash_on
	_apply_pose(stride, torso_rotation, breathing, offset, head_motion)

func _apply_pose(stride: float, torso_rotation: float, breathing: float, offset: Vector2, head_motion: float) -> void:
	# The new sprites have one-piece legs tucked under the torso. Let
	# the trailing foot clear the head while the opposite foot comes forward.
	var reach := 0.075
	if compact_runner:
		reach = gait_reach(speed / run_speed)
	var foot_offset := Vector2(forward * length * reach * stride, 0.0)
	for i in range(foot_left.size()):
		foot_left[i].position = foot_left_positions[i] + foot_offset
	for i in range(foot_right.size()):
		foot_right[i].position = foot_right_positions[i] - foot_offset
	for i in range(upper.size()):
		var part := upper[i]
		part.position = (upper_positions[i] * breathing).rotated(torso_rotation) + offset
		part.rotation = upper_rotations[i] + torso_rotation
		part.scale = upper_scales[i] * breathing
		if part == head:
			part.position += Vector2(forward * head_motion, 0.0).rotated(torso_rotation)
			if compact_runner:
				# Two footfalls per cycle. Counter the shoulders to steady the gaze.
				var bob := -0.017 * cos(2.0 * stride_phase) * gait_blend
				part.position += (length * Vector2(bob, 0.022 * stride)).rotated(torso_rotation)
				part.rotation += deg_to_rad(3.0) * stride
