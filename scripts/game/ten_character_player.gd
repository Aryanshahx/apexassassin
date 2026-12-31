extends Node2D
## One assembly wrapper for the existing roster and the supplied new parts.
## Every appearance is posed by the same controller. Legacy
## pieces retain their neutral geometry. Compact rigs bend the painted arm.

const Choice := preload("res://scripts/game/ten_character_selection.gd")
const ProceduralPose16 := preload("res://scripts/game/procedural_pose16.gd")
const Meta := preload("res://scripts/game/ten_character_art_meta.gd")
const SuperiorJointShader := preload("res://scripts/game/superior_joint_art.gdshader")
const RepairMeta := preload("res://scripts/game/character_repair_meta.gd")
const WeaponAura := preload("res://scripts/game/weapon_aura12.gd")
const RED_ROOT := "res://assets/characters/red-scarf-preview/"
const ROOT := "res://assets/characters/ten-character-update/"
const WEAPON_ROOT := "res://assets/characters/arsenal-20/"
const LEG := preload("res://assets/characters/red-scarf-preview/test-v2-leg.png")
const FOOT := preload("res://assets/characters/red-scarf-preview/test-v2-foot.png")
const RED_TORSO := preload("res://assets/characters/red-scarf-preview/test-v2-cropped-torso.png")
const RED_UPPER := preload("res://assets/characters/red-scarf-preview/test-v3-knife-upper.png")
const RED_FOREARM := preload("res://assets/characters/red-scarf-preview/test-v3-knife-forearm.png")
const RED_FREE_ARM := preload("res://assets/characters/red-scarf-preview/test-v2-cropped-free-arm.png")
const RED_HEAD := preload("res://assets/characters/red-scarf-preview/test-v2-cropped-head.png")
const RED_FREE_HAND := preload("res://assets/characters/red-scarf-preview/test-v2-cropped-free-hand.png")
const RED_HAND := preload("res://assets/characters/five-look-draft/red_scarf/hand.png")

var visual: Node2D
var knife_shoulder: Node2D
var knife_elbow: Node2D
var free_shoulder: Node2D
var wrist: Node2D
var free_pivot: Node2D
var head_pivot: Node2D
var leg_a: Node2D
var leg_b: Node2D
var ankle_a: Node2D
var ankle_b: Node2D
var leg_art_a: Sprite2D
var leg_art_b: Sprite2D
var weapon_art: Sprite2D
var weapon_aura
var superior_body: Sprite2D
var superior_knife_arm: Sprite2D
var superior_free_arm: Sprite2D
var superior_material: ShaderMaterial
var superior_free_material: ShaderMaterial
const SUPERIOR_ART_ORIGIN := Vector2(350.0, 0.0)
const SUPERIOR_ART_SCALE := 3.4
# Padded source textures give deformed hands and sleeves room to move without
# being cut off by a Sprite2D's original portrait-sized rectangle.
const SUPERIOR_ART_PADDING := 40.0
const SUPERIOR_FREE_HAND := Vector2(717.2, 493.0)
var current_look := "standard"
var current_weapon := Choice.DEFAULT_WEAPON
var centre := Vector2(970.0, 390.0)
var hip_a := Vector2(1015.0, 370.0)
var hip_b := Vector2(1015.0, 410.0)
var weapon_fist := Vector2(490.0, 365.0)
var wrist_anchor := Vector2(529.0, 300.0)
var moving := false
var dead := false
var state := "idle"
var elapsed := 0.0
var walk_time := 0.0
var held_gait := 1.0
var target_a := Vector2.ZERO
var target_b := Vector2.ZERO
var ankle_flex_a := 0.0
var ankle_flex_b := 0.0
var knife_arm16: KnifeArm
var pose16
var part_body16: Node2D
var part_head16: Node2D
var part_left16: Node2D
var part_right16: Node2D
var attack_speed16 := 1.0
# The two cutouts have different transparent padding. Fit the painted
# shoulders to 26 local units (~53 world units at the level's 2.05 scale).
# Both face +X, so the right glove is below the neck in source pixels.
const PARTS16 := {
	"tidal_ronin": {
		"folder": "tidal_ronin", "character_scale": 26.0 / 708.0,
		"body_pivot": Vector2(127, 391), "head_pivot": Vector2(269, 164),
		"foot_pivot": Vector2(192, 83), "foot_scale": 0.78,
		"left_foot": Vector2(0, -96), "right_foot": Vector2(0, 96),
		"elbow": Vector2(360, 615), "weapon_anchor": Vector2(310, 25), "body_length": 520.0,
	},
	"piper": {
		"folder": "piper", "character_scale": 26.0 / 669.0,
		"body_pivot": Vector2(127, 391), "head_pivot": Vector2(269, 164),
		"foot_pivot": Vector2(192, 83), "foot_scale": 0.82,
		"left_foot": Vector2(0, -92), "right_foot": Vector2(0, 92),
		"elbow": Vector2(353, 610), "weapon_anchor": Vector2(312, 21), "body_length": 520.0,
	},
}

func _v(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))

# Saved looks may still carry earned stat modifiers. Resolve their visible
# costume separately, without rewriting the player's selection or unlocks.
var costume: Dictionary = {}

# Sprite-space neck, knife elbow and grasp, measured on 520 x 720 body art.
const SPECIAL_ARMS := {
	"jackal": ["oni", Vector2(105,352), Vector2(316,585), Vector2(411,456)],
	"nautilus": ["prism", Vector2(120,377), Vector2(296,601), Vector2(402,482)],
	"relay": ["frost", Vector2(115,377), Vector2(316,597), Vector2(410,481)],
	"astral": ["prism", Vector2(120,377), Vector2(296,601), Vector2(402,482)],
	"marsh": ["oni", Vector2(105,352), Vector2(316,585), Vector2(411,456)],
	"speed_10": ["skipper", Vector2(115,357), Vector2(300,570), Vector2(401,493)]
}

