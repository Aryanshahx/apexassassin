extends RefCounted
## The ten pictured characters live in a new, separate selection file.
## Legacy game saves, progression, and the older five-look file are untouched.
const SAVE_PATH := "user://apex_ten_character_v1.json"
const TEMP_PATH := "user://apex_ten_character_v1.json.tmp"
const LEGACY_SELECTION_PATH := "user://apex_five_look_draft_v1.json"
const ORIGINAL_LOOKS := ["standard", "shadow", "speed_10", "health_10", "speed_20", "health_20", "speed_30", "health_30", "speed_40", "health_40"]
# These two supplied characters are free for every account; old prices and
# existing ownership records remain exactly as they were.
const FREE_ADDED_LOOKS := ["tidal_ronin", "piper"]
# Free access is independent from permanent ownership and paid locker rewards.
static var expanded_roster := true
static var free_roster := false
const TRAIL_TEAM := ["russet", "nitro", "trek", "echo", "mei"]
const NEW_STANDARDS := TRAIL_TEAM + ["buck", "snap", "zuri", "bandit", "pixel"]
const SCOUTS := {
	"russet":"russet", "nitro":"nitro", "trek":"trek", "echo":"echo", "mei":"mei",
	"buck":"buck", "snap":"snap", "zuri":"zuri", "bandit":"bandit", "pixel":"pixel",
	"speed_10": "pilot", "health_10": "frog", "speed_20": "cherry",
	"health_20": "wizard", "speed_30": "hardhat", "health_30": "panda"
}
const BASE_STANDARDS := ["standard", "shadow", "speed_10", "health_10", "speed_20", "health_20", "speed_30", "health_30", "tidal_ronin", "piper"]
# Keep the legacy purchase catalogue and its save slots independent.
const FREE_STANDARDS := BASE_STANDARDS + NEW_STANDARDS
static var ACTIVE_STANDARDS: Array:
	get: return FREE_STANDARDS if expanded_roster else BASE_STANDARDS
