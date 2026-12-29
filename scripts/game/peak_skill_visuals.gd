extends Node2D
const Smoke := preload("res://scripts/game/smoke_volume.gd")
## Cosmetic world-space effects. Collision, damage and timers stay in level.gd.
# These exact textures also appear on the weapon screen and the in-level HUD.
const GRENADE := preload("res://assets/ui/reference_selection4/grenade_reference.png")
const SMOKE := preload("res://assets/ui/reference_selection4/smoke_reference.png")
var level: Node2D

func setup(owner: Node2D) -> void:
	level = owner
	name = "PeakSkillVisuals"
	z_index = 500

func _draw() -> void:
	if not is_instance_valid(level):
		return
	for cloud: Dictionary in level.peak_smoke:
		_draw_smoke(cloud)
	for flight: Dictionary in level.peak_flights:
		_draw_flight(flight)
	for blast: Dictionary in level.peak_explosions:
		_draw_blast(blast)

func _draw_smoke(cloud: Dictionary) -> void:
	var centre: Vector2 = cloud.pos
	var left := maxf(0.0, float(cloud.t))
	var age := maxf(0.0, float(level.PEAK_SMOKE_SECONDS) - left)
	var fade := minf(1.0, left / 0.8)
	var grow := 0.40 + 0.60 * smoothstep(0.0, 0.48, age)
	var radius: float = float(cloud.get("radius", level.PEAK_SMOKE_RADIUS)) * grow
	# Interleaved lit and shaded lobes rise, expand and turn at different speeds.
	for i in 16:
		var phase := i * 2.4
		var drift := age * (0.12 if i % 2 == 0 else -0.08)
		var offset := Vector2.from_angle(phase + drift) * (0.52 if i < 10 else 0.24)
		offset.y -= sin(phase + age * 1.6) * 0.06
		var size := radius * (0.63 + 0.07 * sin(age * 1.7 + phase))
		var shade := Color("66727e") if i < 6 else Color("e5eced") if i < 12 else Color("ffffff")
		Smoke.puff(self, centre + offset * radius, size, phase + drift * 3.0, Color(shade,0.69 * fade))

func _draw_flight(flight: Dictionary) -> void:
	var ratio := clampf(float(flight.t) / float(flight.duration), 0.0, 1.0)
	var start: Vector2 = flight.from
	var destination: Vector2 = flight.to
	var ground := start.lerp(destination, ratio)
	var point := ground + Vector2.UP * sin(PI * ratio) * 42.0
	draw_circle(ground + Vector2(0, 3), 9.0 - sin(PI * ratio) * 3.0, Color(0.05, 0.08, 0.08, 0.35))
	for i in range(1, 5):
		var earlier := maxf(0.0, ratio - float(i) * 0.035)
		var trail := start.lerp(destination, earlier) + Vector2.UP * sin(PI * earlier) * 42.0
		draw_circle(trail, 3.5 - float(i) * 0.45, Color(0.90, 0.95, 0.75, 0.30 - float(i) * 0.05))
	var is_smoke := String(flight.kind) == "smoke"
	# The smoke canister remains visible during its flight only.
	var spin := TAU * sin(PI * ratio) if is_smoke else ratio * TAU * 1.5
	draw_set_transform(point, spin, Vector2.ONE)
	if is_smoke:
		draw_texture_rect(SMOKE, Rect2(Vector2(-16, -20), Vector2(32, 40)), false)
	else:
		draw_texture_rect(GRENADE, Rect2(Vector2(-16, -18), Vector2(32, 37)), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_blast(blast: Dictionary) -> void:
	var centre: Vector2 = blast.pos
	var duration := maxf(0.001, float(blast.max))
	var t := clampf(1.0 - float(blast.t) / duration, 0.0, 1.0)
	var fade := 1.0 - t
	var radius: float = float(blast.get("radius", level.PEAK_BLAST_RADIUS))
	var shock := radius * (0.18 + 0.82 * minf(1.0, t * 2.0))
	# Expanding pressure ring, fireball, sparks and rising dust; these are
	# cosmetic and do not change the existing cover-blocked damage calculation.
	draw_circle(centre, shock, Color(1.0, 0.43, 0.08, 0.17 * fade))
	draw_arc(centre, shock, 0.0, TAU, 56, Color(1.0, 0.73, 0.31, 0.82 * fade), 5.0 * fade + 1.0, true)
	draw_arc(centre, shock * 0.83, 0.0, TAU, 48, Color(1.0, 0.32, 0.07, 0.44 * fade), 3.0, true)
	for i in range(12):
		var angle := TAU * float(i) / 12.0 + 0.13
		var spread := radius * (0.12 + 0.54 * t) * (0.75 + 0.1 * float(i % 4))
		var p := centre + Vector2.from_angle(angle) * spread + Vector2.UP * radius * t * 0.13
		var size := radius * (0.14 + 0.13 * t) * (1.0 - 0.30 * t)
		Smoke.puff(self, p, size * 2.6, angle + t, Color(0.52,0.46,0.41,0.85 * fade))
		draw_circle(p, size, Color(0.95, 0.30 + 0.18 * float(i % 3), 0.05, 0.60 * fade))
		draw_circle(p + Vector2(-size * 0.12, -size * 0.15), size * 0.58, Color(1.0, 0.77, 0.23, 0.65 * fade * fade))
	for i in range(20):
		var angle := TAU * float(i) / 20.0 + float(i % 3) * 0.05
		var dir := Vector2.from_angle(angle)
		var dist := radius * t * (0.45 + 0.14 * float(i % 5))
		var p := centre + dir * dist
		draw_line(p, p - dir * (5.0 + 13.0 * fade), Color(1.0, 0.83, 0.38, 0.9 * fade), 2.0 + float(i % 2), true)
	if t < 0.30:
		var flash := (1.0 - t / 0.30)
		draw_circle(centre, radius * (0.22 + t * 0.8), Color(1.0, 0.98, 0.79, flash * 0.82))