func setup_equipped(kind: String) -> void:
	if visual != null: return
	kind = Choice.playable(kind)
	var slot := Choice.visible_slot(kind)
	if slot == "jackal" or slot == "speed_10" or (Choice.expanded_roster and slot in ["russet", "asp", "hollow", "bamboo", "purple_reaper", "buck"]):
		costume = PARTS16["tidal_ronin"].duplicate()
	elif slot == "nautilus" or slot == "speed_20" or (Choice.expanded_roster and slot in ["nitro", "volt", "astral", "blue_swat", "zuri", "bandit", "crimson_blade", "green_ghillie"]):
		costume = PARTS16["piper"].duplicate()
	elif Choice.NEW_SKINS.has(slot) or Choice.SCOUTS.has(slot) or (Choice.expanded_roster and Choice.CHAMPIONS.has(slot)):
		var briar := slot in ["shadow", "health_10", "health_20", "health_30", Choice.FEATURED, "pixel", "relay", "reef", "frost_tech", "hex", "vesper", "mei", "echo"]
		costume = PARTS16["tidal_ronin"].duplicate()
		costume.folder = Choice.NEW_SKINS[slot] if Choice.NEW_SKINS.has(slot) else ("Briar" if briar else "EmberScout")
		costume.character_scale = 26.0 / (691.0 if briar else 708.0)
		costume.elbow = Vector2(347, 607) if briar else Vector2(350, 611)
		costume.weapon_anchor = Vector2(315, 73) if briar else Vector2(312, 28)
	if SPECIAL_ARMS.has(slot) and not costume.is_empty():
		var anatomy: Array = SPECIAL_ARMS[slot]
		costume.arm_path = "res://assets/characters/hands38/%s.png" % anatomy[0]
		costume.body_pivot = anatomy[1]
		costume.elbow = anatomy[2]
		costume.weapon_anchor = Vector2(anatomy[3]) - Vector2(anatomy[1])
		costume.character_scale = 26.0 / 708.0
	setup(kind)

func setup(kind: String, _role: String = "player") -> void:
	if visual != null:
		return
	if costume.is_empty() and Choice.Special.HEROES.has(kind):
		setup_equipped(kind)
		return
	if costume.is_empty() and Choice.expanded_roster and (Choice.NEW_STANDARDS.has(kind) or Choice.NEW_CHAMPIONS.has(kind)):
		setup_equipped(kind)
		return
	current_look = kind if Choice.Special.HEROES.has(kind) or Choice.ALL_LOOKS.has(kind) or (Choice.expanded_roster and (Choice.NEW_STANDARDS.has(kind) or Choice.NEW_CHAMPIONS.has(kind))) else "standard"
	visual = Node2D.new()
	visual.name = "TenCharacterVisual"
	# Legacy art faces left; the supplied art faces right. Both rest facing up
	# under the same world-facing transform, without flipping either artwork.
	if costume.is_empty(): costume = PARTS16.get(current_look, {})
	var uses_supplied := not costume.is_empty()
	visual.rotation = -PI / 2.0 if uses_supplied else PI / 2.0
	visual.scale = Vector2.ONE * (float(costume.character_scale) if uses_supplied else 55.0 / 1514.0)
	add_child(visual)
	if uses_supplied:
		_setup_parts16(costume)
		set_knife(current_weapon)
		_configure_pose16()
		return
	leg_a = _leg_pivot("LegA")
	leg_b = _leg_pivot("LegB")
	leg_art_a = leg_a.get_node("LegArt")
	leg_art_b = leg_b.get_node("LegArt")
	ankle_a = _ankle_pivot("AnkleA")
	ankle_b = _ankle_pivot("AnkleB")
	if current_look == "standard":
		_setup_red_scarf()
	elif Choice.SUPERIOR_LOOKS.has(current_look):
		_setup_superior()
	elif current_look in ["health_10", "health_30"]:
		_setup_repaired_guard()
	else:
		_setup_new_look()
	if Choice.SUPERIOR_LOOKS.has(current_look):
		target_a = Vector2(1100.0, 235.0)
		target_b = Vector2(1100.0, 545.0)
		_set_leg(leg_a, leg_art_a, ankle_a, hip_a, target_a, 0.0)
		_set_leg(leg_b, leg_art_b, ankle_b, hip_b, target_b, 0.0)
	else:
		_set_leg(leg_a, leg_art_a, ankle_a, hip_a, Vector2(730.0, 355.0), 0.0)
		_set_leg(leg_b, leg_art_b, ankle_b, hip_b, Vector2(1270.0, 425.0), 0.0)
	set_knife(current_weapon)
	_update_leg_visibility()
	_configure_pose16()

func _part16(node_name: String, texture: Texture2D, pivot: Vector2) -> Sprite2D:
	var part := Sprite2D.new()
	part.name = node_name
	part.centered = false
	part.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	part.texture = texture
	part.offset = -pivot
	visual.add_child(part)
	return part

