extends Node2D
## World coordinates and simulation time only. Pauses with the level.
const Smoke := preload("res://scripts/game/smoke_volume.gd")
const Glow := preload("res://scripts/game/grass_glow.gd")
const MISSILE := preload("res://assets/fx/missile.webp")
const FLIGHT := 0.68
const HOT := 72.0
const RADIUS := 130.0
const WARN := 1.30
const SENSOR := 88.0
const LINGER := 2.2
const REARM := 4.5
var enabled := true
var approach := Vector2.ZERO
var arriving := true
var entry := Vector2.ZERO
var age := 0.0
var active := false
var beam := Vector2.INF
var destination := Vector2.INF
var cooldown := 0.0
var scars := PackedVector2Array()
var ground := Node2D.new()
var shots: Array[Dictionary] = []
var glow := Glow.new()
var scatter := RandomNumberGenerator.new()
const SWEEP_SPEED := 85.0
var sectors := {}
var route: Array[int] = []
var last_sector := -1
var spotlight := GradientTexture2D.new()

func _ready() -> void:
	add_child(glow)
	ground.name = "StrikeScars"
	ground.show_behind_parent = true
	ground.draw.connect(_draw_scars)
	scatter.randomize()
	var falloff := Gradient.new()
	falloff.offsets = PackedFloat32Array([0.0, 0.64, 0.86, 0.91, 1.0])
	falloff.colors = PackedColorArray([Color("fffeeaae"), Color("fffce985"), Color("fffde869"), Color("fffef33a"), Color("fffff100")])
	spotlight.gradient = falloff
	spotlight.width = 256
	spotlight.height = 256
	spotlight.fill = GradientTexture2D.FILL_RADIAL
	spotlight.fill_from = Vector2(0.5, 0.5)
	spotlight.fill_to = Vector2(1, 0.5)
	Smoke.prepare()

func _site(level: Node2D) -> Vector2:
	# The light can cross walls. Visit every populated sector once per sweep.
	if sectors.is_empty():
		var extent := Vector2(level.data.width, level.data.height) * float(level.CELL)
		for region in level.walkable_regions:
			for cell in region:
				var point: Vector2 = level._cell_center(cell.x, cell.y)
				var uv: Vector2 = (point - level.ORIGIN) / extent
				var key := clampi(int(uv.x * 3), 0, 2) + 3 * clampi(int(uv.y * 3), 0, 2)
				if not sectors.has(key): sectors[key] = []
				sectors[key].append(point)
	if sectors.is_empty(): return level.player_pos
	if route.is_empty(): route.assign(sectors.keys())
	var index := scatter.randi_range(0, route.size() - 1)
	if route.size() > 1 and route[index] == last_sector:
		index = (index + 1) % route.size()
	last_sector = route[index]
	route.remove_at(index)
	var points: Array = sectors[last_sector]
	return points[scatter.randi_range(0, points.size() - 1)]

func enter(point: Vector2) -> void:
	z_index = 15
	arriving = true
	entry = point
	approach = Vector2.ZERO
	age = 0.0
	active = false
	beam = Vector2.INF
	destination = Vector2.INF
	cooldown = 0.0
	scars.clear()
	ground.queue_redraw()
	shots.clear()
	sectors.clear()
	route.clear()
	last_sector = -1
	glow.actors.clear()
	glow.queue_redraw()
	queue_redraw()

func plan_entrance(level: Node2D) -> void:
	# Keep the authored safe endpoint. Prefer the nearest outer passage,
	# but never approach through cover, including on flipped maps.
	var center: Vector2 = level.ORIGIN + Vector2(level.data.width,level.data.height) * level.CELL * 0.5
	var outward := (entry - center).normalized()
	var best := -INF
	for direction: Vector2 in [Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2.UP]:
		var lateral := direction.orthogonal() * 12.0
		for distance in [112.0, 96.0, 80.0, 64.0, 48.0, 32.0, 16.0]:
			var start: Vector2 = entry + direction * distance
			if not level.grid.is_in_boundsv(level._to_cell(start)): continue
			if level._solid(start) or not level._smooth_segment_clear(entry,start): continue
			var wide := true
			for offset: Vector2 in [lateral,-lateral]:
				if level._solid(entry+offset) or level._solid(start+offset) or not level._smooth_segment_clear(entry+offset,start+offset):
					wide = false
			var score: float = distance + direction.dot(outward)*32.0 + (120.0 if wide else 0.0)
			if score > best:
				best = score
				approach = start - entry
	ground.queue_redraw()

