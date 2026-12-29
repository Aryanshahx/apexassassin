extends Node2D
## User-selected art direction: retained floor and collision-aligned cover.
## Visible cover occupies level.wall_rects/crate_rects. The existing movement,
## bullet and vision blockers add their normal 4-unit collision clearance.
const ART := "res://assets/environment/v71/"
const PIER_FLOOR := preload("res://assets/environment/pier01.png")
var pier := false
var bay := 0
# Surface zero uses pier decking in campaign and the authored floor in bonus maps.
const SURFACES := [
    null,
    preload("res://assets/environment/biomes/dunes.webp"),
    preload("res://assets/environment/biomes/glacier.webp"),
    preload("res://assets/environment/biomes/ruins.webp"),
    preload("res://assets/environment/biomes/orbit.webp")
]
const WALL_TINT := ["ffffff", "ffd3a0", "c0eaff", "aec99e", "9daedf"]
const LIGHT_TINT := ["ffffff", "ffb458", "86edff", "cdff80", "62caff"]
var biome := 0
var campaign := false
const PIER_PROPS := {
    2: preload("res://assets/environment/pier/winch.png"),
    3: preload("res://assets/environment/pier/cooler.png"),
    4: preload("res://assets/environment/pier/toolbox.png"),
    5: preload("res://assets/environment/pier/power.png")
}
const ENAMEL := ["ffffff", "ffffff", "ffd7aa", "abedff", "ced8ef", "859bc5"]
const STRIPE := ["ffffff", "ffc858", "ff9335", "78faff", "ff6251", "ffdd42"]
const FLOOR_TILE := 64.0
const FLOORS := {
    "warehouse": preload("res://assets/environment/v71/floor_warehouse.png"),
    "factory": preload("res://assets/environment/v71/floor_factory.png"),
    "dockyard": preload("res://assets/environment/v71/floor_dockyard.png"),
    "military": preload("res://assets/environment/v71/floor_military.png"),
    "night": preload("res://assets/environment/v71/floor_night.png"),
    "desert": preload("res://assets/environment/v71/floor_desert.png"),
    "snow": preload("res://assets/environment/v71/floor_snow.png"),
    "rooftop": preload("res://assets/environment/v71/floor_rooftop.png"),
}
const WALL_H := preload("res://assets/environment/v71/wall_h.png")
const WALL_V := preload("res://assets/environment/v71/wall_v.png")
const GRASS := preload("res://assets/environment/stealth-grass.png")
const GRASS_SEAM := preload("res://assets/environment/stealth-grass-seamless.png")
const BLOOD_TEX := preload("res://assets/fx/blood_splatter_game.png")
const MARK_H := preload("res://assets/environment/v71/hazard_mark_h.png")
const MARK_V := preload("res://assets/environment/v71/hazard_mark_v.png")
const GLOW := preload("res://assets/environment/v71/glow_warm.png")
const FLOOR_GRATE := preload("res://assets/environment/v71/floor_grate.png")
const LAMP := preload("res://assets/environment/v71/lamp.png")
const PROPS := {
    "crate_wood": preload("res://assets/environment/v71/crate_wood.png"),
    "crate_tan": preload("res://assets/environment/v71/crate_tan.png"),
    "crate_green": preload("res://assets/environment/v71/crate_green.png"),
    "crate_blue": preload("res://assets/environment/v71/crate_blue.png"),
    "crate_red": preload("res://assets/environment/v71/crate_red.png"),
    "crate_steel": preload("res://assets/environment/v71/crate_steel.png"),
    "sandbags": preload("res://assets/environment/v71/sandbags.png"),
    "barrel_pallet": preload("res://assets/environment/v71/barrel_pallet.png"),
}
# Additional previously supplied art is introduced as cover-skin variety at
# increasing milestones. The physical rectangle and pathing never change.
const NEW_PROPS := {
    "ammo_crate": preload("res://assets/environment/v69/crate_ammo.png"),
    "taped_pallet": preload("res://assets/environment/v69/pallet_boxes.png"),
    "tool_crate": preload("res://assets/environment/v69/crate_tool.png"),
    "cargo_stack": preload("res://assets/environment/v69/cargo_stack.png"),
    "hazard_crate": preload("res://assets/environment/v69/crate_hazard.png"),
    "supply_rack": preload("res://assets/environment/v69/storage_rack.png"),
}
const NEW_PROP_TIERS := [
    {"level": 11, "keys": ["ammo_crate"]},
    {"level": 26, "keys": ["taped_pallet", "tool_crate"]},
    {"level": 51, "keys": ["cargo_stack", "hazard_crate"]},
    {"level": 76, "keys": ["supply_rack"]},
]
var level: Node2D
var cover_only := false
var theme := "warehouse"
var draw_count := 0

