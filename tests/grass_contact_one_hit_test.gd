extends SceneTree
const WholeGrass := preload("res://tests/whole_grass_helper.gd")
## Run with isolated synthetic XDG data. No player's saves or audio are changed.
const Choice := preload("res://scripts/game/ten_character_selection.gd")
const Player := preload("res://scripts/game/ten_character_player.gd")
const Fixture := preload("res://tests/v65_test_fixtures.gd")
var checks := 0
var failures := 0

func _init() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", message)

func _run() -> void:
	var gs = root.get_node("GameState")
	gs.sound_enabled = false
	gs.haptics_enabled = false
	var Level = load("res://scripts/game/level.gd")
	var layouts := {}
	var grouped_patches := 0
	var full_tiles := 0
	for n in range(1, 101):
		var map = Level.new()
		map._load_level(n)
		map._build_grid()
		map._build_walkable_regions()
		var blockers: Array = map.blocking_rects.duplicate()
		map._build_grass()
		var region: int = int(map.region_by_cell.get(map._to_cell(map.player_pos), -1))
		check(map.grass_groups.size() >= 2 and map.grass_groups.size() <= 3, "level %d has two or three connected grass spots" % n)
		check(not map.in_grass(map.player_pos), "level %d spawn is not suddenly concealed" % n)
		var group_tile_total := 0
		for group: Dictionary in map.grass_groups:
			grouped_patches += 1
			layouts[group.layout] = int(layouts.get(group.layout, 0)) + 1
			var tiles: Array = group.tiles
			var cells: Array = group.cells
			group_tile_total += tiles.size()
			check(WholeGrass.valid_group(group) and tiles.size() in [12,24,64] and tiles.size() == cells.size(), "level %d group contains complete four-tile grass units" % n)
			var tile_ok := true
			var navigable_guard_tile := false
			for i in range(tiles.size()):
				var tile: Rect2 = tiles[i]
				var cell: Vector2i = cells[i]
				full_tiles += 1
				if tile.size != Vector2.ONE * map.GRASS_TILE or not map.in_grass(tile.get_center()): tile_ok = false
				if int(map.region_by_cell.get(map._to_cell(tile.get_center()), -2)) != region and not WholeGrass.covered_by_prop(map,tile.get_center()): tile_ok = false
				for obstacle: Rect2 in map.wall_rects:
					if obstacle.intersects(tile, false): tile_ok = false
				var nav_cell: Vector2i = map._to_cell(tile.get_center())
				if map.guard_grid.is_in_boundsv(nav_cell) and not map.guard_grid.is_point_solid(nav_cell):
					navigable_guard_tile = true
			check(tile_ok, "level %d group has full tiles on reachable floor or under props, clear of walls" % n)
			check(navigable_guard_tile, "level %d grass group offers a guard-traversable tile" % n)
			# Patches can be offset from the navigation grid. Tile centres on a
			# grid boundary can round into nonconsecutive cells (level 33 is a
			# real example), even though the tile rectangles actually touch.
			# Check physical edge connectivity directly rather than using nav IDs.
			var visited := {0:true}
			var queue: Array[int] = [0]
			while not queue.is_empty():
				var current: Rect2 = tiles[queue.pop_front()]
				for neighbour in range(tiles.size()):
					if not visited.has(neighbour) and WholeGrass.shares_edge(current, tiles[neighbour]):
						visited[neighbour] = true
						queue.append(neighbour)
			check(visited.size() == tiles.size(), "level %d grass group is physically connected" % n)
		check(group_tile_total == map.grass_rects.size(), "level %d has no standalone grass tiles" % n)
		check(map.blocking_rects == blockers, "level %d grass never changes collision" % n)
		var first: Array = map.grass_rects.duplicate()
		map._build_grass()
		check(first == map.grass_rects, "level %d grass is repeatable" % n)
		map.free()
	check(layouts.size() >= 2, "grass uses compact open and prop-edge square layouts")
	check(is_equal_approx(Level.GRASS_TILE * 2.0, 64.0), "four complete grass tiles form a 64-unit crate-sized block")
	check(full_tiles >= 1000, "two or three compact grass spots remain in every level")
	print("GROUPED GRASS: ", grouped_patches, " groups, ", full_tiles, " complete tiles in 100 levels; layouts ", layouts)

	gs.selected_assassin = "ronin"
	gs.selected_knife = "standard"
	gs.upgrades = {"speed": 0, "health": 0, "damage": 0}
	gs.start_level(100)
	await process_frame
	await process_frame
	var lv = current_scene
	lv.set_physics_process(false)
	var by_type := {}
	for guard: Dictionary in lv.guards:
		if not by_type.has(guard.variant): by_type[guard.variant] = guard
	check(by_type.size() == 12, "all twelve real enemy types spawn at level 100")
	if by_type.size() != 12:
		quit(1)
		return
	for kind in by_type:
		var base: float = lv.ENEMY_PROFILES[kind].interval
		check(is_equal_approx(by_type[kind].speed, lv.ENEMY_PROFILES[kind].speed * 1.68), kind + " runs 20 percent faster")
		check(is_equal_approx(by_type[kind].shot_interval, base * 0.92 / (1.30 * 1.40)), kind + " level 100 uses the increased fire rate")
	var fx = lv.arrival_fx
	check(not fx.enabled, "level 100 falls between scanner levels 98 and 101")
	# Exercise scanner mechanics in the full enemy roster fixture.
	fx.enabled = true
	fx.enter(lv.player_pos)
	var visited_sectors := {}
	for step in 9:
		fx._site(lv)
		visited_sectors[fx.last_sector] = true
	check(visited_sectors.size() == 9, "the moving light visits all nine sectors before repeating")
	fx.enter(lv.player_pos)
	lv._update_camera(1.0)
	var wide_scale: float = lv.cam_scale
	fx.tick(lv, 15.0, false)
	lv._update_camera(1.0)
	check(lv.cam_scale > wide_scale and fx.beam.is_finite(), "camera settles and scanner moves before first input")
	check(root.get_node("Sfx").streams.get("airstrike") is AudioStreamMP3, "airstrike MP3 imported")
	check(fx.shots.is_empty(), "idle spawn never starts a strike")
	var spawn: Vector2 = lv.player_pos
	var health: float = lv.player_hp
	fx.beam = spawn + Vector2(250,0)
	fx.destination = spawn + Vector2(400,0)
	fx.tick(lv, 0.25, true)
	check(is_equal_approx(fx.beam.x, spawn.x + 271.25) and fx.shots.is_empty(), "spotlight roams without timed missile fire")
	lv.player_pos = fx.beam
	var site: Vector2 = lv.player_pos
	fx.tick(lv, 0.02, true)
	check(fx.shots.size() == 1 and fx.shots[0].point == site, "entering the beam marks the contact point")
	lv.player_pos = spawn
	fx.tick(lv, 1.31, false)
	check(lv.player_hp == health and fx.scars.has(site), "escaping avoids impact and leaves a crater")
	fx.tick(lv, 4.6, false)
	fx.beam = spawn
	fx.tick(lv, 0.02, true)
	fx.tick(lv, 1.31, false)
	check(lv.player_hp == health - 500.0, "a new contact hits once after warning")
	lv.invuln = 0.0
	fx.tick(lv, 0.7, false)
	check(lv.player_hp == health - 575.0, "hot ground damages a player who stays")
	lv.player_pos = site
	lv.invuln = 0.0
	fx.tick(lv, 2.3, false)
	check(fx.shots.is_empty() and fx.scars.size() == 2 and lv.player_hp == health - 575.0, "leaving avoids further damage and both scars persist")
	lv.player_pos = spawn
	lv.player_hp = health
	lv.invuln = 0.0
	lv.damage_taken = 0
	lv.shake = 0.0
	fx.enter(spawn)
	var origin: Vector2 = Fixture.open_arena(lv)
	lv.player_pos = origin
	var bend: PackedVector2Array = lv._rounded_path(PackedVector2Array([origin + Vector2(80,0),origin + Vector2(80,80)]))
	check(bend.size() > 12 and bend[-1] == origin + Vector2(80,80), "route bends smoothly and preserves its destination")
	var g: Dictionary = by_type.guard
	lv.guards.clear()
	lv.guards.append(g)
	g.pos = origin
	g.face = 0.0
	g.speed = 0.0
	g.vision = 300.0
	g.state = lv.GState.PATROL
	g.alive = true
	g.sees_player = false
	g.touching_player = false
	g.shot_lock = 0.0
	g.shoot = 0.0
	g.wait = 100.0
	g.path.clear()
	g.shots_fired = 0
	lv.grass_rects.clear()
	lv.grass_rects.append(Rect2(origin - Vector2(90, 90), Vector2(360, 200)))
	lv.player_pos = origin + Vector2(160, 0)
	lv.bullets.clear()
	for i in range(10): lv._update_guards(0.1)
	check(lv.in_grass(lv.player_pos) and not g.sees_player and g.state == lv.GState.PATROL, "flashlight and vision cannot spot a hidden player")
	check(lv.bullets.is_empty() and not lv._fire(g), "direct fire cannot target a concealed non-contact player")
	g.state = lv.GState.ALERT
	g.chase_left = 3.0
	g.last_seen = origin + Vector2(65, 65)
	var last_known: Vector2 = g.last_seen
	lv.player_pos = origin + Vector2(180, 0)
	lv._update_guards(0.1)
	check(not g.sees_player and g.last_seen.is_equal_approx(last_known), "already-alerted guard cannot live-track hidden motion")

	g.speed = 68.0
	g.pos = origin
	g.last_seen = origin
	g.path.clear()
	for step in 12: lv._update_guards(1.0 / 60.0)
	check(g.pos.distance_to(origin) > 6.0 and not g.sees_player, "guard sweeps grass after reaching the old sighting")
	g.state = lv.GState.SEARCH
	g.search_t = 1.0
	var sweep_start: Vector2 = g.pos
	for step in 12: lv._update_guards(1.0 / 60.0)
	check(g.pos.distance_to(sweep_start) > 5.0, "searching guards keep walking in grass")
	g.pos = origin
	g.speed = 0.0
	g.path.clear()
	# Real body overlap exposes a player even inside the grass.
	g.state = lv.GState.PATROL
	g.sees_player = false
	g.touching_player = false
	g.shot_lock = 0.0
	g.shoot = 99.0
	g.face = PI
	g.shots_fired = 0
	var touch_radius: float = lv.PLAYER_HIT_RADIUS + lv.GUARD_TOUCH_RADIUS * absf(g.rig.scale.x)
	lv.player_pos = origin + Vector2(touch_radius - 1.0, 0)
	lv.bullets.clear()
	check(lv._guard_touches_player(g), "actual body footprints overlap without a wall")
	lv._update_guards(0.016)
	fx.sync_glows(lv)
	check(fx.glow.actors.has(lv.player_rig) and fx.glow.actors.has(g.rig), "grass glow follows the two actual rigs")
	check(g.shots_fired == 0, "grass contact starts the reaction pause")
	for tick in range(16): lv._update_guards(0.016) # First tick after 250 ms of reaction.
	check(g.sees_player and g.shots_fired == 1, "a guard fires after sustained contact in grass")
	lv._update_stealth_hud()
	check(lv.status_label.text == "SPOTTED!", "HUD reflects exposure on contact")
	lv.bullets.clear()
	g.shot_lock = 0.0
	g.shoot = 0.0
	g.shots_fired = 0
	var grazing_pos: Vector2 = lv.player_pos
	lv.player_pos = g.pos
	lv._update_guards(0.016)
	check(g.sees_player and g.shots_fired == 1, "a guard directly on the player fires inside grass")
	lv.bullets.clear()
	g.state = lv.GState.PATROL
	g.sees_player = false
	g.touching_player = false
	g.shots_fired = 0
	g.shot_lock = 0.0
	lv.player_pos = grazing_pos
	lv.grass_rects.clear()
	fx.sync_glows(lv)
	check(fx.glow.actors.is_empty(), "leaving grass clears both glows")
	g.face = PI
	lv._update_guards(0.016)
	check(not g.sees_player and lv.bullets.is_empty() and not lv._fire(g), "rear contact cannot trigger a reflex shot")
	g.face = 0.0
	lv._update_guards(0.016)
	check(g.shots_fired == 0, "open contact also pauses")
	for tick in range(16): lv._update_guards(0.016) # First tick after 250 ms of reaction.
	check(g.sees_player and g.shots_fired == 1 and lv.bullets.size() == 1, "front contact remains dangerous on open ground")
	lv.player_hp = 2000.0
	lv.invuln = 0.0
	var damage: float = float(g.shot_damage)
	lv._update_bullets(0.05)
	check(is_equal_approx(lv.player_hp, 2000.0 - damage), "contact uses the real projectile and health damage path")
	for i in range(4): lv._update_guards(0.02)
	check(g.shots_fired == 1, "holding contact respects the enemy shot interval")
	lv.player_pos = origin + Vector2(touch_radius + 5.0, 0)
	lv._update_guards(0.02)
	check(not g.touching_player and g.sees_player, "leaving contact on open ground retains sight")
	lv.player_pos = origin + Vector2(touch_radius - 1.0, 0)
	lv._update_guards(0.02)
	check(g.shots_fired == 1, "separating and retouching cannot bypass shot cooldown")
	lv._update_guards(float(g.shot_interval) + 0.05)
	check(g.shots_fired == 2, "continued contact fires again when the cooldown expires")

	# A thin wall between overlapping footprints prevents false body contact.
	g.state = lv.GState.PATROL
	g.sees_player = false
	g.touching_player = false
	g.shot_lock = 0.0
	g.shoot = 0.0
	g.wait = 100.0
	g.face = 0.0
	lv.player_pos = origin + Vector2(20, 0)
	lv.blocking_rects.append(Rect2(origin + Vector2(9, -12), Vector2(2, 24)))
	lv.bullets.clear()
	check(not lv._guard_touches_player(g) and not lv._fire(g), "wall blocks contact and direct shots even at overlapping radii")
	lv._update_guards(0.016)
	check(g.state == lv.GState.PATROL and not g.sees_player and lv.bullets.is_empty(), "no contact alert or shot through a wall")
	lv.blocking_rects.clear()
	lv.grass_rects.append(Rect2(origin - Vector2(90, 90), Vector2(360, 200)))
	# A projectile already in flight is not deleted just because grass hides us.
	lv.player_pos = origin + Vector2(160, 0)
	lv.player_hp = 2000.0
	lv.invuln = 0.0
	lv.bullets.append({"pos": lv.player_pos + Vector2(-20, 0), "vel": Vector2(420, 0), "life": 1.0, "damage": 50.0})
	lv._update_bullets(0.05)
	check(is_equal_approx(lv.player_hp, 1950.0), "in-flight projectile can still hit a hidden player")

	# Every look and equipped weapon one-hits each of the real twelve variants,
	# including arbitrarily high HP and a head-on, already-alerted opponent.
	lv.grass_rects.clear()
	lv.blocking_rects.clear()
	lv.player_pos = origin
	var original_rig: Node2D = lv.player_rig
	lv.total = 10000000 # synthetic matrix must stay in one attempt
	var combinations := 0
	for look in Choice.LOOKS:
		var rig := Player.new()
		lv.add_child(rig)
		rig.setup(look, "player")
		lv.player_rig = rig
		lv.active_look = look
		for weapon in Choice.WEAPONS:
			rig.set_knife(weapon)
			for kind in ["guard", "soldier", "officer", "heavy", "swat", "sniper", "medic", "engineer", "bomber", "shield", "mutant", "boss"]:
				g = by_type[kind]
				lv.guards.clear()
				lv.guards.append(g)
				g.pos = origin + Vector2(40, 0)
				g.face = PI
				g.state = lv.GState.ALERT
				g.hp = 9999
				g.alive = true
				g.rig.visible = true
				lv.attack_cd = 0.0
				lv.player_face = 0.0
				lv._cancel_melee16()
				var before: int = lv.kills
				lv.hunt_target = 0; lv._auto_attack()
				if lv.attack_target16 >= 0 and lv.attack_started16: lv._advance_melee16(0.15)
				check(not g.alive and g.hp == 0 and lv.kills == before + 1, "%s/%s one-hits high-HP %s from the front" % [look, weapon, kind])
				combinations += 1
		rig.queue_free()
	lv.player_rig = original_rig
	g = by_type.guard
	lv.guards.clear(); lv.guards.append(g)
	g.pos = origin + Vector2(40, 0)
	g.face = 0.0
	g.state = lv.GState.PATROL
	g.hp = 9999
	g.alive = true
	g.rig.visible = true
	g.elite = false
	lv.attack_cd = 0.0
	lv.player_face = 0.0
	lv._cancel_melee16()
	g.shot_lock = 0.0; g.shoot = 0.0; g.sees_player = false
	var old_backstabs: int = lv.backstabs
	var old_money: int = lv.money_collected
	lv.hunt_target = 0; lv._auto_attack()
	var shots_before: int = g.shots_fired
	lv._update_guards(0.10)
	check(g.shots_fired == shots_before and not g.sees_player, "rear target cannot counterfire during wind-up")
	lv._advance_melee16(0.15)
	check(not g.alive and lv.backstabs == old_backstabs + 1 and lv.money_collected == old_money + lv.MONEY_STANDARD + lv.MONEY_SILENT_BONUS, "backstab still awards its existing silent bonus")
	g.alive = true
	g.hp = 9999
	g.pos = origin + Vector2(40, 0)
	lv.attack_cd = 0.0
	lv.blocking_rects.append(Rect2(origin + Vector2(18, -10), Vector2(4, 20)))
	lv.hunt_target = 0; lv._auto_attack()
	check(g.alive, "one-hit melee still cannot attack through a wall")
	lv.blocking_rects.clear()
	g.pos = origin + Vector2(gs.attack_range() + 10.0, 0)
	lv.hunt_target = 0; lv._auto_attack()
	check(g.alive, "one-hit melee still respects attack range")
	lv.hunt_target = -1
	g.pos = origin + Vector2(40,0)
	g.face = PI
	lv.player_face = 0.0
	lv.player_path = PackedVector2Array([origin + Vector2(0,120)])
	lv._auto_attack()
	check(g.alive and lv.attack_target16 == -1, "running beside an enemy is safe from automatic melee")
	lv.player_path = PackedVector2Array([origin + Vector2(120,0)])
	lv._auto_attack()
	check(not g.alive and lv.player_path.size() == 1, "crossing a guard attacks and keeps the destination")
	print("GRASS CONTACT AND ONE-HIT: ", checks, " checks; ", failures, " failures; ", combinations, " look/weapon/enemy combinations")
	current_scene = null
	lv.queue_free()
	await process_frame
	by_type.clear()
	g = {}
	quit(1 if failures else 0)
