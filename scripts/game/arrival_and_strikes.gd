extends Node2D
## World coordinates and simulation time only. Pauses with the level.
const Smoke := preload("res://scripts/game/smoke_volume.gd")
const Glow := preload("res://scripts/game/grass_glow.gd")
const HOT := 72.0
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
var glow := Glow.new()
var scatter := RandomNumberGenerator.new()
var previous_site := Vector2.INF

func _ready() -> void:
	add_child(glow)
	scatter.randomize()
	Smoke.prepare()

func _site(level: Node2D) -> Vector2:
	var region := int(level.region_by_cell.get(level._to_cell(level.player_pos), -1))
	if region < 0:
		for i in level.walkable_regions.size():
			if region < 0 or level.walkable_regions[i].size() > level.walkable_regions[region].size(): region = i
	if region < 0: return level.player_pos
	var cells: Array = level.walkable_regions[region]
	if cells.is_empty(): return level.player_pos
	var first := scatter.randi_range(0, cells.size()-1)
	for i in cells.size():
		var cell: Vector2i = cells[(first + i) % cells.size()]
		var pos: Vector2 = level._cell_center(cell.x,cell.y)
		if pos.distance_to(previous_site) > RADIUS and not level._solid(pos):
			previous_site = pos
			return pos
	return level.player_pos

func enter(point: Vector2) -> void:
	z_index = 15
	arriving = true
	entry = point
	age = 0.0
	active = false
	next = 11.5
	shots.clear()
	previous_site = Vector2.INF
	glow.actors.clear()
	glow.queue_redraw()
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
	if age <= 1.55 + dt: queue_redraw()
	if not active or level.is_bonus_level: return
	next -= dt
	if next <= 0.0:
		var until_start := next + dt
		for i in 2:
			var site := _site(level)
			var start := site + Vector2.from_angle(scatter.randf_range(0,TAU)) * 180.0
			var bounds := Rect2(level.ORIGIN,Vector2(level.data.width,level.data.height) * float(level.CELL))
			start = start.clamp(bounds.position,bounds.end)
			shots.append({"point":start,"start":start,"site":site,"time":-WARN - i * GAP - until_start,"second":i == 1})
		next += PERIOD
	if shots.is_empty(): return
	queue_redraw()
	for i in range(shots.size() - 1, -1, -1):
		var shot := shots[i]
		var previous := float(shot.time)
		var t := previous + dt
		shot.time = t
		# The beam sweeps for 0.65 seconds and holds still for the final 0.8.
		shot.point = Vector2(shot.start).lerp(shot.site, smoothstep(-WARN,-0.8,t))
		if previous < 0.0 and t >= 0.0:
			level.shake = maxf(level.shake, 7.0)
			level.strike_sound()
			if level.player_pos.distance_to(shot.point) <= RADIUS:
				level._damage_player(500.0)
				if level.finished: return
		for pulse in [0.65, 1.30]:
			if previous < pulse and t >= pulse and level.player_pos.distance_to(shot.point) <= HOT:
				level._damage_player(75.0)
				if level.finished: return
		if t >= LINGER: shots.remove_at(i)

func sync_glows(level: Node2D) -> void:
	glow.sync(level,age)

func _ring(p: Vector2, radius: float, color: Color, power: float) -> void:
	for width in [17.0, 9.0, 4.0]:
		draw_arc(p, radius, 0, TAU, 64, Color(color, power * 3.8 / width), width, true)
	draw_arc(p, radius, 0, TAU, 64, Color(Color.WHITE, power * 0.9), 1.7, true)

func _draw() -> void:
	if age > 0.69 and age < 1.5:
		var u := clampf((age - 0.74) / 0.57, 0.0, 1.0)
		var power := smoothstep(0.69, 0.83, age) * (1.0 - smoothstep(1.26, 1.5, age))
		_ring(entry, 44.0 + 530.0 * pow(1.0 - u, 2.6), Color("00baff"), power)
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
		var heat := 1.0 - smoothstep(1.3,1.62,t)
		if heat > 0.0:
			draw_circle(p,HOT,Color(1,0.23,0.02,0.26 * heat))
			for i in 24:
				var coal := p + Vector2.from_angle(i * 2.4) * HOT * sqrt(float(i)/24.0)
				draw_line(coal,coal + Vector2(2,-8),Color(1,0.48,0.06,heat * (0.68 + 0.3 * sin(t*16+i))),3)
	var axis := Vector2(side * 0.09, -1.0).normalized()
	var h := maxf(-t, 0.0) * 1800.0
	var nose := p + axis * h
	var trail := 1.0 - smoothstep(0.02, 1.15, t)
	if trail > 0:
		for i in range(32, 0, -1):
			var v := i / 32.0
			var q := nose + axis * (38.0 + v * 980.0) + Vector2(sin(i * 15.2) * v * 22.0, 0)
			var r := 15.0 + v * 92.0 + maxf(0,t) * 25.0
			Smoke.puff(self,q,r*1.55,i*2.4+t,Color(0.48,0.46,0.45,0.92 * trail))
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
		Smoke.puff(self,q,r*1.95,i*2.4 + t * sin(i),Color(0.74,0.69,0.64,0.76 * smoke))
		if i % 2 == 0: draw_line(q, q + d * 18, Color(1,0.68,0.20,burst),3)