# A separate canvas item keeps the static floor and grass cached as gusts move.
# The deterministic phases never consume gameplay randomness.
class WindLayer extends Node2D:
    const FLOW := [Vector2(108,-15), Vector2(170,22), Vector2(-81,99), Vector2(64,42), Vector2(-122,0)]
    var region: Rect2
    var style := 0
    var clock := 0.0
    var pending := 0.0

    func _process(delta: float) -> void:
        pending += delta
        if pending < 1.0 / 30.0: return
        clock += pending
        pending = 0.0
        queue_redraw()

    func _draw() -> void:
        if not region.has_area(): return
        var flow: Vector2 = FLOW[style]
        var axis := flow.normalized()
        var time := clock + 0.49 * sin(clock * 1.45)
        var count := clampi(int(region.get_area() / 24000.0), 24, 96)
        for i in count:
            var phase := i * 2.39996
            var travel := flow * time * (0.7 + 0.09 * (i % 8))
            var wave := sin(phase + clock * 2.2)
            var x := fposmod(phase * 137.5 + travel.x, region.size.x)
            var y := fposmod(i * 193.73 + travel.y + wave * 10.0, region.size.y)
            var p := region.position + Vector2(x,y)
            var edge := minf(minf(x,region.size.x-x),minf(y,region.size.y-y))
            var fade := smoothstep(0.0, 55.0, edge) * (0.65 + wave * 0.32)
            match style:
                0: # Pier spray
                    draw_line(p,p-axis*18.0,Color(0.74,0.95,1.0,fade*0.38),1.6,true)
                    draw_circle(p,1.8,Color(0.88,1,1,fade*0.6))
                1: # Windblown sand
                    draw_line(p,p-axis*(22.0+12.0*wave),Color(1,0.84,0.5,fade*0.33),2.5,true)
                    draw_circle(p+Vector2(5,5),1.7,Color(1,0.9,0.62,fade*0.65))
                2: # Drifting snow
                    draw_circle(p,1.6+float(i%3)*0.75,Color(1,1,1,fade*0.9))
                    draw_line(p,p-axis*10.0,Color(0.88,0.96,1,fade*0.35),1.6,true)
                3: # Tumbling leaves
                    var tip := Vector2.from_angle(clock*2.3+phase)*4.0
                    draw_line(p-tip,p+tip,Color(0.73,0.89,0.31,fade*0.8),3.6,true)
                    draw_line(p,p+tip,Color(0.98,0.87,0.42,fade),1.5,true)
                4: # Air vents
                    draw_line(p,p-axis*16.0,Color(0.38,0.89,1,fade*0.55),1.5,true)
                    draw_line(p+Vector2(5,4),p+Vector2(13,4),Color(0.72,0.93,1,fade*0.3),1.0,true)

var wind: WindLayer

func setup(lv: Node2D, cover_layer: bool = false) -> void:
    level = lv
    cover_only = cover_layer
    bay = int(level.data.get("id", 0))
    campaign = bay >= 1 and bay <= 100 and level.get("is_bonus_level") != true
    pier = campaign
    biome = (bay - 1) % SURFACES.size() if campaign else 0
    if wind != null:
        wind.free()
        wind = null
    if campaign and not cover_only:
        wind = WindLayer.new()
        wind.name = "EnvironmentWind"
        wind.style = biome
        wind.clock = bay * 1.73
        wind.region = Rect2(level.ORIGIN, Vector2(level.data.width,level.data.height) * float(level.CELL))
        add_child(wind)
    theme = str(level.data.get("theme", "warehouse"))
    texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    queue_redraw()

func _draw() -> void:
    draw_count += 1
    if level == null or level.data.is_empty():
        return
    if cover_only:
        _draw_cover()
    else:
        _draw_floor()
        if pier: _draw_pier_markings()
        _draw_source_grass()
        _draw_floor_details()
        _draw_ambient_light()

