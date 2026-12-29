extends Node2D
## World coordinates and simulation time only. Pauses with the level.
const RADIUS := 130.0
const WARN := 1.45
const GAP := 1.38
const LINGER := 2.2
const PERIOD := 25.0
var arriving := true
var entry := Vector2.ZERO
var age := 0.0
var active := false
var next := 11.5
var shots: Array[Dictionary] = []
var glows: Array[Vector2] = []
var hidden_player := false

func enter(point: Vector2) -> void:
	z_index = 15
	arriving = true
	entry = point
	age = 0.0
	active = false
	next = 11.5
	shots.clear()
	glows.clear()
	queue_redraw()

func tick(level: Node2D, dt: float, moved: bool) -> void:
	age += dt
	if arriving:
		# Only offset the art during the opening run. Input immediately takes over.
		var u := 1.0 if moved or level.attack_target16 >= 0 else smoothstep(0.0, 0.82, age)
		level.player_rig.position = level.player_pos + Vector2.DOWN * (1.0 - u) * 67.0
		level.player_rig.modulate.a = 1.0 if u >= 1.0 else smoothstep(0.0, 0.36, age)
		if is_instance_valid(level.player_health_anchor): level.player_health_anchor.modulate.a = smoothstep(0.6,1.0,u)
		if u < 1.0: level.player_rig.set_moving(true)
		arriving = u < 1.0
	active = active or moved
	if age <= 1.55 + dt or not glows.is_empty(): queue_redraw()
	if not active or level.is_bonus_level: return
	next -= dt
	if next <= 0.0:
		var until_start := next + dt
		shots.append({"point": level.player_pos, "time": -WARN - until_start, "second": false})
		shots.append({"point": Vector2.ZERO, "time": -WARN - GAP - until_start, "second": true})
		next += PERIOD
	if shots.is_empty(): return
	queue_redraw()
	for i in range(shots.size() - 1, -1, -1):
		var shot := shots[i]
		var previous := float(shot.time)
		var t := previous + dt
		shot.time = t
		if previous < -WARN and t >= -WARN: shot.point = level.player_pos
		if previous < 0.0 and t >= 0.0:
			level.shake = maxf(level.shake, 7.0)
			level.strike_sound()
			if level.player_pos.distance_to(shot.point) <= RADIUS:
				level._damage_player(500.0)
				if level.finished: return
		if t >= LINGER: shots.remove_at(i)

func sync_glows(level: Node2D) -> void:
	var had := not glows.is_empty()
	glows.clear()
	hidden_player = level.in_grass(level.player_pos)
	if hidden_player: glows.append(level.player_pos)
	for g in level.guards:
		if g.alive and level.in_grass(g.pos): glows.append(g.pos)
	if had or not glows.is_empty(): queue_redraw()

func _ring(p: Vector2, radius: float, color: Color, power: float) -> void:
	for width in [17.0, 9.0, 4.0]:
		draw_arc(p, radius, 0, TAU, 64, Color(color, power * 3.8 / width), width, true)
	draw_arc(p, radius, 0, TAU, 64, Color(Color.WHITE, power * 0.9), 1.7, true)

func _draw() -> void:
	if age > 0.69 and age < 1.5:
		var u := clampf((age - 0.74) / 0.57, 0.0, 1.0)
		var power := smoothstep(0.69, 0.83, age) * (1.0 - smoothstep(1.26, 1.5, age))
		_ring(entry, 44.0 + 530.0 * pow(1.0 - u, 2.6), Color("00baff"), power)
	for i in glows.size():
		var hero := hidden_player and i == 0
		_ring(glows[i], 36.0 if hero else 31.0, Color("38ffbb") if hero else Color("ff6339"), 0.71 + 0.16 * sin(age * 5.0))
	for shot in shots:
		if shot.time >= -WARN: _strike(shot.point, shot.time, -1.0 if shot.second else 1.0)

func _strike(p: Vector2, t: float, side: float) -> void:
	if t < 0:
		var light := Color("ff3935").lerp(Color.WHITE, 0.5 + 0.5 * cos((t + 0.75) * TAU))
		for i in 5: draw_circle(p, RADIUS - i * 3.0, Color(light, 0.17))
		_ring(p, RADIUS, light, 0.86)
		if t < -0.53: return
	else:
		var fade := 1.0 - smoothstep(1.1, LINGER, t)
		for i in 6: draw_circle(p, RADIUS * (1.0 - i * 0.11), Color(0.08,0.055,0.04,0.23 * fade))
	var axis := Vector2(side * 0.09, -1.0).normalized()
	var h := maxf(-t, 0.0) * 1800.0
	var nose := p + axis * h
	var trail := 1.0 - smoothstep(0.02, 1.15, t)
	if trail > 0:
		for i in range(32, 0, -1):
			var v := i / 32.0
			var q := nose + axis * (38.0 + v * 980.0) + Vector2(sin(i * 15.2) * v * 22.0, 0)
			var r := 15.0 + v * 92.0 + maxf(0,t) * 25.0
			draw_circle(q, r, Color(0.18,0.16,0.16,0.57 * trail))
			draw_circle(q - Vector2.ONE * r * 0.19, r * 0.82, Color(0.43,0.42,0.41,0.55 * trail))
	if t < 0:
		draw_set_transform(nose, axis.angle() + PI / 2)
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(-9,-18),Vector2(-12,-51),Vector2(12,-51),Vector2(9,-18)]), Color("9c1d13"))
		draw_line(Vector2(2,-14),Vector2(2,-47),Color("ffb348"),6)
		for i in 6: draw_circle(Vector2(0,-52), 36 - i * 5, Color(1,0.39,0.04,0.18))
		draw_circle(Vector2(0,-52), 10, Color.WHITE)
		draw_set_transform(Vector2.ZERO)
		return
	var burst := 1.0 - smoothstep(0.05, 0.48, t)
	var spread := 1.0 - exp(-7.0 * t)
	if burst > 0:
		draw_circle(p, RADIUS * spread, Color(1,0.24,0.01,burst))
		draw_circle(p, RADIUS * spread * 0.73, Color(1,0.93,0.60,burst))
		_ring(p, RADIUS * spread, Color("ff993c"), burst)
	var smoke := smoothstep(0.0,0.22,t) * (1.0 - smoothstep(0.40,LINGER,t))
	for i in 38:
		var d := Vector2.from_angle(i * 2.4)
		var q := p + d * (0.34 + (i % 9) * 0.09) * RADIUS * spread - Vector2(0,t * 27)
		var r := 15.0 + (i % 6) * 3 + t * 13
		draw_circle(q,r,Color(0.19,0.17,0.16,0.75 * smoke))
		draw_circle(q - Vector2.ONE * r * 0.2,r * 0.82,Color(0.65,0.63,0.61,0.62 * smoke))
		if i % 2 == 0: draw_line(q, q + d * 18, Color(1,0.68,0.20,burst),3)