const NEW_SKINS := {"standard": "ShadowNinja", "shadow": "Briar"}
const LOOKS := ORIGINAL_LOOKS + FREE_ADDED_LOOKS
const SUPERIOR_LOOKS := ["crimson_blade", "frost_tech", "gold_knight", "yellow_goggles", "green_ghillie", "blue_swat", "purple_reaper", "red_samurai", "neon_cyber", "warrior_monk", "reef", "hollow", "bamboo", "hornet", "marsh", "astral", "relay", "crag"]
const ALL_LOOKS := LOOKS + SUPERIOR_LOOKS
# Existing owners retain every look. New players unlock Standard looks with
# cash; Superior prices are deliberately higher than the previous 20–60.
const STANDARD_COSTS := {"russet": 2200, "nitro": 4200, "trek": 3200, "echo": 1500, "mei": 1650, "buck": 700, "snap": 750, "zuri": 850, "bandit": 950, "pixel": 1050, "standard": 0, "shadow": 600, "speed_10": 900, "health_10": 1200, "speed_20": 1800, "health_20": 2400, "speed_30": 3300, "health_30": 4500, "speed_40": 6000, "health_40": 8400, "tidal_ronin": 0, "piper": 0}
const SUPERIOR_COSTS := {"vesper": 250, "volt": 250, "asp": 320, "fathom": 320, "hex": 400, "anpu": 400, "crimson_blade": 120, "frost_tech": 120, "gold_knight": 180, "yellow_goggles": 180, "green_ghillie": 240, "blue_swat": 240, "purple_reaper": 300, "red_samurai": 300, "neon_cyber": 360, "warrior_monk": 360, "reef": 240, "hollow": 240, "bamboo": 300, "hornet": 300, "marsh": 360, "astral": 360, "relay": 360, "crag": 360}
# A queued old locker must retain the replacement reward promised at creation.
const LEGACY_SUPERIOR_COSTS := {"crimson_blade": 40, "frost_tech": 40, "gold_knight": 60, "yellow_goggles": 60, "green_ghillie": 80, "blue_swat": 80, "purple_reaper": 100, "red_samurai": 100, "neon_cyber": 120, "warrior_monk": 120}
const WEAPONS := ["knife", "combat_knife", "karambit", "energy_sword", "dagger", "cleaver", "mace", "battle_axe", "spear", "trident", "lightning_blade", "flame_sword", "shadow_blade", "plasma_blade", "toxic_blade", "chainsaw", "scythe", "hammer", "magic_staff", "ninja_sword", "icefall", "auger", "sakura", "snapjaw", "starfork"]
const DEFAULT_WEAPON := "energy_sword"
# The existing starter stays free. Each other visual weapon has one published
# currency and price; all retain the same combat stats as before.
const WEAPON_PRICES := {
	"icefall": {"currency": "cash", "amount": 2800},
	"auger": {"currency": "cash", "amount": 4200},
	"sakura": {"currency": "cash", "amount": 5500},
	"snapjaw": {"currency": "diamonds", "amount": 90},
	"starfork": {"currency": "diamonds", "amount": 140},
	"energy_sword": {"currency": "free", "amount": 0},
	"knife": {"currency": "cash", "amount": 500},
	"combat_knife": {"currency": "cash", "amount": 800},
	"karambit": {"currency": "cash", "amount": 1200},
	"dagger": {"currency": "cash", "amount": 1600},
	"cleaver": {"currency": "cash", "amount": 2000},
	"mace": {"currency": "cash", "amount": 2400},
	"battle_axe": {"currency": "cash", "amount": 3000},
	"spear": {"currency": "cash", "amount": 3600},
	"hammer": {"currency": "cash", "amount": 4500},
	"chainsaw": {"currency": "cash", "amount": 5000},
	"trident": {"currency": "diamonds", "amount": 30},
	"lightning_blade": {"currency": "diamonds", "amount": 45},
	"flame_sword": {"currency": "diamonds", "amount": 50},
	"shadow_blade": {"currency": "diamonds", "amount": 65},
	"plasma_blade": {"currency": "diamonds", "amount": 80},
	"toxic_blade": {"currency": "diamonds", "amount": 85},
	"scythe": {"currency": "diamonds", "amount": 100},
	"magic_staff": {"currency": "diamonds", "amount": 125},
	"ninja_sword": {"currency": "diamonds", "amount": 150},
}
# Old weapon choices are still read, but display the closest pictured weapon.
const LEGACY_WEAPON_MAP := {"thor": "hammer", "aurora": "energy_sword", "wolverine": "karambit", "dracula": "shadow_blade", "leviathan": "battle_axe"}
const Special := preload("res://scripts/game/specials.gd")
const LOOK_LABELS := {
	"jackal": "Dune Jackal", "nautilus": "Nautilus",
	"russet":"Russet", "nitro":"Nitro", "trek":"Trek", "echo":"Echo", "mei":"Mei",
	"buck":"Buck", "snap":"Snap", "zuri":"Zuri", "bandit":"Bandit", "pixel":"Pixel",
	"standard": "Shadow Ninja", "shadow": "Briar", "speed_10": "Skipper", "health_10": "Hopper",
	"speed_20": "Cherry", "health_20": "Merlin", "speed_30": "Rivet", "health_30": "Patches",
	"speed_40": "Royal Runner", "health_40": "Straw Hat Guard",
	"tidal_ronin": "Tidal Ronin", "piper": "Piper",
	# IDs stay tied to the original save slots; only the visible names/art change.
	"crimson_blade": "Jinx",
	"frost_tech": "Depth",
	"gold_knight": "Aurelia",
	"yellow_goggles": "Cog",
	"green_ghillie": "Nyra",
	"blue_swat": "Coral",
	"purple_reaper": "Vesper",
	"red_samurai": "Roar",
	"neon_cyber": "Night Bat",
	"warrior_monk": "Morel",
	"reef": "Brine",
	"hollow": "Nemo",
	"bamboo": "Viper",
	"hornet": "Pip",
	"marsh": "Oni",
	"astral": "Prism",
	"relay": "Frost",
	"crag": "Cinder",
	"vesper": "Vesper", "volt": "Volt", "asp": "Asp",
	"fathom": "Fathom", "hex": "Hex", "anpu": "Anpu"
}
const WEAPON_LABELS := {"knife": "Fang Saw", "combat_knife": "Jade Cut", "karambit": "Talon", "energy_sword": "Tide Fang", "dagger": "Sun Plume", "cleaver": "Red Chop", "mace": "Urchin", "battle_axe": "Wing Axe", "spear": "Reed Pike", "trident": "Solar Fork", "lightning_blade": "Zig Volt", "flame_sword": "Fire Coil", "shadow_blade": "Bat Hook", "plasma_blade": "Void Ring", "toxic_blade": "Prickle", "chainsaw": "Buzz Saw", "scythe": "Moon Hook", "hammer": "Big Red", "magic_staff": "Eye Wand", "ninja_sword": "Bone Fin", "icefall": "Icefall", "auger": "Brass Auger", "sakura": "Bloom Club", "snapjaw": "Snapjaw", "starfork": "Star Fork"}
const LOOK_NAMES := LOOK_LABELS
const WEAPON_NAMES := WEAPON_LABELS
const SPEED_MULTIPLIERS := {"jackal":1.40, "nitro":1.30, "echo":1.15, "russet":1.20, "vesper": 1.45, "asp": 1.50, "hex": 1.55, "speed_10": 1.1, "speed_20": 1.2, "speed_30": 1.3, "speed_40": 1.4, "crimson_blade": 1.1, "gold_knight": 1.15, "green_ghillie": 1.2, "purple_reaper": 1.25, "neon_cyber": 1.3, "reef": 1.2, "bamboo": 1.25, "marsh": 1.3, "relay": 1.3}
const HEALTH_MULTIPLIERS := {"nautilus":1.75, "trek":1.25, "mei":1.15, "volt": 1.45, "fathom": 1.50, "anpu": 1.55, "health_10": 1.1, "health_20": 1.2, "health_30": 1.3, "health_40": 1.4, "frost_tech": 1.1, "yellow_goggles": 1.15, "blue_swat": 1.2, "red_samurai": 1.25, "warrior_monk": 1.3, "hollow": 1.2, "hornet": 1.25, "astral": 1.3, "crag": 1.3}