func _draw_floor() -> void:
    var tex: Texture2D = PIER_FLOOR if pier else FLOORS.get(theme, FLOORS["warehouse"])
    var span := FLOOR_TILE
    if biome > 0:
        tex = SURFACES[biome]
        span = 384.0
    var size: Vector2 = Vector2(float(level.data.width),float(level.data.height)) * float(level.CELL)
    var area := Rect2(level.ORIGIN,size)
    draw_rect(area,Color("282b2d"))
    # Source tile edges are at half-cell offset. Align the chosen 2-cell floor
    # artwork with those edges, clipping boundary repetitions to the arena.
    var shift := float(level.data.get("source_tile_offset", 0.5)) * float(level.CELL)
    var start: Vector2 = level.ORIGIN + Vector2.ONE * (shift - span)
    var nx := ceili((size.x + span * 2.0) / span)
    var ny := ceili((size.y + span * 2.0) / span)
    var factor := tex.get_size() / span
    for y in range(ny):
        for x in range(nx):
            var tile := Rect2(start + Vector2(x,y) * span,Vector2.ONE * span)
            var clipped := tile.intersection(area)
            if clipped.size.x > 0.0 and clipped.size.y > 0.0:
                var source := Rect2((clipped.position-tile.position)*factor,clipped.size*factor)
                draw_texture_rect_region(tex,clipped,source,Color(ENAMEL[biome+1]) if pier and biome == 0 else Color.WHITE)

# Paint sits beneath grass, cover and actors. Nothing here adds collision.
func _draw_pier_markings() -> void:
    var origin: Vector2 = level.ORIGIN
    var unit := float(level.CELL)
    var amber := Color(Color(STRIPE[biome+1]), 0.68)
    var chalk := Color("d6f6ed78")
    var asphalt := Color("0a29394f")
    var width := float(level.data.width)
    var height := float(level.data.height)
    for x in [5.5, width - 5.5]:
        var start := origin + Vector2(x, 3.0) * unit
        var end := origin + Vector2(x, height - 4.0) * unit
        draw_line(start, end, asphalt, 16.0)
        draw_dashed_line(start, end, amber, 4.0, 22.0)
    for y in range(5, int(height)-5, 12):
        var center := origin + Vector2(width*0.5, y) * unit
        draw_line(center - Vector2(120,0), center + Vector2(120,0), asphalt, 22.0)
        for i in range(-7, 8):
            var pt := center + Vector2(i * 15, 0)
            draw_line(pt + Vector2(-5,8), pt + Vector2(5,-8), amber, 6.0, true)
    # Stencilled bay numbers in the two open approaches.
    for y in [4, height - 5.5]:
        var center := origin + Vector2(width * 0.5, y) * unit
        var digits := "%02d" % bay
        var strokes := ["abcdef","bc","abged","abgcd","fgbc","afgcd","afgcde","abc","abcdefg","abfgcd"]
        var ends := [Vector2(-11,-19),Vector2(11,-19),Vector2(11,0),Vector2(11,19),Vector2(-11,19),Vector2(-11,0)]
        for j in digits.length():
            var pos := center + Vector2((j - (digits.length()-1)*0.5)*36,0)
            for i in 7:
                if strokes[int(digits[j])].contains("abcdefg"[i]):
                    var a: Vector2 = ends[i if i < 6 else 5]
                    var b: Vector2 = ends[(i+1)%6 if i < 6 else 2]
                    draw_line(pos+a,pos+b,chalk,6)
        for side in [-1, 1]:
            var offset := Vector2((digits.length()*18+9)*side,0)
            draw_line(center + offset, center + offset * 1.6, chalk, 3)

func _draw_pier_cover(top: Rect2, horizontal: bool) -> void:
    var inset := top.grow(-5.0)
    if not inset.has_area(): return
    draw_rect(inset, Color("072e4688"))
    draw_rect(inset, Color("94c7cbac"), false, 2.0)
    var axis := Vector2.RIGHT if horizontal else Vector2.DOWN
    var span := inset.size.x if horizontal else inset.size.y
    if span < 42.0: return
    for side in [-1, 1]:
        var cap: Vector2 = inset.get_center() + axis * side * (span * 0.5 - 11.0)
        var across := axis.orthogonal() * 8.0
        draw_line(cap - across, cap + across, Color(STRIPE[biome+1]), 7.0)
    if minf(inset.size.x, inset.size.y) >= 90:
        var middle := inset.get_center()
        for i in range(-3,4):
            var vent := middle + Vector2(0, i*11)
            draw_line(vent - Vector2(38,0), vent + Vector2(38,0), Color("112939"), 6.0)
            draw_line(vent - Vector2(38,3), vent + Vector2(38,-3), Color("71949c"), 2.0)

