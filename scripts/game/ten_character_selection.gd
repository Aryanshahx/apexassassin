extends RefCounted
## The ten pictured characters live in a new, separate selection file.
## Legacy game saves, progression, and the older five-look file are untouched.
const SAVE_PATH := "user://apex_ten_character_v1.json"
const TEMP_PATH := "user://apex_ten_character_v1.json.tmp"
const LEGACY_SELECTION_PATH := "user://apex_five_look_draft_v1.json"
const LOOKS := ["standard", "shadow", "speed_10", "health_10", "speed_20", "health_20", "speed_30", "health_30", "speed_40", "health_40"]
const SUPERIOR_LOOKS := ["crimson_blade", "frost_tech", "gold_knight", "yellow_goggles", "green_ghillie", "blue_swat", "purple_reaper", "red_samurai", "neon_cyber", "warrior_monk"]
const ALL_LOOKS := LOOKS + SUPERIOR_LOOKS
# Existing owners retain every look. New players unlock Standard looks with
# cash; Superior prices are deliberately higher than the previous 20–60.
const STANDARD_COSTS := {"standard": 0, "shadow": 200, "speed_10": 300, "health_10": 400, "speed_20": 600, "health_20": 800, "speed_30": 1100, "health_30": 1500, "speed_40": 2000, "health_40": 2800}
const SUPERIOR_COSTS := {"crimson_blade": 40, "frost_tech": 40, "gold_knight": 60, "yellow_goggles": 60, "green_ghillie": 80, "blue_swat": 80, "purple_reaper": 100, "red_samurai": 100, "neon_cyber": 120, "warrior_monk": 120}
const WEAPONS := ["knife", "combat_knife", "karambit", "energy_sword", "dagger", "cleaver", "mace", "battle_axe", "spear", "trident", "lightning_blade", "flame_sword", "shadow_blade", "plasma_blade", "toxic_blade", "chainsaw", "scythe", "hammer", "magic_staff", "ninja_sword"]
const DEFAULT_WEAPON := "energy_sword"
# Old weapon choices are still read, but display the closest pictured weapon.
const LEGACY_WEAPON_MAP := {"thor": "hammer", "aurora": "energy_sword", "wolverine": "karambit", "dracula": "shadow_blade", "leviathan": "battle_axe"}
const LOOK_LABELS := {
	"standard": "Standard", "shadow": "Shadow", "speed_10": "Violet Runner", "health_10": "Golden Guard",
	"speed_20": "Wrapped Runner", "health_20": "Fox Guard", "speed_30": "Electric Runner", "health_30": "Flame Guard",
	"speed_40": "Royal Runner", "health_40": "Straw Hat Guard",
	# IDs stay tied to the original save slots; only the visible names/art change.
	"crimson_blade": "Mummy", "frost_tech": "Flame Fighter", "gold_knight": "Hazmat", "yellow_goggles": "Blue Brute",
	"green_ghillie": "Neon Robot", "blue_swat": "Purple Assassin", "purple_reaper": "Hooded Clown", "red_samurai": "Jester", "neon_cyber": "Zombie", "warrior_monk": "Golden Fighter"
}
const WEAPON_LABELS := {"knife": "Knife", "combat_knife": "Combat Knife", "karambit": "Karambit", "energy_sword": "Energy Sword", "dagger": "Dagger", "cleaver": "Cleaver", "mace": "Mace", "battle_axe": "Battle Axe", "spear": "Spear", "trident": "Trident", "lightning_blade": "Lightning Blade", "flame_sword": "Flame Sword", "shadow_blade": "Shadow Blade", "plasma_blade": "Plasma Blade", "toxic_blade": "Toxic Blade", "chainsaw": "Chainsaw", "scythe": "Scythe", "hammer": "Hammer", "magic_staff": "Magic Staff", "ninja_sword": "Ninja Sword"}
const LOOK_NAMES := LOOK_LABELS
const WEAPON_NAMES := WEAPON_LABELS
const SPEED_MULTIPLIERS := {"speed_10": 1.10, "speed_20": 1.20, "speed_30": 1.30, "speed_40": 1.40, "crimson_blade": 1.10, "gold_knight": 1.15, "green_ghillie": 1.20, "purple_reaper": 1.25, "neon_cyber": 1.30}
const HEALTH_MULTIPLIERS := {"health_10": 1.10, "health_20": 1.20, "health_30": 1.30, "health_40": 1.40, "frost_tech": 1.10, "yellow_goggles": 1.15, "blue_swat": 1.20, "red_samurai": 1.25, "warrior_monk": 1.30}

static func speed_multiplier(look: String) -> float:
	return float(SPEED_MULTIPLIERS.get(look, 1.0))

static func health_multiplier(look: String) -> float:
	return float(HEALTH_MULTIPLIERS.get(look, 1.0))

static func bonus_label(look: String) -> String:
	if SPEED_MULTIPLIERS.has(look):
		return "+%d%% SPEED" % roundi((speed_multiplier(look) - 1.0) * 100.0)
	if HEALTH_MULTIPLIERS.has(look):
		return "+%d%% HEALTH" % roundi((health_multiplier(look) - 1.0) * 100.0)
	return "NO BONUS"

static func portrait_path(look: String) -> String:
	if SUPERIOR_LOOKS.has(look):
		return "res://assets/characters/superior-roster-v2/%s.webp" % look
	if look == "standard":
		return "res://assets/characters/five-look-draft/red_scarf/portrait.png"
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
	if id == "standard":
		return true
	if not LOOKS.has(id):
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
	if WEAPONS.has(id):
		return id
	return String(LEGACY_WEAPON_MAP.get(id, DEFAULT_WEAPON))

static func _can_equip_look(id: String) -> bool:
	if SUPERIOR_LOOKS.has(id):
		return _saved_superior_unlocked(id)
	return LOOKS.has(id) and _saved_standard_unlocked(id)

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
	return result

static func portrait(look: String) -> Texture2D:
	return load(portrait_path(look if ALL_LOOKS.has(look) else "standard"))

static func weapon_icon(weapon: String) -> Texture2D:
	return load("res://assets/characters/arsenal-20/%s-icon.png" % resolve_weapon(weapon))

static func save_selection(look: String, weapon: String) -> bool:
	if not _can_equip_look(look) or (not WEAPONS.has(weapon) and not LEGACY_WEAPON_MAP.has(weapon)):
		return false
	weapon = resolve_weapon(weapon)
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