# Body art is 520 x 720. Offsets move each elbow and fist independently.
# X is forward, Y is lateral. Keep the neck and shoulder roots fixed.
const ARM_POSES := {
	"russet": [Vector2(-12,-24),Vector2(12,-28),Vector2(24,16),Vector2(-8,31)],
	"nitro": [Vector2(15,13),Vector2(33,-5),Vector2(-13,18),Vector2(-25,19)],
	"trek": [Vector2(-24,3),Vector2(-32,-18),Vector2(12,8),Vector2(26,31)],
	"echo": [Vector2(22,-13),Vector2(-2,-24),Vector2(-17,-6),Vector2(-31,-20)],
	"mei": [Vector2(5,-17),Vector2(18,11),Vector2(22,9),Vector2(38,-14)],
	"buck": [Vector2(15,-14),Vector2(-29,9),Vector2(-20,12),Vector2(17,24)],
	"snap": [Vector2(-20,-14),Vector2(-32,18),Vector2(23,16),Vector2(36,-21)],
	"zuri": [Vector2(-8,8),Vector2(27,-28),Vector2(-12,-4),Vector2(-30,15)],
	"bandit": [Vector2(18,10),Vector2(-14,28),Vector2(-20,4),Vector2(35,6)],
	"pixel": [Vector2(-16,-10),Vector2(26,12),Vector2(12,-13),Vector2(-25,30)],
	"crimson_blade": [Vector2(14,8), Vector2(36,-34), Vector2(-18,16), Vector2(10,-20)],
	"frost_tech": [Vector2(-14,-22), Vector2(-28,-16), Vector2(30,8), Vector2(12,32)],
	"green_ghillie": [Vector2(-14,20), Vector2(28,26), Vector2(-10,-8), Vector2(-26,10)],
	"red_samurai": [Vector2(21,-24), Vector2(-34,6), Vector2(12,20), Vector2(36,24)],
	"purple_reaper": [Vector2(-18,15), Vector2(12,38), Vector2(-16,-8), Vector2(-28,-16)],
	"bamboo": [Vector2(-15,-12), Vector2(36,15), Vector2(9,-22), Vector2(34,-26)],
	"yellow_goggles": [Vector2(21,-16), Vector2(-24,8), Vector2(-26,14), Vector2(12,16)],
	"reef": [Vector2(-20,12), Vector2(-40,-9), Vector2(30,-8), Vector2(10,36)],
	"blue_swat": [Vector2(8,-18), Vector2(32,-41), Vector2(-27,5), Vector2(-40,-8)],
	"vesper": [Vector2(-24,-18),Vector2(6,-30),Vector2(22,12),Vector2(30,22)],
	"volt": [Vector2(26,14),Vector2(36,6),Vector2(-16,-10),Vector2(-28,-25)],
	"asp": [Vector2(8,-25),Vector2(-24,-29),Vector2(-26,15),Vector2(-38,34)],
	"fathom": [Vector2(-24,18),Vector2(-34,5),Vector2(28,6),Vector2(36,19)],
	"hex": [Vector2(20,3),Vector2(-6,-18),Vector2(-23,-9),Vector2(14,-23)],
	"anpu": [Vector2(15,-23),Vector2(31,-27),Vector2(-17,14),Vector2(-9,32)],
	"crag": [Vector2(20,-21), Vector2(5,-30), Vector2(27,20), Vector2(12,40)],
	"standard": [Vector2(18,-24), Vector2(42,18), Vector2(-25,12), Vector2(-30,-28)],
	"shadow": [Vector2(-28,20), Vector2(-56,12), Vector2(14,-12), Vector2(20,18)],
	"speed_10": [Vector2(16,8), Vector2(54,-28), Vector2(-14,-25), Vector2(-35,-46)],
	"health_10": [Vector2(-16,-28), Vector2(-50,-52), Vector2(10,10), Vector2(-10,35)],
	"speed_20": [Vector2(36,12), Vector2(-10,20), Vector2(-32,-18), Vector2(-54,-5)],
	"health_20": [Vector2(-35,24), Vector2(5,10), Vector2(30,4), Vector2(55,12)],
	"speed_30": [Vector2(32,-22), Vector2(40,-46), Vector2(38,17), Vector2(42,38)],
	"health_30": [Vector2(-15,-19), Vector2(-48,5), Vector2(-22,15), Vector2(-45,-20)],
	"gold_knight": [Vector2(16,-25),Vector2(40,-14),Vector2(26,10),Vector2(14,25)],
	"marsh": [Vector2(-18,-10),Vector2(-20,-12),Vector2(15,4),Vector2(28,7)],
	"hollow": [Vector2(26,-18),Vector2(-32,-40),Vector2(-25,16),Vector2(-52,30)],
	"relay": [Vector2(22,23),Vector2(64,12),Vector2(-34,-21),Vector2(-56,-36)],
	"astral": [Vector2(-12,7),Vector2(-21,8),Vector2(12,0),Vector2(28,-8)],
	"hornet": [Vector2(31,4),Vector2(6,-58),Vector2(-32,2),Vector2(-25,28)]
}

func _setup_parts16(config: Dictionary) -> void:
	var folder := "res://assets/characters/procedural16/" + String(config.folder) + "/"
	var foot: Texture2D = load(folder + "Foot.png")
	var left := _part16("LeftFoot", foot, config.foot_pivot)
	var right := _part16("RightFoot", foot, config.foot_pivot)
	left.position = config.left_foot; right.position = config.right_foot
	left.scale = Vector2.ONE * float(config.foot_scale)
	right.scale = Vector2.ONE * float(config.foot_scale)
	part_left16 = left; part_right16 = right
	leg_a = left; leg_b = right; ankle_a = left; ankle_b = right
	leg_art_a = left; leg_art_b = right
	# The weapon is one rigid child of the hand anchor. Draw it before the
	# body so its grip is covered by the fist; rotating it is not mirroring.
	wrist = Node2D.new()
	wrist.name = "Weapon"
	wrist.position = config.weapon_anchor
	# Angle the blade away from the face without moving its grip.
	wrist.rotation = deg_to_rad(9.0)
	visual.add_child(wrist)
	weapon_art = Sprite2D.new()
	weapon_art.name = "SelectedMeleeWeapon"
	weapon_art.centered = false
	weapon_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	weapon_art.rotation = PI
	wrist.add_child(weapon_art)
	part_body16 = _part16("Body", load(str(config.get("arm_path", folder + "Body.png"))), config.body_pivot)
	knife_arm16 = KnifeArm.new()
	part_body16.add_child(knife_arm16)
	knife_arm16.setup(part_body16 as Sprite2D, wrist, config.elbow, ARM_POSES.get(current_look, []))
	if Choice.Special.HEROES.has(current_look):
		var tint := Color("ffa456") if current_look == "jackal" else Color("63ebff")
		part_body16.modulate = tint
		left.modulate = tint
		right.modulate = tint
		part_head16 = _part16("Head", Choice.portrait(current_look), Vector2(200,200))
		part_head16.rotation = -PI / 2
		part_head16.scale = Vector2.ONE * 0.94
	elif Choice.SCOUTS.has(current_look) or Choice.CHAMPIONS.has(current_look):
		var design := String(Choice.SCOUTS.get(current_look, current_look))
		var dyes := {"russet":"ff915a","nitro":"cef750","trek":"f5cd84","echo":"44eced","mei":"ff77be", "vesper":"ffe9bc","volt":"6aafff","asp":"57f495","fathom":"ff9751","hex":"d382ff","anpu":"ffdb6b", "buck":"efa15d", "snap":"ff6a39", "zuri":"73ffde", "bandit":"b2adca", "pixel":"ffed6b", "pilot":"fff1dc", "cherry":"ffbfef", "frog":"b0ffaa", "wizard":"d6abff", "hardhat":"ffda9e", "panda":"acffe3", "gold_knight":"ffdc97", "marsh":"ff7562", "hollow":"70ffee", "relay":"d9eaff", "astral":"d492ff", "hornet":"ffb575", "bamboo":"77ff9e", "yellow_goggles":"ffda83", "reef":"bfcdf0", "blue_swat":"ffc6df", "crag":"ff8157", "crimson_blade":"ffcaca", "frost_tech":"e4ab65", "green_ghillie":"c285ff", "red_samurai":"ff9640", "purple_reaper":"927f9a"}
		var dye := Color(dyes[design])
		if not config.has("arm_path"): part_body16.modulate = dye
		left.modulate = dye
		right.modulate = dye
		var head_art := Choice.portrait(current_look)
		var extent := head_art.get_size()
		# South-facing heads rotate once into the same local +X as the glove.
		var south := Choice.NEW_STANDARDS.has(design) or Choice.CHAMPIONS.has(design) or design in ["pilot", "hardhat", "panda"]
		var anchor := Vector2(0.5, 0.5) if south else Vector2(0.57 if design == "wizard" else 0.51, 0.5)
		part_head16 = _part16("Head", head_art, extent * anchor)
		var angles := {"frog": -21, "cherry": -15, "wizard": -30}
		part_head16.rotation = deg_to_rad(float(angles.get(design, -90)))
		var local_extent := Vector2(extent.y, extent.x) if south else extent
		part_head16.scale = Vector2.ONE * minf(420.0 / local_extent.x, 356.0 / local_extent.y)
	else:
		part_head16 = _part16("Head", load(folder + "Head.png"), config.head_pivot)
	head_pivot = part_head16