# Profiles are cached for each supplied texture and contact side. Each entry
# stores how far the artwork is transparent before its visible silhouette,
# grouped into four source pixels; this is small and reused across levels.
const EDGE_BUCKET := 4
static var _grass_edge_profiles := {}

func _grass_prop_side(patch: Rect2, prop: Rect2) -> int:
    var overlap_y := minf(patch.end.y, prop.end.y) - maxf(patch.position.y, prop.position.y)
    var overlap_x := minf(patch.end.x, prop.end.x) - maxf(patch.position.x, prop.position.x)
    if overlap_y > 0.01 and is_equal_approx(patch.end.x, prop.position.x): return 0 # left
    if overlap_y > 0.01 and is_equal_approx(patch.position.x, prop.end.x): return 1 # right
    if overlap_x > 0.01 and is_equal_approx(patch.end.y, prop.position.y): return 2 # top
    if overlap_x > 0.01 and is_equal_approx(patch.position.y, prop.end.y): return 3 # bottom
    return -1

func _grass_prop_underlay(patch: Rect2, prop: Rect2) -> Rect2:
    # This is a clipping envelope only, not a change to stealth or physics.
    # The actual drawn band stops at the alpha-aware silhouette below.
    var side := _grass_prop_side(patch, prop)
    if side in [0, 1]:
        var y := maxf(patch.position.y, prop.position.y)
        return Rect2(prop.position.x, y, prop.size.x, minf(patch.end.y, prop.end.y) - y)
    if side in [2, 3]:
        var x := maxf(patch.position.x, prop.position.x)
        return Rect2(x, prop.position.y, minf(patch.end.x, prop.end.x) - x, prop.size.y)
    return Rect2()

func _grass_seam_sides(patch: Rect2, art: Rect2) -> Array[int]:
    # A seam is needed not only at a flush edge: a patch can also end *inside*
    # a transparent part of a prop before reaching its visible silhouette.
    # Check each artwork part independently, including repeated wide crates.
    var sides: Array[int] = []
    var overlap_y := minf(patch.end.y, art.end.y) - maxf(patch.position.y, art.position.y)
    var overlap_x := minf(patch.end.x, art.end.x) - maxf(patch.position.x, art.position.x)
    var epsilon := 0.01
    if overlap_y > epsilon:
        if patch.position.x <= art.position.x + epsilon and patch.end.x >= art.position.x - epsilon and patch.end.x < art.end.x - epsilon: sides.append(0)
        if patch.end.x >= art.end.x - epsilon and patch.position.x <= art.end.x + epsilon and patch.position.x > art.position.x + epsilon: sides.append(1)
    if overlap_x > epsilon:
        if patch.position.y <= art.position.y + epsilon and patch.end.y >= art.position.y - epsilon and patch.end.y < art.end.y - epsilon: sides.append(2)
        if patch.end.y >= art.end.y - epsilon and patch.position.y <= art.end.y + epsilon and patch.position.y > art.position.y + epsilon: sides.append(3)
    return sides

func _grass_seam_envelope(patch: Rect2, art: Rect2, side: int) -> Rect2:
    # Clip the alpha-aware bridge to the patch's actual cross-section and to
    # this artwork part. It remains a purely visual floor underlay.
    if side in [0, 1]:
        var y := maxf(patch.position.y, art.position.y)
        var height := minf(patch.end.y, art.end.y) - y
        return Rect2(art.position.x, y, art.size.x, maxf(height, 0.0))
    if side in [2, 3]:
        var x := maxf(patch.position.x, art.position.x)
        var width := minf(patch.end.x, art.end.x) - x
        return Rect2(x, art.position.y, maxf(width, 0.0), art.size.y)
    return Rect2()