# Reuse the articulated limb sets independently of the head and costume.
const LIMBS := ["frost_tech","blue_swat","gold_knight","green_ghillie","warrior_monk","red_samurai","purple_reaper","gold_knight","neon_cyber","crimson_blade","blue_swat","frost_tech","crimson_blade","yellow_goggles","green_ghillie","purple_reaper","neon_cyber","warrior_monk"]

static func limb_set(look: String) -> String:
	return LIMBS[SUPERIOR_LOOKS.find(look)]

# Gallery champions specialize in one stat. Preserve legacy paid balance.
static func _multiplier(look: String, values: Dictionary) -> float:
	var base := float(values.get(look, 1.0))
	return base + 0.25 if expanded_roster and SUPERIOR_LOOKS.has(look) and base > 1.0 else base

static func speed_multiplier(look: String) -> float:
	return _multiplier(look, SPEED_MULTIPLIERS)

static func health_multiplier(look: String) -> float:
	return _multiplier(look, HEALTH_MULTIPLIERS)

static func bonus_label(look: String) -> String:
	if SPEED_MULTIPLIERS.has(look):
		return "+%d%% SPEED" % roundi((speed_multiplier(look) - 1.0) * 100.0)
	if HEALTH_MULTIPLIERS.has(look):
		return "+%d%% HEALTH" % roundi((health_multiplier(look) - 1.0) * 100.0)
	return "NO BONUS"