func _configure_pose16() -> void:
	pose16 = ProceduralPose16.new()
	if not costume.is_empty():
		pose16.configure(visual, [wrist, part_body16, part_head16], part_head16, [part_left16], [part_right16], {"body_length": float(costume.body_length), "forward": 1.0, "compact_runner": true})
	else:
		var torso := visual.get_node("ReferenceBody") as Node2D
		pose16.configure(visual, [torso, knife_shoulder, free_shoulder, head_pivot], head_pivot, [leg_a, ankle_a], [leg_b, ankle_b], {"body_length": 900.0, "forward": -1.0})
	pose16.set_attack_speed(attack_speed16)

func _setup_red_scarf() -> void:
	centre = Vector2(970.0,390.0)
	var shoulder := Vector2(950.0,154.0)
	var elbow := Vector2(635.0,135.0)
	wrist_anchor = Vector2(529.0,300.0)
	weapon_fist = _v(Meta.HAND_GRIP_CENTRES.red_scarf)
	_body(RED_TORSO,Vector2(654.0,51.0))
	knife_shoulder = _shoulder("KnifeShoulder",RED_UPPER,shoulder,Vector2(524.0,6.0))
	knife_elbow = _elbow_pivot(knife_shoulder,RED_FOREARM,elbow,shoulder,Vector2(468.0,60.0))
	wrist = _wrist_pivot(knife_elbow,RED_HAND,wrist_anchor,elbow,_v(Meta.RED_HAND_ORIGIN))
	free_shoulder = _shoulder("FreeShoulder",RED_FREE_ARM,Vector2(990.0,625.0),Vector2(534.0,450.0))
	free_pivot = _hand_pivot(free_shoulder,"ReferenceFreeHand",RED_FREE_HAND,Vector2(690.0,590.0),Vector2(990.0,625.0),Vector2(534.0,451.0))
	head_pivot = _shoulder("ReferenceHead",RED_HEAD,Vector2(1040.0,390.0),Vector2(856.0,218.0))

func _setup_new_look() -> void:
	var data: Dictionary = Meta.LOOK_DATA[current_look]
	var origins: Dictionary = data.origins
	centre = _v(data.centre)
	hip_a = _v(data.hip_a)
	hip_b = _v(data.hip_b)
	var shoulder := _v(data.shoulder)
	var elbow := _v(data.elbow)
	wrist_anchor = _v(data.wrist)
	weapon_fist = _v(Meta.HAND_GRIP_CENTRES[current_look])
	var free_anchor := _v(data.free_shoulder)
	var folder := ROOT + current_look + "/"
	_body(load(folder + "torso.png"),_v(origins.torso))
	knife_shoulder = _shoulder("KnifeShoulder",load(folder + "upper.png"),shoulder,_v(origins.upper))
	knife_elbow = _elbow_pivot(knife_shoulder,load(folder + "forearm.png"),elbow,shoulder,_v(origins.forearm))
	wrist = _wrist_pivot(knife_elbow,load(folder + "hand.png"),wrist_anchor,elbow,_v(origins.hand))
	free_shoulder = _shoulder("FreeShoulder",load(folder + "free_arm.png"),free_anchor,_v(origins.free_arm))
	# New references do not provide a separate face or free-hand frame.  They
	# stay within their parent layer rather than inventing hidden pixels.
	free_pivot = Node2D.new()
	free_pivot.name = "FreeHandAnchor"
	free_shoulder.add_child(free_pivot)
	head_pivot = Node2D.new()
	head_pivot.name = "HeadAnchor"
	visual.add_child(head_pivot)

func _setup_repaired_guard() -> void:
	# One coherent upper arm+hand and one coherent free arm avoid the old
	# dangling cut fragments. Both shoulders still swing; the chosen weapon
	# remains a separate wrist child and no art is changed for other looks.
	var data: Dictionary = Meta.LOOK_DATA[current_look]
	var origins: Dictionary = RepairMeta.ORIGINS[current_look]
	centre = _v(data.centre)
	hip_a = _v(data.hip_a)
	hip_b = _v(data.hip_b)
	var shoulder := _v(data.shoulder)
	wrist_anchor = _v(data.wrist)
	weapon_fist = _v(Meta.HAND_GRIP_CENTRES[current_look])
	var folder := "res://assets/characters/character-repair/" + current_look + "/"
	_body(load(folder + "body.png"), _v(origins.body))
	knife_shoulder = Node2D.new()
	knife_shoulder.name = "KnifeShoulder"
	knife_shoulder.position = shoulder - centre
	visual.add_child(knife_shoulder)
	knife_elbow = Node2D.new()
	knife_elbow.name = "KnifeElbow"
	knife_shoulder.add_child(knife_elbow)
	wrist = Node2D.new()
	wrist.name = "KnifeHandPivot"
	wrist.position = wrist_anchor - shoulder
	knife_elbow.add_child(wrist)
	weapon_art = Sprite2D.new()
	weapon_art.name = "SelectedMeleeWeapon"
	weapon_art.centered = false
	weapon_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	wrist.add_child(weapon_art)
	var arm := Sprite2D.new()
	arm.name = "RepairedUpperAndHand"
	arm.centered = false
	arm.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	arm.texture = load(folder + "upper.png")
	arm.position = _v(origins.upper) - shoulder
	knife_shoulder.add_child(arm)
	free_shoulder = _shoulder("FreeShoulder", load(folder + "free_arm.png"), _v(data.free_shoulder), _v(origins.free_arm))
	free_pivot = Node2D.new()
	free_pivot.name = "FreeHandAnchor"
	free_shoulder.add_child(free_pivot)
	head_pivot = Node2D.new()
	head_pivot.name = "HeadAnchor"
	visual.add_child(head_pivot)