func tick(level: Node2D, dt: float, moved: bool) -> void:
	age += dt
	if arriving:
		ground.queue_redraw()
		# Only offset the art during the opening run. Input immediately takes over.
		var u := 1.0 if moved or level.attack_target16 >= 0 else smoothstep(0.0, 0.82, age)
		level.player_rig.position = level.player_pos + approach * (1.0 - u)
		level.player_rig.modulate.a = 1.0 if u >= 1.0 else smoothstep(0.0, 0.36, age)
		if is_instance_valid(level.player_health_anchor):
			level.player_health_anchor.position = level.player_rig.position + Vector2(-level.HEALTH_BAR_SIZE.x * 0.5, -76)
			level.player_health_anchor.modulate.a = smoothstep(0.6,1.0,u)
		if u < 1.0 and approach != Vector2.ZERO:
			level.player_face = (-approach).angle()
			level.player_rig.rotation = level.player_face + PI/2
			level.player_rig.set_moving(true)
		arriving = u < 1.0
	active = active or moved
	if age <= 1.55 + dt: queue_redraw()
	if not enabled or level.is_bonus_level: return
	queue_redraw()
	cooldown = maxf(0.0, cooldown - dt)
	if not beam.is_finite():
		beam = _site(level)
		destination = _site(level)
	var old := beam
	beam = beam.move_toward(destination, SWEEP_SPEED * dt)
	if beam.is_equal_approx(destination): destination = _site(level)
	# Scan continuously. Only contact locks a strike, and its target stays put.
	if active and shots.is_empty() and cooldown <= 0.0:
		var closest := old if old == beam else Geometry2D.get_closest_point_to_segment(level.player_pos, old, beam)
		if closest.distance_to(level.player_pos) <= SENSOR:
			shots.append({"point":Vector2(level.player_pos), "time":-WARN, "second":scatter.randf() < 0.5})
			cooldown = WARN + REARM
			level.strike_sound()
			return
	for i in range(shots.size() - 1, -1, -1):
		var shot := shots[i]
		var previous := float(shot.time)
		var t := previous + dt
		shot.time = t
		if previous < 0.0 and t >= 0.0:
			level.shake = maxf(level.shake, 7.0)
			level.strike_impact()
			scars.append(shot.point)
			if scars.size() > 32: scars.remove_at(0)
			ground.queue_redraw()
			if level.player_pos.distance_to(shot.point) <= RADIUS:
				level._damage_player(500.0)
			level.strike_enemies(shot.point, RADIUS)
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

func _draw_scars() -> void:
	if arriving and approach.length() >= 32.0:
		var forward := -approach.normalized()
		var side := forward.orthogonal()
		var start := entry + approach
		var alpha := 1.0 - smoothstep(0.48,0.82,age)
		for i in 3:
			var point := start + forward * (4.0 + i * minf(14.0,approach.length()*0.25))
			_draw_pass_mark(point,forward,side,alpha)
	for p in scars:
		for j in 6:
			ground.draw_circle(p, 98.0 - j * 10, Color(0.095,0.054,0.03,0.14))
		for j in 13:
			var d := Vector2.from_angle(j * 2.4 + p.x)
			var bend := p + d.rotated(0.12) * 66.0
			var tip := p + d * (91.0 + 21.0 * sin(j * 3.7))
			ground.draw_polyline(PackedVector2Array([p + d * 30, bend, tip]), Color(0.08,0.04,0.02,0.68), 2.4, true)
			ground.draw_line(bend, bend + d.rotated(-0.7)*19, Color(0.12,0.07,0.04,0.55), 1.6, true)
			ground.draw_circle(tip + d * 7, 3.0 + sin(j), Color(0.14,0.1,0.08,0.48))

func _draw_pass_mark(point: Vector2, forward: Vector2, side: Vector2, alpha: float) -> void:
	var points := PackedVector2Array([point-side*10,point+forward*6,point+side*10])
	ground.draw_polyline(points,Color(0.02,0.16,0.24,0.75*alpha),6.0,true)
	ground.draw_polyline(points,Color(0.45,0.97,1.0,alpha),3.0,true)


func _draw() -> void:
	if beam.is_finite():
		var radius := SENSOR / 0.89
		var color := Color.WHITE if cooldown <= 0.0 else Color(0.65, 0.8, 1.0, 0.32)
		draw_texture_rect(spotlight, Rect2(beam - Vector2.ONE * radius, Vector2.ONE * 2.0 * radius), false, color)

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
		if t < -FLIGHT: return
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
	var h := maxf(-t, 0.0) * (954.0 / FLIGHT)
	var nose := p + axis * h
	var trail := 1.0 - smoothstep(0.02, 1.15, t)
	if trail > 0:
		for i in range(32, 0, -1):
			var v := i / 32.0
			var q := nose + axis * (72.0 + v * 980.0) + Vector2(sin(i * 15.2) * v * 22.0, 0)
			var r := 15.0 + v * 92.0 + maxf(0,t) * 25.0
			Smoke.puff(self,q,r*1.55,i*2.4+t,Color(0.48,0.46,0.45,0.92 * trail))
	if t < 0:
		draw_set_transform(nose, axis.angle() + PI / 2)
		draw_texture_rect(MISSILE, Rect2(-19,-88,38,88),false)
		for i in 6: draw_circle(Vector2(0,-88), 36 - i * 5, Color(1,0.39,0.04,0.18))
		draw_circle(Vector2(0,-88), 10, Color.WHITE)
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