# Keep the paid catalogue for legacy saves. The expanded gallery reuses sixteen save slots, preserving existing ownership.
const FEATURED := "gold_knight"

const NEW_CHAMPIONS := ["vesper", "volt", "asp", "fathom", "hex", "anpu"]
const CHAMPIONS := [FEATURED, "marsh", "hollow", "relay", "astral", "hornet", "bamboo", "yellow_goggles", "reef", "blue_swat", "crag", "crimson_blade", "frost_tech", "green_ghillie", "red_samurai", "purple_reaper"] + NEW_CHAMPIONS

static func gallery_superiors() -> Array:
	return CHAMPIONS if expanded_roster else SUPERIOR_LOOKS

static func playable(look: String) -> String:
	if expanded_roster and SUPERIOR_LOOKS.has(look) and not CHAMPIONS.has(look): return FEATURED
	return look

static func is_superior(look: String) -> bool:
	return SUPERIOR_LOOKS.has(look) or (expanded_roster and NEW_CHAMPIONS.has(look))

static func visible_slot(look: String) -> String:
	return playable(look) if Special.HEROES.has(look) or ACTIVE_STANDARDS.has(look) or is_superior(look) else "standard"

static func portrait_path(look: String) -> String:
	if NEW_CHAMPIONS.has(look): return "res://assets/characters/summit/%s.webp" % look
	if TRAIL_TEAM.has(look): return "res://assets/characters/scouts/%s.webp" % look
	if SCOUTS.has(look): return "res://assets/characters/scouts/%s.png" % SCOUTS[look]
	if NEW_SKINS.has(look):
		return "res://assets/characters/procedural16/%s/Preview.png" % NEW_SKINS[look]
	if FREE_ADDED_LOOKS.has(look):
		return "res://assets/characters/procedural16/%s/Preview.png" % look
	if SUPERIOR_LOOKS.has(look):
		return "res://assets/characters/summit/%s.png" % look
	return "res://assets/characters/ten-character-update/%s/portrait.png" % look

static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return {}
	var data: Variant = JSON.parse_string(file.get_as_text())
	return data if data is Dictionary else {}

static func _saved_superior_unlocked(id: String) -> bool:
	# Keep this standalone static helper independent of autoload initialization.
	var saved := _read_json("user://apex_save_v3.json")
	var owned: Variant = saved.get("superior_unlocks", {})
	return owned is Dictionary and bool(owned.get(id, false))

static func _legacy_selection_exists() -> bool:
	var old := _read_json(SAVE_PATH)
	# A player may have only the pre-update selection file and no main save.
	# Keep the migration marker when that selection is subsequently rewritten.
	return (not old.is_empty() and (int(old.get("schema", 1)) <= 1 or bool(old.get("legacy_standard_access", false)))) or not _read_json(LEGACY_SELECTION_PATH).is_empty()

static func _saved_standard_unlocked(id: String) -> bool:
	if id == "standard" or FREE_ADDED_LOOKS.has(id):
		return true
	if not STANDARD_COSTS.has(id):
		return false
	var saved := _read_json("user://apex_save_v3.json")
	if saved.is_empty():
		saved = _read_json("user://apex_save_v2.json")
	var owned: Variant = saved.get("standard_unlocks", null)
	if owned is Dictionary:
		return bool(owned.get(id, false))
	# Before this update all Standard looks were free. Never take them away
	# from an existing save or an existing pre-update selection-only player.
	return not saved.is_empty() or _legacy_selection_exists()

static func resolve_weapon(id: String) -> String:
	if Special.BLADES.has(id) or WEAPONS.has(id):
		return id
	return String(LEGACY_WEAPON_MAP.get(id, DEFAULT_WEAPON))