# Per-costume motion: idle cycles/sec, stride sway in pixels, attack
# follow-through in pixels, and shoulder trim. Values are in head texels.
const STYLES := [
	[0.84, 11, 18, "e96726"], [0.42, 4, 10, "498eb5"], [0.56, 6, 22, "f5b935"],
	[0.91, 7, 14, "98c615"], [0.50, 12, 9, "b55d2a"], [1.22, 15, 17, "f83d97"],
	[0.38, 5, 21, "9e86ac"], [0.46, 8, 13, "ffc943"], [1.12, 13, 15, "ae53dc"],
	[0.72, 14, 8, "e54e34"], [0.79, 9, 25, "12b8cf"], [1.03, 10, 16, "ff8120"],
	[0.61, 12, 20, "d53839"], [1.65, 6, 12, "ffbe27"], [0.57, 15, 23, "8fbd51"],
	[0.35, 10, 11, "7366db"], [1.45, 3, 9, "bbef36"], [0.48, 5, 26, "d7b48c"]
]
var mantle: Mantle
var style_index := -1
var style_time := 0.0

# Wind-up, contact and follow-through angles. The fourth entry controls
# a secondary oscillation for serrated, powered or flexible weapons.
const SWINGS := {
	"orbit_disc": Vector4(-55, 48, -30, 9), "stingray": Vector4(20,-14,28,3),
	"knife": Vector4(-18, 9, 17, 2), "combat_knife": Vector4(33, -16, -28, 0),
	"karambit": Vector4(-42, 19, 41, 0), "energy_sword": Vector4(9, -3, -7, 3),
	"dagger": Vector4(24, -20, 8, 2), "cleaver": Vector4(-38, 15, 25, 0),
	"mace": Vector4(41, -24, -39, 0), "battle_axe": Vector4(-45, 23, 32, 0),
	"spear": Vector4(-7, 0, 6, 0), "trident": Vector4(14, -5, -16, 0),
	"lightning_blade": Vector4(-24, 8, -12, 8), "flame_sword": Vector4(28, -14, 15, 5),
	"shadow_blade": Vector4(36, -21, -33, 2), "plasma_blade": Vector4(-34, 13, 50, 1),
	"toxic_blade": Vector4(19, -18, -27, 4), "chainsaw": Vector4(-12, 3, 9, 6),
	"scythe": Vector4(50, -26, -42, 0), "hammer": Vector4(-52, 20, 29, 0),
	"magic_staff": Vector4(22, -7, 17, 1), "ninja_sword": Vector4(-31, 14, 35, 5),
	"icefall": Vector4(-29, 6, 21, 2), "auger": Vector4(-5, 4, 10, 9),
	"sakura": Vector4(46, -21, -41, 0), "snapjaw": Vector4(27, -19, -11, 1),
	"starfork": Vector4(-16, 6, -22, 6)
}

func _pose_weapon() -> void:
	if not is_instance_valid(weapon_art): return
	var angle := 0.0
	if state == "attack":
		var arc: Vector4 = SWINGS[current_weapon]
		var t := clampf(elapsed * attack_speed16 / 0.30, 0.0, 1.0)
		angle = arc.x * smoothstep(0.0, 0.2, t)
		angle += (arc.y - arc.x) * smoothstep(0.2, 0.5, t)
		angle += (arc.z - arc.y) * smoothstep(0.5, 0.7, t)
		angle += arc.w * sin(t * TAU * 4.0) * sin(t * PI)
		angle *= 1.0 - smoothstep(0.7, 1.0, t)
	var compact := not costume.is_empty()
	var pivot := Vector2.ZERO if compact else weapon_fist - wrist_anchor
	weapon_art.rotation = (PI if compact else 0.0) + deg_to_rad(angle)
	weapon_art.position = pivot - _v(Meta.WEAPON_GRIP.get(current_weapon, [330,130])).rotated(weapon_art.rotation)

func _style_motion(delta: float) -> void:
	if style_index < 0: return
	style_time += delta
	var style: Array = STYLES[style_index]
	var pulse := sin(style_time * TAU * float(style[0]))
	var step := sin(pose16.stride_phase) * float(pose16.gait_blend)
	var attack: float = pose16.thrust
	var lean := float(style[1]) * step
	var drive := float(style[2]) * attack
	match style_index % 6:
		0: lean += 4.0 * pulse
		1: drive += 6.0 * pulse
		2: lean += 8.0 * attack
		3: drive += absf(step) * 9.0
		4: lean -= 9.0 * attack
		5: drive += 5.0 * absf(pulse) + 4.0 * step
	superior_body.offset = Vector2(lean, drive + 3.0 * pulse) if not dead else Vector2.ZERO
	# Each costume gets its own secondary movement, independent of hit timing.
	mantle.pose(pulse, step, attack)