func _prop_art_parts(index: int) -> Array[Dictionary]:
    # Keep the same textures and the same repeated-wide-crate rule as cover.
    var prop: Rect2 = level.crate_rects[index]
    var item: Array = level.data.crates[index]
    var kind := str(item[4]) if item.size() > 4 else "crate_wood"
    var newer := _progressive_prop_name(int(level.data.id), index)
    var tex: Texture2D = NEW_PROPS[newer] if not newer.is_empty() else PROPS.get(kind, PROPS["crate_wood"])
    # Use this same surface in the grass edge pass and the cover pass.
    # Keep progressive skins on every third slot. Mix equipment on square cover
    # deterministically so the grass seam and the cover render always agree.
    if campaign and index % 3 == 1 and prop.size.aspect() >= 0.85 and prop.size.aspect() <= 1.15:
        tex = PIER_PROPS[2 + (bay + int(index / 3)) % PIER_PROPS.size()]
    var top := _cover_top_rect(prop)
    var parts: Array[Dictionary] = []
    if newer.is_empty() and kind.begins_with("crate_") and prop.size.x > prop.size.y * 1.4:
        var half := top.size.x * 0.5
        parts.append({"rect":Rect2(top.position, Vector2(half,top.size.y)), "texture":tex})
        parts.append({"rect":Rect2(top.position + Vector2(half,0), Vector2(top.size.x-half,top.size.y)), "texture":tex})
    else:
        parts.append({"rect":top, "texture":tex})
    return parts

func _grass_edge_profile(tex: Texture2D, side: int) -> PackedInt32Array:
    var key := "%d:%d" % [tex.get_instance_id(), side]
    if _grass_edge_profiles.has(key): return _grass_edge_profiles[key]
    var image := tex.get_image()
    var vertical := side in [0, 1]
    var width := tex.get_width()
    var height := tex.get_height()
    var cross_size := height if vertical else width
    var depth_size := width if vertical else height
    var profile := PackedInt32Array()
    if image == null or (image.is_compressed() and image.decompress() != OK):
        # A conservative complete envelope avoids a visible bare seam if an
        # unusual imported texture cannot expose its pixels at runtime.
        profile.resize(ceili(float(cross_size) / EDGE_BUCKET))
        profile.fill(depth_size)
        _grass_edge_profiles[key] = profile
        return profile
    for first in range(0, cross_size, EDGE_BUCKET):
        var farthest := 0
        for cross in range(first, mini(first + EDGE_BUCKET, cross_size)):
            var found := -1
            var best_alpha := 0.0
            var best_at := -1
            for depth in range(depth_size):
                var x := depth if side == 0 else (width - 1 - depth if side == 1 else cross)
                var y := cross if vertical else (depth if side == 2 else height - 1 - depth)
                var alpha := image.get_pixel(x,y).a
                if alpha > best_alpha:
                    best_alpha = alpha
                    best_at = depth
                if alpha >= 0.95:
                    found = depth
                    break
            # Entirely transparent rays need no bridge; there is no visible
            # prop on that ray. Semi-transparent-only rays use their strongest
            # pixel so the bridge still reaches the visible artwork.
            if found < 0 and best_alpha >= 0.05: found = best_at
            if found >= 0: farthest = maxi(farthest, found + 2)
        # Round outwards, so grouped rays and linear filtering never leave a
        # crack. Opaque crate art usually produces just one short band.
        profile.append(mini(depth_size, ceili(float(farthest) / EDGE_BUCKET) * EDGE_BUCKET) if farthest > 0 else 0)
    _grass_edge_profiles[key] = profile
    return profile