static func _can_equip_look(id: String) -> bool:
	if Special.HEROES.has(id): return Special.owned(id)
	if free_roster and (ACTIVE_STANDARDS.has(id) or is_superior(id)): return true
	if is_superior(id):
		return _saved_superior_unlocked(id)
	return STANDARD_COSTS.has(id) and _saved_standard_unlocked(id)

static func legacy_equipped_weapon() -> String:
	# No old save kept a complete ownership list: retain only the actual last
	# selection plus the starter, rather than guessing previously used items.
	var selected := _read_json(SAVE_PATH)
	if selected.is_empty(): selected = _read_json(LEGACY_SELECTION_PATH)
	return resolve_weapon(String(selected.get("weapon", DEFAULT_WEAPON)))

static func _saved_weapon_unlocked(id: String) -> bool:
	if Special.BLADES.has(id): return Special.owned(id)
	if id == DEFAULT_WEAPON: return true
	if not WEAPONS.has(id): return false
	var saved := _read_json("user://apex_save_v3.json")
	if saved.is_empty(): saved = _read_json("user://apex_save_v2.json")
	var owned: Variant = saved.get("weapon_unlocks", null)
	if owned is Dictionary: return bool(owned.get(id, false))
	return id == legacy_equipped_weapon()

static func _persist_weapon_migration() -> bool:
	# Persist the old equipped entitlement before replacing the selection file.
	# If saving fails, leave the original selection and both wallets unchanged.
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		var state := tree.root.get_node_or_null("GameState")
		if state != null and state.has_method("ensure_weapon_migration_saved"):
			return bool(state.call("ensure_weapon_migration_saved"))
	return true

static func read_selection() -> Dictionary:
	var result := {"look": "standard", "weapon": DEFAULT_WEAPON}
	if FileAccess.file_exists(SAVE_PATH):
		var data := _read_json(SAVE_PATH)
		var look := str(data.get("look", ""))
		if _can_equip_look(look):
			result.look = look
		result.weapon = resolve_weapon(str(data.get("weapon", "")))
	else:
		# Migrate only the independent equipped weapon, without rewriting the
		# older selection or any gameplay/progression data.
		var old := _read_json(LEGACY_SELECTION_PATH)
		result.weapon = resolve_weapon(str(old.get("weapon", "")))
	if not _saved_weapon_unlocked(String(result.weapon)):
		result.weapon = DEFAULT_WEAPON
	return result

static func portrait(look: String) -> Texture2D:
	if Special.HEROES.has(look): return Special.art(look)
	return load(portrait_path(look if ALL_LOOKS.has(look) or NEW_STANDARDS.has(look) or NEW_CHAMPIONS.has(look) else "standard"))

static func weapon_icon(weapon: String) -> Texture2D:
	if Special.BLADES.has(weapon): return Special.art(weapon)
	return load("res://assets/characters/arsenal-20/%s-icon.png" % resolve_weapon(weapon))

static func save_selection(look: String, weapon: String) -> bool:
	if not _can_equip_look(look) or (not WEAPONS.has(weapon) and not Special.BLADES.has(weapon) and not LEGACY_WEAPON_MAP.has(weapon)):
		return false
	weapon = resolve_weapon(weapon)
	if not _saved_weapon_unlocked(weapon) or not _persist_weapon_migration():
		return false
	# Atomic write to our own file: an interrupted selection never overwrites
	# legacy saves, progression, or the previously valid selection.
	var preserve_legacy_access := _legacy_selection_exists()
	var file := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify({"schema": 2, "look": look, "weapon": weapon, "legacy_standard_access": preserve_legacy_access}))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		DirAccess.remove_absolute(TEMP_PATH)
		return false
	if DirAccess.rename_absolute(TEMP_PATH, SAVE_PATH) != OK:
		DirAccess.remove_absolute(TEMP_PATH)
		return false
	return true