class Mantle extends Node2D:
	var trim: Color
	var pattern: int
	var accents: Array[Node2D] = []

	func equip() -> void:
		# Two layered pieces sit behind the shoulders. Each profile points
		# towards the back (+X); the face and gripping hand remain clear.
		var shapes := [
			[0, -55, 142, -72, 225, -10, 160, 46, 0, 55], # brush
			[0, -40, 172, -40, 198, 0, 172, 40, 0, 40], # tank
			[0, -66, 198, -100, 128, 0, 210, 58, 0, 68], # forked cape
			[0, -56, 100, -78, 234, -65, 115, 34, 0, 48], # wing
			[0, -46, 225, -45, 156, 0, 225, 45, 0, 46], # bandanna
			[0, -42, 127, -78, 200, 0, 127, 78, 0, 42] # kite
		]
		for side in [-1, 1]:
			var pivot := Node2D.new()
			pivot.position = Vector2(60, side * 180)
			pivot.show_behind_parent = true
			add_child(pivot)
			accents.append(pivot)
			var shape: Array = shapes[pattern % 6]
			for layer in range(3):
				var patch := Polygon2D.new()
				var points := PackedVector2Array()
				for i in range(0, shape.size(), 2):
					points.append(Vector2(shape[i], side * shape[i + 1]))
				patch.polygon = points
				patch.scale = [Vector2.ONE, Vector2(0.9, 0.78), Vector2(0.70, 0.22)][layer]
				patch.color = [Color("151522"), trim, trim.lightened(0.5)][layer]
				pivot.add_child(patch)

	func pose(pulse: float, step: float, impact: float) -> void:
		for i in range(accents.size()):
			var side := -1.0 if i == 0 else 1.0
			var angle := 0.0
			match pattern % 6:
				0: angle = 0.32 * step + 0.16 * pulse + side * 0.31 * impact
				1: angle = side * (0.09 * pulse + 0.25 * impact)
				2: angle = side * (0.15 + 0.52 * impact) - 0.18 * step
				3: angle = side * (0.30 * pulse + 0.26 * absf(step) + 0.37 * impact)
				4: angle = 0.32 * step - 0.3 * impact + side * 0.12 * pulse
				5: angle = side * (0.21 * pulse - 0.18 * impact) + 0.25 * step
			accents[i].rotation = angle
			accents[i].scale.x = 0.84 + (pattern / 6) * 0.12 + 0.13 * impact

	func _draw() -> void:
		var ink := Color("151522")
		# A fitted jacket bridges both shoulders behind the portrait.
		draw_set_transform(Vector2(-46, 0), 0.0, Vector2(0.76, 1.0))
		draw_circle(Vector2.ZERO, 332, ink)
		draw_circle(Vector2.ZERO, 316, trim.darkened(0.45))
		draw_circle(Vector2.ZERO, 288, trim)
		for side in [-1, 1]:
			var p := Vector2(-44, side * 252)
			draw_circle(p, 88, ink)
			draw_circle(p, 74, trim.darkened(0.24))
			draw_arc(p, 58, -2.75, -0.45, 12, trim.lightened(0.36), 14.0, true)

func _setup_superior() -> void:
	style_index = Choice.SUPERIOR_LOOKS.find(current_look)
	visual.scale *= 1.13
	var limb_id := Choice.limb_set(current_look)
	centre = Vector2(970.0, 390.0)
	hip_a = Vector2(1030.0, 335.0)
	hip_b = Vector2(1030.0, 445.0)
	# Each costume has its own palette/details; Jester has different sides.
	var limb_folder := "res://assets/characters/superior-rig-v13/" + limb_id + "/"
	leg_art_a.texture = load(limb_folder + "leg.png")
	leg_art_b.texture = load(limb_folder + ("leg_b.png" if limb_id == "red_samurai" else "leg.png"))
	(ankle_a.get_node("FootArt") as Sprite2D).texture = load(limb_folder + "foot.png")
	(ankle_b.get_node("FootArt") as Sprite2D).texture = load(limb_folder + ("foot_b.png" if limb_id == "red_samurai" else "foot.png"))
	var shoulder := Vector2(758.0, 108.8)
	var elbow := Vector2(571.0, 244.8)
	wrist_anchor = Vector2(527.0, 367.0)
	weapon_fist = wrist_anchor
	var free_anchor := Vector2(979.0, 533.8)
	knife_shoulder = _logical_anchor(visual, "KnifeShoulder", shoulder - centre)
	knife_elbow = _logical_anchor(knife_shoulder, "KnifeElbow", elbow - shoulder)
	wrist = _logical_anchor(knife_elbow, "KnifeHandPivot", wrist_anchor - elbow)
	weapon_art = Sprite2D.new()
	weapon_art.name = "SelectedMeleeWeapon"
	weapon_art.centered = false
	weapon_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	wrist.add_child(weapon_art)
	# Weapon is behind the complete animated gripping hand.
	superior_knife_arm = _superior_arm(knife_shoulder, "KnifeArmArt", load(limb_folder + "knife.png"), shoulder)
	superior_material = ShaderMaterial.new()
	superior_material.shader = SuperiorJointShader
	superior_material.set_shader_parameter("source_size", superior_knife_arm.texture.get_size())
	superior_material.set_shader_parameter("bend_pivot", (elbow - SUPERIOR_ART_ORIGIN) / SUPERIOR_ART_SCALE + Vector2.ONE * SUPERIOR_ART_PADDING)
	superior_material.set_shader_parameter("proximal_pivot", (elbow - SUPERIOR_ART_ORIGIN) / SUPERIOR_ART_SCALE + Vector2.ONE * SUPERIOR_ART_PADDING)
	superior_material.set_shader_parameter("hand_pivot", (wrist_anchor - SUPERIOR_ART_ORIGIN) / SUPERIOR_ART_SCALE + Vector2.ONE * SUPERIOR_ART_PADDING)
	superior_knife_arm.material = superior_material
	free_shoulder = _logical_anchor(visual, "FreeShoulder", free_anchor - centre)
	free_pivot = _logical_anchor(free_shoulder, "FreeHandAnchor", SUPERIOR_FREE_HAND - free_anchor)
	superior_free_arm = _superior_arm(free_shoulder, "FreeArmArt", load(limb_folder + "free.png"), free_anchor)
	superior_free_material = ShaderMaterial.new()
	superior_free_material.shader = SuperiorJointShader
	superior_free_material.set_shader_parameter("source_size", superior_free_arm.texture.get_size())
	superior_free_material.set_shader_parameter("bend_pivot", (free_anchor - SUPERIOR_ART_ORIGIN) / SUPERIOR_ART_SCALE + Vector2.ONE * SUPERIOR_ART_PADDING)
	superior_free_material.set_shader_parameter("proximal_pivot", (free_anchor - SUPERIOR_ART_ORIGIN) / SUPERIOR_ART_SCALE + Vector2.ONE * SUPERIOR_ART_PADDING)
	superior_free_material.set_shader_parameter("hand_pivot", (SUPERIOR_FREE_HAND - SUPERIOR_ART_ORIGIN) / SUPERIOR_ART_SCALE + Vector2.ONE * SUPERIOR_ART_PADDING)
	superior_free_arm.material = superior_free_material
	head_pivot = _logical_anchor(visual, "HeadAnchor", Vector2.ZERO)
	mantle = Mantle.new()
	mantle.pattern = style_index
	mantle.trim = Color(STYLES[style_index][3])
	head_pivot.add_child(mantle)
	mantle.equip()
	# Downward-facing head artwork turns into the rig's local -X direction.
	var face := Choice.portrait(current_look)
	_body(face, centre, 594.0 / maxf(face.get_width(), face.get_height()))
	superior_body = visual.get_node("ReferenceBody") as Sprite2D
	superior_body.centered = true
	superior_body.rotation = PI * 0.5
	free_shoulder.rotation = deg_to_rad(-8.0)
	_update_superior_deformation()