func _draw_alpha_seam(envelope: Rect2, part: Rect2, tex: Texture2D, side: int) -> void:
    var profile := _grass_edge_profile(tex, side)
    var vertical := side in [0, 1]
    var cross_size := tex.get_height() if vertical else tex.get_width()
    var depth_size := tex.get_width() if vertical else tex.get_height()
    var index := 0
    while index < profile.size():
        var amount: int = profile[index]
        var finish := index + 1
        while finish < profile.size() and profile[finish] == amount: finish += 1
        if amount > 0:
            var a := float(index * EDGE_BUCKET) / float(cross_size)
            var b := float(mini(finish * EDGE_BUCKET, cross_size)) / float(cross_size)
            var d := float(amount) / float(depth_size)
            var band := Rect2()
            match side:
                0: band = Rect2(part.position + Vector2(0, a * part.size.y), Vector2(d * part.size.x, (b-a) * part.size.y))
                1: band = Rect2(part.position + Vector2((1.0-d) * part.size.x, a * part.size.y), Vector2(d * part.size.x, (b-a) * part.size.y))
                2: band = Rect2(part.position + Vector2(a * part.size.x, 0), Vector2((b-a) * part.size.x, d * part.size.y))
                3: band = Rect2(part.position + Vector2(a * part.size.x, (1.0-d) * part.size.y), Vector2((b-a) * part.size.x, d * part.size.y))
            band = band.intersection(envelope)
            if band.has_area():
                var factor := GRASS_SEAM.get_size() / part.size
                var source := Rect2((band.position - part.position) * factor, band.size * factor)
                draw_rect(band, Color(0.18, 0.30, 0.035, 0.38), true)
                draw_texture_rect_region(GRASS_SEAM, band, source, Color(1, 1, 1, 0.95))
        index = finish

func _draw_source_grass() -> void:
    # The floor continues under any intersecting prop, and each true edge
    # contact reaches the prop's *visible* alpha silhouette, not merely its
    # collision rectangle. Prop art is still drawn normally above this layer.
    for group: Dictionary in level.grass_groups:
        var patch: Rect2 = group.bounds
        for i in range(level.crate_rects.size()):
            var prop: Rect2 = level.crate_rects[i]
            var overlap := patch.intersection(prop)
            if overlap.has_area():
                draw_rect(overlap, Color(0.18, 0.30, 0.035, 0.38), true)
                draw_texture_rect(GRASS_SEAM, overlap, false, Color(1, 1, 1, 0.90))
            # A small overlap does not guarantee visual contact: the patch
            # can end before the first opaque pixel inside transparent art.
            # Extend the same alpha-aware seam for flush *and* overlapping
            # approaches, independently for every part and approach side.
            if not patch.intersects(prop, true) and _grass_prop_side(patch, prop) < 0: continue
            for part: Dictionary in _prop_art_parts(i):
                var art: Rect2 = part.rect
                for side: int in _grass_seam_sides(patch, art):
                    var envelope := _grass_seam_envelope(patch, art, side)
                    if envelope.has_area(): _draw_alpha_seam(envelope, art, part.texture, side)
    # Concealment remains exactly the complete requested rectangular tiles.
    for tile: Rect2 in level.grass_rects:
        if is_equal_approx(tile.size.x, float(level.GRASS_TILE)) and is_equal_approx(tile.size.y, float(level.GRASS_TILE)):
            draw_texture_rect(GRASS, tile, false, Color(1, 1, 1, 0.54))

func _draw_floor_details() -> void:
    # Existing precomputed details are purely cosmetic, remain walkable, and
    # do not add new traps or blockers. Both designs match the selected set.
    for detail in level.floor_details:
        var center: Vector2 = detail.pos
        if str(detail.kind) == "drain":
            draw_texture_rect(FLOOR_GRATE,Rect2(center-Vector2.ONE*18.0,Vector2.ONE*36.0),false,Color(1,1,1,0.88))
        else:
            draw_set_transform(center,float(detail.rot),Vector2.ONE)
            var ink := Color(0.80,0.79,0.62,0.38) if theme != "snow" else Color(0.35,0.45,0.49,0.42)
            draw_line(Vector2(-14,0),Vector2(12,0),ink,3.0)
            draw_line(Vector2(12,0),Vector2(4,-7),ink,3.0)
            draw_line(Vector2(12,0),Vector2(4,7),ink,3.0)
            draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)

func _lamp_outside(r: Rect2, index: int) -> Vector2:
    # Mounted on the wall; its light is floor-only and does not affect AI.
    if index < 4 or index % 7 != 0 or r.size.x < FLOOR_TILE:
        return Vector2(INF,INF)
    var point := Vector2(r.get_center().x,r.position.y-20.0)
    return point if not level._solid(point) else Vector2(INF,INF)

func _draw_ambient_light() -> void:
    for i in range(level.wall_rects.size()):
        var point := _lamp_outside(level.wall_rects[i],i)
        if is_inf(point.x): continue
        var color := Color(1.0,0.92,0.78,0.75) if theme != "night" else Color(0.68,0.80,1.0,0.55)
        if biome > 0: color = Color(Color(LIGHT_TINT[biome]), 0.68)
        elif pier: color = Color("7feaffbd") if biome == 0 else Color(Color(STRIPE[biome+1]),0.65)
        draw_texture_rect(GLOW,Rect2(point-Vector2.ONE*86.0,Vector2.ONE*172.0),false,color)

