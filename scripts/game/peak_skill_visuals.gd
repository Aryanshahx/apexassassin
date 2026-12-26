extends Node2D
## A world-space top layer keeps smoke, the moving projectile and the red target
## visible over cover. This node is cosmetic; game rules remain in level.gd.
var level: Node2D

func setup(owner: Node2D) -> void:
	level = owner
	name = "PeakSkillVisuals"
	z_index = 500

func _draw() -> void:
	if not is_instance_valid(level):
		return
	for cloud: Dictionary in level.peak_smoke:
		var centre: Vector2 = cloud.pos
		var fade: float = minf(1.0, float(cloud.t) / 0.7)
		var radius: float = level.PEAK_SMOKE_RADIUS
		draw_circle(centre, radius, Color(0.55, 0.64, 0.65, 0.22 * fade))
		for i in range(7):
			var angle: float = TAU * float(i) / 7.0 + float(level.elapsed) * 0.15
			var p := centre + Vector2.from_angle(angle) * radius * 0.48
			draw_circle(p, radius * 0.46, Color(0.78, 0.84, 0.84, 0.25 * fade))
		draw_circle(centre, radius * 0.49, Color(0.88, 0.91, 0.91, 0.24 * fade))
	for flight: Dictionary in level.peak_flights:
		var ratio := clampf(float(flight.t) / float(flight.duration), 0.0, 1.0)
		var from: Vector2 = flight.from
		var destination: Vector2 = flight.to
		var point := from.lerp(destination, ratio) + Vector2.UP * sin(PI * ratio) * 42.0
		draw_circle(point + Vector2(0, 2), 9, Color(0.05, 0.08, 0.08, 0.8))
		draw_circle(point, 7, Color("a9c779") if flight.kind == "grenade" else Color("b8d0d4"))
	if not level.peak_armed.is_empty():
		var target: Vector2 = level.peak_target
		var valid: bool = level._peak_target_valid(target)
		var red := Color(1.0, 0.12, 0.16, 0.95 if valid else 0.56)
		draw_line(level.player_pos, target, Color(1.0, 0.16, 0.18, 0.48), 2.0)
		draw_circle(target, 23.0, Color(1.0, 0.1, 0.12, 0.18))
		draw_arc(target, 23.0, 0, TAU, 40, red, 4.0)
		draw_line(target + Vector2(-33, 0), target + Vector2(-9, 0), red, 3.0)
		draw_line(target + Vector2(9, 0), target + Vector2(33, 0), red, 3.0)
		draw_line(target + Vector2(0, -33), target + Vector2(0, -9), red, 3.0)
		draw_line(target + Vector2(0, 9), target + Vector2(0, 33), red, 3.0)
		draw_circle(target, 4.0, red)