func _superior_arm(parent: Node2D, node_name: String, texture: Texture2D, shoulder: Vector2) -> Sprite2D:
	var part := Sprite2D.new()
	part.name = node_name
	part.centered = false
	part.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	part.texture = texture
	part.position = SUPERIOR_ART_ORIGIN - Vector2.ONE * SUPERIOR_ART_PADDING * SUPERIOR_ART_SCALE - shoulder
	part.scale = Vector2.ONE * SUPERIOR_ART_SCALE
	parent.add_child(part)
	return part

func _logical_anchor(parent: Node2D, anchor_name: String, at: Vector2) -> Node2D:
	var node := Node2D.new()
	node.name = anchor_name
	node.position = at
	parent.add_child(node)
	return node

func _update_superior_deformation() -> void:
	if superior_material == null:
		return
	superior_material.set_shader_parameter("bend_angle", knife_elbow.rotation)
	superior_material.set_shader_parameter("hand_angle", wrist.rotation)
	superior_free_material.set_shader_parameter("hand_angle", free_pivot.rotation)

func _body(texture: Texture2D, origin: Vector2, art_scale: float = 1.0) -> void:
	var torso := Sprite2D.new()
	torso.name = "ReferenceBody"
	torso.centered = false
	torso.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	torso.texture = texture
	torso.position = origin - centre
	torso.scale = Vector2.ONE * art_scale
	visual.add_child(torso)

func _leg_pivot(node_name: String) -> Node2D:
	var node := Node2D.new()
	node.name = node_name
	visual.add_child(node)
	var art := Sprite2D.new()
	art.name = "LegArt"
	art.centered = false
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	art.texture = LEG
	art.offset = Vector2(-4, -60)
	node.add_child(art)
	return node

func _ankle_pivot(node_name: String) -> Node2D:
	var node := Node2D.new()
	node.name = node_name
	visual.add_child(node)
	var art := Sprite2D.new()
	art.name = "FootArt"
	art.centered = false
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	art.texture = FOOT
	art.offset = Vector2(-12, -50)
	art.scale = Vector2(1.0, 1.55)
	node.add_child(art)
	return node

func _shoulder(node_name: String, texture: Texture2D, anchor: Vector2, crop_origin: Vector2, art_scale: float = 1.0) -> Node2D:
	var node := Node2D.new()
	node.name = node_name
	node.position = anchor - centre
	visual.add_child(node)
	var art := Sprite2D.new()
	art.name = "Art"
	art.centered = false
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	art.texture = texture
	art.position = crop_origin - anchor
	art.scale = Vector2.ONE * art_scale
	node.add_child(art)
	return node

func _elbow_pivot(parent: Node2D, texture: Texture2D, elbow: Vector2, shoulder: Vector2, crop_origin: Vector2, art_scale: float = 1.0) -> Node2D:
	var node := Node2D.new()
	node.name = "KnifeElbow"
	node.position = elbow - shoulder
	parent.add_child(node)
	var art := Sprite2D.new()
	art.name = "ForearmArt"
	art.centered = false
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	art.texture = texture
	art.position = crop_origin - elbow
	art.scale = Vector2.ONE * art_scale
	node.add_child(art)
	return node

func _wrist_pivot(parent: Node2D, texture: Texture2D, hand: Vector2, parent_anchor: Vector2, crop_origin: Vector2, art_scale: float = 1.0) -> Node2D:
	var node := Node2D.new()
	node.name = "KnifeHandPivot"
	node.position = hand - parent_anchor
	parent.add_child(node)
	weapon_art = Sprite2D.new()
	weapon_art.name = "SelectedMeleeWeapon"
	weapon_art.centered = false
	weapon_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	node.add_child(weapon_art)
	var art := Sprite2D.new()
	art.name = "HandArt"
	art.centered = false
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	art.texture = texture
	art.position = crop_origin - hand
	art.scale = Vector2.ONE * art_scale
	node.add_child(art)
	return node

func _hand_pivot(parent: Node2D, node_name: String, texture: Texture2D, hand: Vector2, parent_anchor: Vector2, crop_origin: Vector2, art_scale: float = 1.0) -> Node2D:
	var node := Node2D.new()
	node.name = node_name
	node.position = hand - parent_anchor
	parent.add_child(node)
	var art := Sprite2D.new()
	art.name = "HandArt"
	art.centered = false
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	art.texture = texture
	art.position = crop_origin - hand
	art.scale = Vector2.ONE * art_scale
	node.add_child(art)
	return node

func _set_leg(pivot: Node2D, art: Sprite2D, ankle: Node2D, hip: Vector2, target: Vector2, flex_degrees: float) -> void:
	var delta := target - hip
	var direction := delta.angle()
	pivot.position = hip - centre
	pivot.rotation = direction
	# Static uniform scaling respects the original art's proportions. The
	# shared animator translates the leg/foot as a rigid pair, never stretches.
	art.scale = Vector2.ONE * clampf(delta.length() / 346.0, 0.65, 1.25)
	(ankle.get_node("FootArt") as Sprite2D).scale = Vector2.ONE
	ankle.position = target - centre
	ankle.rotation = direction + deg_to_rad(flex_degrees)