func _progressive_prop_name(number: int, index: int) -> String:
    # Keep most authored prop skins, progressively adding visual types without
    # adding solid objects or changing mission/progression or the random seed.
    var available: Array[String] = []
    for tier in NEW_PROP_TIERS:
        if number >= int(tier.level):
            for key in tier.keys: available.append(String(key))
    if available.is_empty() or index % 3 != 0:
        return ""
    return available[int(index / 3) % available.size()]

func _cover_top_rect(r: Rect2) -> Rect2:
    # Use the approved artwork at its authored footprint. The images already
    # contain their own natural shading; no fake moving side faces or cropping.
    return r

func _draw_cover() -> void:
    var kinds: Dictionary = level.data.get("wall_kinds",{})
    for i in range(level.wall_rects.size()):
        var r: Rect2 = level.wall_rects[i]
        var kind := str(kinds.get(str(i),"wall"))
        _draw_shadow(r)
        var top := _cover_top_rect(r)
        var horizontal := r.size.x >= r.size.y
        var tex: Texture2D = WALL_H if horizontal else WALL_V
        draw_texture_rect(tex,top,false,Color(WALL_TINT[biome]))
        if pier: _draw_pier_cover(top, horizontal)
        if kind == "gate":
            var mark: Texture2D = MARK_H if horizontal else MARK_V
            draw_texture_rect(mark,top.grow(-4.0),false,Color(1,1,1,0.9))
        var lamp_point := _lamp_outside(r,i)
        if not is_inf(lamp_point.x):
            draw_texture_rect(LAMP,Rect2(Vector2(lamp_point.x-14.0,top.position.y+2.0),Vector2(28.0,10.0)),false)
    for i in range(level.crate_rects.size()):
        var r: Rect2 = level.crate_rects[i]
        _draw_shadow(r)
        for part: Dictionary in _prop_art_parts(i):
            draw_texture_rect(part.texture, part.rect, false)
    _draw_prop_blood()

func _draw_prop_blood() -> void:
    # Paint only the overlap with a real prop/wall; its texture remains visible
    # underneath. Unclipped floor decals are already drawn in the level layer.
    var covers: Array = level.wall_rects + level.crate_rects
    var source_size := BLOOD_TEX.get_size()
    for splat in level.blood_splats:
        var side := float(splat.get("size", 132.0))
        var image_rect := Rect2(Vector2(splat.pos) - Vector2.ONE * side * 0.5, Vector2.ONE * side)
        for cover: Rect2 in covers:
            var clipped := _prop_stain_overlap(splat, cover)
            if clipped.size.x <= 0.0 or clipped.size.y <= 0.0:
                continue
            # A clipped, offset dark rim plus the illustrated glossy highlights
            # makes the stain read as a raised wet layer on the prop surface.
            # Both passes stay inside the real cover rectangle.
            var shadow_rect := Rect2(image_rect.position + Vector2(1.5, 2.5), image_rect.size)
            var shadow_clip := shadow_rect.intersection(cover)
            if shadow_clip.has_area():
                var shadow_source := Rect2((shadow_clip.position - shadow_rect.position) / side * source_size, shadow_clip.size / side * source_size)
                draw_texture_rect_region(BLOOD_TEX, shadow_clip, shadow_source, Color(0.25, 0.05, 0.06, 0.46))
            var source := Rect2((clipped.position - image_rect.position) / side * source_size, clipped.size / side * source_size)
            draw_texture_rect_region(BLOOD_TEX, clipped, source, Color(1, 1, 1, 0.96))

func _prop_stain_overlap(splat: Dictionary, cover: Rect2) -> Rect2:
    var side := float(splat.get("size", 132.0))
    var image_rect := Rect2(Vector2(splat.pos) - Vector2.ONE * side * 0.5, Vector2.ONE * side)
    return image_rect.intersection(cover)

func _draw_shadow(r: Rect2) -> void:
    draw_rect(Rect2(r.position+Vector2(3,3),r.size),Color(0.02,0.025,0.03,0.24))