func set_knife(id: String) -> void:
	current_weapon = Choice.resolve_weapon(id)
	if weapon_art == null:
		return
	weapon_art.texture = Choice.Special.art(current_weapon) if Choice.Special.BLADES.has(current_weapon) else load(WEAPON_ROOT + current_weapon + "-grip.png")
	_pose_weapon()
	if current_weapon in ["magic_staff", "shadow_blade"]:
		if not is_instance_valid(weapon_aura):
			weapon_aura = WeaponAura.new()
			weapon_aura.name = "EquippedWeaponAura"
			weapon_art.add_child(weapon_aura)
		weapon_aura.configure(current_weapon, weapon_art.texture.get_size())
	elif is_instance_valid(weapon_aura):
		weapon_art.remove_child(weapon_aura)
		weapon_aura.queue_free()
		weapon_aura = null

func _update_leg_visibility() -> void:
	# Feet remain behind the body and stay present in idle, movement and death.
	if is_instance_valid(leg_a): leg_a.visible = true
	if is_instance_valid(leg_b): leg_b.visible = true
	if is_instance_valid(ankle_a): ankle_a.visible = true
	if is_instance_valid(ankle_b): ankle_b.visible = true

func set_moving(value: bool) -> void:
	set_motion(1.0 if value else 0.0, 1.0)

func set_motion(actual_speed: float, maximum_speed: float) -> void:
	moving = actual_speed > 0.01 and not dead
	if pose16 != null: pose16.set_motion(actual_speed if moving else 0.0, maximum_speed)
	if not dead and state in ["idle", "run"]:
		state = "run" if moving else "idle"

func set_attack_speed(value: float) -> void:
	attack_speed16 = clampf(value, 0.25, 4.0)
	if pose16 != null: pose16.set_attack_speed(attack_speed16)

func play_anim(next: String, force: bool = false) -> bool:
	if dead and next != "death": return false
	if next == state and not force: return true
	state = next
	elapsed = 0.0
	return true

func die() -> void:
	dead = true
	moving = false
	if pose16 != null: pose16.set_motion(0.0, 1.0)
	state = "death"
	elapsed = 0.0

func revive() -> void:
	# Restore this same rig in place, without changing the saved attempt.
	dead = false
	moving = false
	state = "idle"
	elapsed = 0.0
	if pose16 != null: pose16.reset()
	if knife_arm16: knife_arm16.apply(0.0)
	_pose_weapon()
	_style_motion(0.0)
	_update_leg_visibility()

func _process(delta: float) -> void:
	if visual == null or pose16 == null or delta < 0.0: return
	elapsed += delta
	pose16.advance(delta, state, elapsed)
	if knife_arm16: knife_arm16.apply(pose16.thrust)
	_pose_weapon()
	_style_motion(delta)
	walk_time = pose16.stride_phase / TAU
	if state == "attack" and elapsed * attack_speed16 >= 0.30:
		state = "run" if moving else "idle"
		elapsed = 0.0
	elif state == "hurt" and elapsed >= 0.15:
		state = "run" if moving else "idle"
		elapsed = 0.0

# Body.png includes both arms. During a stab, draw the same texture on a
# small mesh. The cut at y=330 falls in the clear gap between the fists.
class KnifeArm extends Polygon2D:
	var body: Sprite2D
	var hand: Node2D
	var elbow: Vector2
	var grip: Vector2
	var neutral_angle: float
	var rest := PackedVector2Array()
	var weights := PackedFloat32Array()

	var shaped := false
	var last_amount := -1.0
	var fist_rest: Vector2

	func setup(sprite: Sprite2D, anchor: Node2D, pivot: Vector2, pose: Array) -> void:
		body = sprite
		hand = anchor
		elbow = pivot
		grip = hand.position - body.offset
		neutral_angle = hand.rotation
		position = body.offset
		texture = body.texture
		texture_filter = body.texture_filter
		visible = false
		var size := texture.get_size()
		var source := PackedVector2Array()
		var faces := []
		shaped = not pose.is_empty()
		fist_rest = grip
		if shaped:
			elbow += Vector2(pose[2])
			fist_rest += Vector2(pose[3])
		# Two strips meet on the transparent gap between the gloves. Blend
		# from the shoulder to the elbow, then toward a rigid hand.
		for side in [0, 1]:
			var knife: bool = side == 1
			var joint := pivot if knife else Vector2(302, 90)
			var end := grip if knife else Vector2(414, 240)
			var first := rest.size()
			var columns := [0.0, 190.0, 255.0, 302.0]
			if knife and joint.x > 340.0: columns.append(joint.x)
			columns.append_array([end.x, size.x])
			for x in columns:
				var i := rest.size()
				for y in ([330.0, end.y, size.y] if knife else [0.0, end.y, 330.0]):
					var v := Vector2(x, y)
					source.append(v)
					var weight := smoothstep(190.0, joint.x, x)
					if y == 330.0 and x <= 302.0: weight = 0.0
					if shaped:
						var along := smoothstep(joint.x, end.x, x)
						v += Vector2(pose[side*2]).lerp(pose[side*2+1], along) * weight
					rest.append(v)
					weights.append(weight if knife else 0.0)
				if i > first:
					for j in [i, i + 1]:
						faces.append(PackedInt32Array([j - 3, j, j + 1, j - 2]))
		polygon = rest
		uv = source
		polygons = faces
		if shaped: apply(0.0)

	func apply(amount: float) -> void:
		if is_zero_approx(amount) and not shaped:
			if visible:
				visible = false
				body.self_modulate.a = 1.0
			return
		visible = true
		body.self_modulate.a = 0.0
		var angle := deg_to_rad(30.0) * amount
		if amount != last_amount:
			last_amount = amount
			var points := rest.duplicate()
			for i in range(rest.size()):
				if weights[i] == 0.0: continue
				var target := elbow + (rest[i] - elbow).rotated(angle)
				points[i] = rest[i].lerp(target, weights[i])
			polygon = points
		var fist := elbow + (fist_rest - elbow).rotated(angle)
		hand.position = body.transform * (body.offset + fist)
		hand.rotation = body.rotation + neutral_angle + deg_to_rad(16.0) * amount
