extends Node

const SAVE_PATH := "user://apex_save_v3.json"
const OLD_SAVE_PATH := "user://apex_save_v2.json"
const TOTAL_LEVELS := 2000
const BASE_SPEED := 190.0
const PLAYER_SPEED_MULTIPLIER := 1.20
const VAULT_CHARACTER := "v72_elite"
const LEGACY_VAULT_CHARACTER := "vault_phantom"
const KEY_LEVEL_CHANCE := 0.42
const BASE_HEALTH := 1000.0
# One purchased upgrade still adds one standard enemy hit of protection.
const HEALTH_UPGRADE_AMOUNT := 100.0
# Additive one-time milestones use statistics already present in old saves.
const MISSION_MILESTONES := [
	{"id": "levels_10", "title": "CLEAR 10 LEVELS", "stat": "levels", "goal": 10, "reward": 250, "icon": "key"},
	{"id": "stars_10", "title": "10 THREE-STAR LEVELS", "stat": "stars", "goal": 10, "reward": 400, "icon": "target"},
]

const CHARACTERS := {
	"ronin": {"name": "Ronin", "cost": 0, "speed_bonus": 0.0, "health_bonus": 0.0, "blurb": "Standard raven-blade specialist."},
	"sable": {"name": "Sable", "cost": 20, "speed_bonus": 0.0, "health_bonus": 0.0, "blurb": "Standard night operative."},
	"nova": {"name": "Nova", "cost": 40, "speed_bonus": 0.10, "health_bonus": 0.0, "blurb": "+10% speed twin-blade runner."},
	"aegis": {"name": "Aegis", "cost": 60, "speed_bonus": 0.0, "health_bonus": 0.10, "blurb": "+10% health armored guard."},
	"dash": {"name": "Dash", "cost": 80, "speed_bonus": 0.20, "health_bonus": 0.0, "blurb": "+20% speed courier."},
	"sentinel": {"name": "Sentinel", "cost": 120, "speed_bonus": 0.0, "health_bonus": 0.20, "blurb": "+20% health warden."},
	"sage": {"name": "Sage", "cost": 140, "speed_bonus": 0.30, "health_bonus": 0.0, "blurb": "+30% speed elder."},
	"crimson": {"name": "Crimson", "cost": 180, "speed_bonus": 0.0, "health_bonus": 0.30, "blurb": "+30% health red hood."},
	"fiesta": {"name": "Fiesta", "cost": 220, "speed_bonus": 0.40, "health_bonus": 0.0, "blurb": "+40% speed festival mask."},
	"oni": {"name": "Oni", "cost": 260, "speed_bonus": 0.0, "health_bonus": 0.40, "blurb": "+40% health demon mask."},
	# The twelve user-selected screenshot characters are immediately selectable.
	# Their bonuses match the screenshot; the older roster and its bonuses remain.
	"ref01": {"name": "Bandaged", "cost": 0, "speed_bonus": 0.10, "health_bonus": 0.0, "blurb": "+10% speed"},
	"ref02": {"name": "Orange Beast", "cost": 0, "speed_bonus": 0.0, "health_bonus": 0.10, "blurb": "+10% health"},
	"ref03": {"name": "Yellow Goggles", "cost": 0, "speed_bonus": 0.15, "health_bonus": 0.0, "blurb": "+15% speed"},
	"ref04": {"name": "Blue Beast", "cost": 0, "speed_bonus": 0.0, "health_bonus": 0.15, "blurb": "+15% health"},
	"ref05": {"name": "Green Visor", "cost": 0, "speed_bonus": 0.20, "health_bonus": 0.0, "blurb": "+20% speed"},
	"ref06": {"name": "Purple Outfit", "cost": 0, "speed_bonus": 0.0, "health_bonus": 0.20, "blurb": "+20% health"},
	"ref07": {"name": "Festive Bird", "cost": 0, "speed_bonus": 0.25, "health_bonus": 0.0, "blurb": "+25% speed"},
	"ref08": {"name": "Clown", "cost": 0, "speed_bonus": 0.0, "health_bonus": 0.25, "blurb": "+25% health"},
	"ref09": {"name": "Green Creature", "cost": 0, "speed_bonus": 0.30, "health_bonus": 0.0, "blurb": "+30% speed"},
	"ref10": {"name": "Boxer", "cost": 0, "speed_bonus": 0.0, "health_bonus": 0.30, "blurb": "+30% health"},
	"ref11": {"name": "Blonde and Pink", "cost": 0, "speed_bonus": 0.35, "health_bonus": 0.0, "blurb": "+35% speed"},
	"ref12": {"name": "Green Shell", "cost": 0, "speed_bonus": 0.0, "health_bonus": 0.35, "blurb": "+35% health"},
	# An original secret character, earned only through the three-key lockers.
	"vault_phantom": {"name": "Vault Phantom", "cost": 0, "speed_bonus": 0.15, "health_bonus": 0.15, "blurb": "Legacy locker reward"},
	# Five supplied stills are freely selectable; Elite is the unique key prize.
	"v72_commando": {"name": "Commando", "cost": 0, "speed_bonus": 0.0, "health_bonus": 0.0, "blurb": "Tactical operative"},
	"v72_agent": {"name": "Agent", "cost": 0, "speed_bonus": 0.0, "health_bonus": 0.0, "blurb": "Covert operative"},
	"v72_mercenary": {"name": "Mercenary", "cost": 0, "speed_bonus": 0.0, "health_bonus": 0.0, "blurb": "Experienced fighter"},
	"v72_swat": {"name": "SWAT", "cost": 0, "speed_bonus": 0.0, "health_bonus": 0.0, "blurb": "Armored operative"},
	"v72_hunter": {"name": "Hunter", "cost": 0, "speed_bonus": 0.0, "health_bonus": 0.0, "blurb": "Stealth specialist"},
	"v72_elite": {"name": "Elite", "cost": 0, "speed_bonus": 0.15, "health_bonus": 0.15, "blurb": "Locker reward: +15% speed and health"},

}
const REFERENCE_ORDER := ["ref01", "ref02", "ref03", "ref04", "ref05", "ref06", "ref07", "ref08", "ref09", "ref10", "ref11", "ref12"]
const LEGACY_ORDER := ["ronin", "sable", "nova", "aegis", "dash", "sentinel", "sage", "crimson", "fiesta", "oni"]
# Retain old IDs and their saved stats, but only the six new designs are shown.
const V72_FREE_ORDER := ["v72_commando", "v72_agent", "v72_mercenary", "v72_swat", "v72_hunter"]
const CHARACTER_ORDER := V72_FREE_ORDER + [VAULT_CHARACTER]
# Give previously saved assassins the approved visual style without changing
# their IDs, bonuses, selected state, unlocks or save schema.
const LEGACY_ART_INDEX := {"ronin": 1, "sable": 2, "nova": 3, "aegis": 4, "dash": 5, "sentinel": 6, "sage": 7, "crimson": 8, "fiesta": 9, "oni": 10}

const KNIVES := {
	"standard": {"name": "Standard", "unlock_level": 1, "cost": 0, "damage": 1, "cooldown": 0.32, "range": 54.0},
	"spear": {"name": "Spearpoint", "unlock_level": 16, "cost": 0, "damage": 1, "cooldown": 0.30, "range": 60.0},
	"breaker": {"name": "Breaker", "unlock_level": 31, "cost": 0, "damage": 2, "cooldown": 0.34, "range": 54.0},
	"batwing": {"name": "Batwing", "unlock_level": 36, "cost": 0, "damage": 1, "cooldown": 0.26, "range": 58.0},
	"spearhead": {"name": "Spearhead", "unlock_level": 46, "cost": 0, "damage": 2, "cooldown": 0.30, "range": 62.0},
	"wingblade": {"name": "Wingblade", "unlock_level": 56, "cost": 0, "damage": 2, "cooldown": 0.26, "range": 60.0},
	"crimson": {"name": "Crimson Fang", "unlock_level": 1, "cost": 60, "damage": 2, "cooldown": 0.30, "range": 58.0},
	"hammer": {"name": "Storm Hammer", "unlock_level": 1, "cost": 80, "damage": 3, "cooldown": 0.40, "range": 52.0},
	"sickle": {"name": "Sickle", "unlock_level": 1, "cost": 90, "damage": 2, "cooldown": 0.28, "range": 60.0},
	"claws": {"name": "Triple Claws", "unlock_level": 1, "cost": 110, "damage": 2, "cooldown": 0.24, "range": 56.0},
	"butcher": {"name": "Butcher", "unlock_level": 1, "cost": 130, "damage": 3, "cooldown": 0.34, "range": 56.0},
	"frost": {"name": "Frost Wave", "unlock_level": 1, "cost": 150, "damage": 2, "cooldown": 0.26, "range": 64.0},
	"tree": {"name": "Holiday Tree", "unlock_level": 1, "cost": 170, "damage": 3, "cooldown": 0.32, "range": 58.0},
	"candy": {"name": "Candy Cane", "unlock_level": 1, "cost": 190, "damage": 2, "cooldown": 0.22, "range": 60.0},
	"bat": {"name": "Slugger", "unlock_level": 1, "cost": 210, "damage": 4, "cooldown": 0.42, "range": 54.0},
	"vip": {"name": "VIP Star", "unlock_level": 1, "cost": 260, "damage": 3, "cooldown": 0.24, "range": 66.0},
	"apex": {"name": "Apex Edge", "unlock_level": 1, "cost": 320, "damage": 4, "cooldown": 0.26, "range": 68.0},
}
const KNIFE_ORDER := ["standard", "spear", "breaker", "batwing", "spearhead", "wingblade", "crimson", "hammer", "sickle", "claws", "butcher", "frost", "tree", "candy", "bat", "vip", "apex"]

var gems: int = 0
var cash: int = 119
var current_level: int = 1
var unlocked_level: int = 1
var total_kills: int = 0
var flawless_count: int = 0
var mission1_claimed := false
var mission2_claimed := false
var mission3_claimed := false
# The first three old boolean claims remain separate and unmodified.
var mission_claims := {}
# New fields are additive. Unknown/removed mission claims are retained.
var superior_unlocks := {}
# Additive ownership for the current Standard-look roster.
var standard_unlocks := {"standard": true}
# The current 20-weapon selection is separate from the legacy combat knives.
# Store new ownership additively; never alter old combat stats or loadouts.
var weapon_unlocks := {"energy_sword": true}
var _weapon_migration_pending := false
var pending_bonus_level := 0
var completed_bonus_levels := {}
var active_bonus_level := 0
var sound_enabled := true
var haptics_enabled := true
var upgrades := {"health": 0, "damage": 0, "speed": 0}
var selected_assassin := "ronin"
var unlocked_assassins := {"ronin": true}
var selected_knife := "standard"
var unlocked_knives := {"standard": true}
var best_stars := {}
var last_wheel_day := ""
# The exact last committed prize is additive; old saves may have no details.
var last_wheel_result := {}
# Key/locker fields are additive: old schema-4 saves continue to load intact.
var keys_collected := 0
var key_levels_claimed := {}
var locker_board := {}
# Presentation-only postponement; never serialized or used to alter a board.
var locker_deferred16 := false
# Additive fields keep all earlier schema-4 progress and locker boards intact.
# The stock belongs to the player, not an individual level.
const PEAK_SKILL_PRICES := {"grenade": 100, "smoke": 75}
const PEAK_SKILL_STOCK_LIMIT := 9999
# Capacity applies to one level attempt; owned excess stays in the old stock.
# Coverage levels increase actual and rendered effect radius together.
const PEAK_UPGRADE_MAX := 3
# Permanent upgrade prices are three times Refresh 13; refill prices stay unchanged.
const PEAK_CAPACITY_PRICES := {"grenade": [1800, 3600], "smoke": [1350, 2700]}
const PEAK_COVERAGE_PRICES := {"grenade": [2700, 5400], "smoke": [2025, 4050]}
const PEAK_COVERAGE_MULTIPLIERS := [1.0, 1.25, 1.50]
const KEY_AD_DAILY_LIMIT := 3
# The ad unit never determines the value: these disclosed amounts are fixed.
const REWARDED_CURRENCY_AMOUNTS := {"cash": 500, "diamonds": 10}
const KEY_RESERVE_LIMIT := 9999
# The old daily fields remain in the save for backwards compatibility, but
# Daily Rewards is no longer offered or credited. Existing balances are kept.
const LEGACY_DAILY_REWARD_STEPS := 7
var daily_reward_index := 0
var last_daily_reward_day := ""

# A completed run advances one persistent streak. A defeat resets only the
# streak, never rewards already earned. Separate counts allow unclaimed prizes
# from many cycles (and from before a defeat) to remain independently payable.
const WIN_STREAK_MILESTONES := [
	{"wins": 3, "kind": "cash", "amount": 100},
	{"wins": 5, "kind": "diamonds", "amount": 5},
	{"wins": 7, "kind": "key", "amount": 1},
]
const WIN_STREAK_CYCLE := 7
const MAX_STREAK_INTEGER := 9223372036854775807
var win_streak := 0
var streak_pending := {"cash": 0, "diamonds": 0, "key": 0}
# Node counters preserve distinct earned claims across a loss and long streaks.
var streak_node_pending := {}
var streak_30_pending := 0
const OFFERS := preload("res://scripts/game/specials.gd")
var special_views := {}

func credit_special(id: String) -> bool:
	if not OFFERS.ITEMS.has(id): return false
	var count := int(special_views.get(id, 0))
	if count >= OFFERS.REQUIRED: return true
	special_views[id] = count + 1
	if save_game(): return true
	if count == 0: special_views.erase(id)
	else: special_views[id] = count
	return false

var peak_stock := {"grenade": 3, "smoke": 3}
var peak_capacity_level := {"grenade": 1, "smoke": 1}
var peak_coverage_level := {"grenade": 1, "smoke": 1}
# If a locker board is already pending, extra rewarded keys are held for the
# next board rather than being silently lost. This is separate from the 3/3 UI.
var key_reserve := 0
# Device-local calendar day, matching the existing wheel. This is not tamper-proof.
var key_ad_day := ""
var key_ad_views := 0
# Keep immutable level data and depot textures alive across level changes. This
# avoids re-parsing the full 100-level file and re-uploading map art every win.
# A won attempt is journaled before the result appears.  Completion, cash,
# progression and the idempotency receipt are committed in one save on collect.
const REVIVE_DIAMOND_COST := 50
var pending_victory15 := {}
var victory_serial15 := 0
var victory_receipts15 := {}
var attempt_serial15 := 0
var last_revive_attempt15 := 0
# An unconfirmed diamond revive is refunded on the next load, rather than
# charging a player when the process dies before the in-memory revive begins.
var revive_escrow15 := {}

var _level_catalog: Array = []
var _depot_texture_cache := {}

func level_data(number: int) -> Dictionary:
	if _level_catalog.is_empty():
		var f := FileAccess.open("res://data/levels/levels.json", FileAccess.READ)
		if f == null:
			push_error("levels.json missing")
			return {}
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		if not parsed is Dictionary or not parsed.has("levels"):
			push_error("Invalid levels.json")
			return {}
		_level_catalog = parsed.levels
	if _level_catalog.is_empty():
		return {}
	var id := clampi(number, 1, TOTAL_LEVELS)
	if id <= 100: return _level_catalog[id - 1]
	# Permute the later 80 authored layouts without mutating the cached source.
	var index := id - 101
	var pass_id := index / 80
	var base := 20 + (index * 37 + pass_id * 13) % 80
	var map: Dictionary = _level_catalog[base].duplicate(true)
	map.id = id
	map.name = "Level %d" % id
	map.reward_cash = completion_cash(id)
	var random := RandomNumberGenerator.new()
	random.seed = 472001 + id * 7919
	# Opening lanes can only increase connectivity. Keep cover around spawn.
	var spawn := Vector2(map.spawn[0] + 0.5, map.spawn[1] + 0.5)
	var removable: Array[int] = []
	for i in map.crates.size():
		var c: Array = map.crates[i]
		if Rect2(c[0], c[1], c[2], c[3]).grow(13).has_point(spawn): continue
		removable.append(i)
	var removed: Array[int] = []
	for i in mini(3 + pass_id % 4, removable.size()):
		removed.append(removable.pop_at(random.randi_range(0, removable.size() - 1)))
	removed.sort()
	removed.reverse()
	for i in removed: map.crates.remove_at(i)
	var flip_x := pass_id % 2 == 1
	var flip_y := pass_id % 4 >= 2
	var width := int(map.width)
	var height := int(map.height)
	for rect in map.walls + map.crates:
		if flip_x: rect[0] = width - rect[0] - rect[2]
		if flip_y: rect[1] = height - rect[1] - rect[3]
	var cells: Array = [map.spawn] + map.get("source_grass", [])
	for guard in map.guards:
		if flip_x:
			guard.x = width - 1 - guard.x
			guard.face = 180 - guard.face
		if flip_y:
			guard.y = height - 1 - guard.y
			guard.face = -guard.face
		cells.append_array(guard.route)
	for tile in cells:
		if flip_x: tile[0] = width - 1 - tile[0]
		if flip_y: tile[1] = height - 1 - tile[1]
	for i in range(map.guards.size() - 1, 0, -1):
		var j := random.randi_range(0, i)
		var swap: Dictionary = map.guards[i]
		map.guards[i] = map.guards[j]
		map.guards[j] = swap
	return map

func completion_cash(number: int, bonus := false) -> int:
	return (100 if bonus else 50) + mini(number, 100) * 5 + maxi(0, number - 100) * 65 / 100

# Prices and rewards use the highest unlocked chapter so replaying an
# earlier map cannot change a quote, and pending rewards never lose value.
func economy_tier() -> int:
	return clampi((unlocked_level - 1) / 100, 0, 19)

func _price(base: int, premium := false) -> int:
	return base + base * economy_tier() * (5 if premium else 10) / 100

func character_price(id: String, superior: bool) -> int:
	var catalogue = load("res://scripts/game/ten_character_selection.gd")
	var costs: Dictionary = catalogue.SUPERIOR_COSTS if superior else catalogue.STANDARD_COSTS
	return _price(int(costs.get(id, 0)), superior)

func weapon_price(id: String) -> Dictionary:
	var catalogue = load("res://scripts/game/ten_character_selection.gd")
	if not catalogue.WEAPON_PRICES.has(id): return {}
	var item: Dictionary = catalogue.WEAPON_PRICES[id].duplicate()
	item.amount = _price(int(item.amount), item.currency == "diamonds")
	return item

func peak_refill_price(kind: String) -> int:
	return _price(int(PEAK_SKILL_PRICES.get(kind, 0)))

func streak_milestones() -> Array:
	var rewards := WIN_STREAK_MILESTONES.duplicate(true)
	rewards[0].amount += 20 * economy_tier()
	rewards[1].amount += economy_tier()
	return rewards

func wheel_prize(index: int, tier := -1) -> Dictionary:
	var item: Dictionary = WHEEL_PRIZES[index].duplicate()
	var step := economy_tier() if tier < 0 else tier
	item.amount += int(item.amount) * step * (2 if item.kind == "cash" else 1) / 10
	return item


func depot_textures() -> Dictionary:
	if _depot_texture_cache.is_empty():
		for color in ["blue", "red", "olive"]:
			for part in ["cap_a", "cap_b", "cap_l", "cap_r", "mid", "mid_h", "depth", "depth_h"]:
				_depot_texture_cache[color + "_" + part] = load("res://assets/environment/depot/c_%s_%s.png" % [color, part])
	return _depot_texture_cache

func _ready() -> void:
	load_game()

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var p: Variant = JSON.parse_string(f.get_as_text())
	return p if p is Dictionary else {}

func _load_standard_unlocks(saved: Dictionary) -> void:
	standard_unlocks = {"standard": true}
	var owned: Variant = saved.get("standard_unlocks", null)
	if owned is Dictionary:
		for id in owned:
			# Preserve future/unknown entitlement IDs, just like other unlocks.
			if bool(owned[id]): standard_unlocks[String(id)] = true
		return
	var catalogue = load("res://scripts/game/ten_character_selection.gd")
	# Existing saves and pre-update selection-only players already had free
	# access to all ten Standards. Newly created schema-2 selections do not
	# accidentally grant everything on the next launch.
	if not saved.is_empty() or catalogue._legacy_selection_exists():
		for id in catalogue.LOOKS: standard_unlocks[String(id)] = true

func _load_weapon_unlocks(saved: Dictionary) -> void:
	var catalogue = load("res://scripts/game/ten_character_selection.gd")
	weapon_unlocks = {catalogue.DEFAULT_WEAPON: true}
	var owned: Variant = saved.get("weapon_unlocks", null)
	if owned is Dictionary:
		for id in owned:
			if bool(owned[id]): weapon_unlocks[String(id)] = true
		_weapon_migration_pending = false
		return
	# Old saves granted all weapons for free. The user requested that only the
	# starter and last-equipped weapon carry over to the new purchase system.
	weapon_unlocks[catalogue.legacy_equipped_weapon()] = true
	_weapon_migration_pending = not saved.is_empty() or FileAccess.file_exists(catalogue.SAVE_PATH) or FileAccess.file_exists(catalogue.LEGACY_SELECTION_PATH)

func ensure_weapon_migration_saved() -> bool:
	return not _weapon_migration_pending or save_game()

func load_game() -> void:
	special_views.clear()
	# Missing fields in existing saves receive the same initial three of each.
	peak_stock = {"grenade": 3, "smoke": 3}
	peak_capacity_level = {"grenade": 1, "smoke": 1}
	peak_coverage_level = {"grenade": 1, "smoke": 1}
	key_reserve = 0
	key_ad_day = ""
	key_ad_views = 0
	last_wheel_result = {}
	daily_reward_index = 0
	last_daily_reward_day = ""
	win_streak = 0
	streak_pending = {"cash": 0, "diamonds": 0, "key": 0}
	streak_node_pending = {}
	streak_30_pending = 0
	pending_victory15 = {}
	victory_serial15 = 0
	victory_receipts15 = {}
	attempt_serial15 = 0
	last_revive_attempt15 = 0
	revive_escrow15 = {}
	var p := _read_json(SAVE_PATH)
	if p.is_empty():
		p = _read_json(OLD_SAVE_PATH)
	_load_standard_unlocks(p)
	_load_weapon_unlocks(p)
	if p.is_empty():
		return
	gems = maxi(0, int(p.get("gems", 0)))
	cash = maxi(0, int(p.get("cash", 119)))
	current_level = clampi(int(p.get("current_level", 1)), 1, TOTAL_LEVELS)
	unlocked_level = clampi(int(p.get("unlocked_level", 1)), 1, TOTAL_LEVELS)
	total_kills = maxi(0, int(p.get("total_kills", 0)))
	flawless_count = maxi(0, int(p.get("flawless_count", 0)))
	mission1_claimed = bool(p.get("mission1_claimed", false))
	mission2_claimed = bool(p.get("mission2_claimed", false))
	mission3_claimed = bool(p.get("mission3_claimed", false))
	mission_claims = {}
	var saved_missions: Variant = p.get("mission_claims", {})
	if saved_missions is Dictionary:
		for id in saved_missions:
			if bool(saved_missions[id]):
				mission_claims[String(id)] = true
	superior_unlocks = {}
	var saved_superior: Variant = p.get("superior_unlocks", {})
	if saved_superior is Dictionary:
		for id in saved_superior:
			if bool(saved_superior[id]): superior_unlocks[String(id)] = true
	completed_bonus_levels = {}
	var saved_bonus: Variant = p.get("completed_bonus_levels", {})
	if saved_bonus is Dictionary:
		for id in saved_bonus:
			var milestone := int(id)
			if milestone >= 10 and milestone <= TOTAL_LEVELS and milestone % 10 == 0 and bool(saved_bonus[id]):
				completed_bonus_levels[str(milestone)] = true
	pending_bonus_level = int(p.get("pending_bonus_level", 0))
	if pending_bonus_level < 10 or pending_bonus_level > TOTAL_LEVELS or pending_bonus_level % 10 != 0 or bool(completed_bonus_levels.get(str(pending_bonus_level), false)):
		pending_bonus_level = 0
	active_bonus_level = 0
	sound_enabled = bool(p.get("sound_enabled", true))
	haptics_enabled = bool(p.get("haptics_enabled", true))
	var old_sel: Variant = p.get("selected_assassin", "ronin")
	if old_sel is String and CHARACTERS.has(old_sel):
		selected_assassin = old_sel
	elif old_sel is int or old_sel is float:
		selected_assassin = "nova" if int(old_sel) == 1 else "ronin"
	else:
		# Removed v0.5.6 roster IDs are no longer playable. Keep every other
		# saved field and fall back safely to the original free assassin.
		selected_assassin = "ronin"
	var u: Variant = p.get("upgrades", {})
	if u is Dictionary:
		for k in upgrades:
			upgrades[k] = clampi(int(u.get(k, 0)), 0, 5)
	var unlocked: Variant = p.get("unlocked_assassins", {})
	unlocked_assassins = {}
	if unlocked is Dictionary:
		for k in unlocked:
			# Do not discard old/unknown entitlement fields during migration.
			if bool(unlocked[k]):
				unlocked_assassins[k] = true
	unlocked_assassins["ronin"] = true
	# The old unique locker prize becomes Elite at no extra cost. Keep the
	# original ID and a selected legacy character's existing gameplay bonuses.
	if bool(unlocked_assassins.get(LEGACY_VAULT_CHARACTER, false)):
		unlocked_assassins[VAULT_CHARACTER] = true
	if not is_unlocked(selected_assassin):
		selected_assassin = "ronin"
	selected_knife = String(p.get("selected_knife", "standard"))
	if not KNIVES.has(selected_knife):
		selected_knife = "standard"
	var uk: Variant = p.get("unlocked_knives", {})
	if uk is Dictionary:
		for k in uk:
			if KNIVES.has(k) and bool(uk[k]):
				unlocked_knives[k] = true
	unlocked_knives["standard"] = true
	_refresh_level_knives()
	if not is_knife_unlocked(selected_knife):
		selected_knife = "standard"
	var stars: Variant = p.get("best_stars", {})
	if stars is Dictionary:
		best_stars = stars
	last_wheel_day = String(p.get("last_wheel_day", ""))
	last_wheel_result = _validated_wheel_result(p.get("last_wheel_result", {}))
	daily_reward_index = clampi(int(p.get("daily_reward_index", 0)), 0, LEGACY_DAILY_REWARD_STEPS - 1)
	var saved_daily_day := String(p.get("last_daily_reward_day", ""))
	last_daily_reward_day = saved_daily_day if _valid_daily_day(saved_daily_day) else ""
	win_streak = maxi(0, int(p.get("win_streak", 0)))
	var saved_streak_pending: Variant = p.get("streak_pending", {})
	if saved_streak_pending is Dictionary:
		for kind in streak_pending:
			streak_pending[kind] = maxi(0, int(saved_streak_pending.get(kind, 0)))
	var saved_nodes: Variant = p.get("streak_node_pending", {})
	if saved_nodes is Dictionary: streak_node_pending = saved_nodes.duplicate(true)
	# Earlier saves never had the 30-win bonus. A currently active streak at
	# or beyond 30 earned it once, even if the update arrived after that win.
	streak_30_pending = maxi(0, int(p.get("streak_30_pending", 1 if win_streak >= 30 else 0)))
	_reconcile_streak_nodes()
	keys_collected = clampi(int(p.get("keys_collected", 0)), 0, 2)
	key_levels_claimed = {}
	var saved_keys: Variant = p.get("key_levels_claimed", {})
	if saved_keys is Dictionary:
		for k in saved_keys:
			var number := int(k)
			if number >= 1 and number <= TOTAL_LEVELS and bool(saved_keys[k]):
				key_levels_claimed[str(number)] = true
	locker_board = _validated_locker_board(p.get("locker_board", {}))
	var views: Variant = p.get("special_views", {})
	if views is Dictionary:
		for id in OFFERS.ITEMS:
			if views.get(id) is float or views.get(id) is int:
				special_views[id] = clampi(int(views[id]), 0, OFFERS.REQUIRED)
	var saved_skills: Variant = p.get("peak_stock", {})
	if saved_skills is Dictionary:
		for kind in PEAK_SKILL_PRICES:
			peak_stock[kind] = clampi(int(saved_skills.get(kind, 3)), 0, PEAK_SKILL_STOCK_LIMIT)
	var saved_capacity: Variant = p.get("peak_capacity_level", null)
	if saved_capacity is Dictionary:
		for kind in PEAK_SKILL_PRICES:
			peak_capacity_level[kind] = clampi(int(saved_capacity.get(kind, 1)), 1, PEAK_UPGRADE_MAX)
	# A save without these newly introduced levels starts at one carry slot;
	# every previously purchased item remains in peak_stock as usable reserve.
	var saved_coverage: Variant = p.get("peak_coverage_level", {})
	if saved_coverage is Dictionary:
		for kind in PEAK_SKILL_PRICES:
			peak_coverage_level[kind] = clampi(int(saved_coverage.get(kind, 1)), 1, PEAK_UPGRADE_MAX)
	key_reserve = clampi(int(p.get("key_reserve", 0)), 0, KEY_RESERVE_LIMIT)
	key_ad_day = String(p.get("key_ad_day", ""))
	key_ad_views = clampi(int(p.get("key_ad_views", 0)), 0, KEY_AD_DAILY_LIMIT)
	victory_serial15 = maxi(0, int(p.get("victory_serial15", 0)))
	attempt_serial15 = maxi(0, int(p.get("attempt_serial15", 0)))
	last_revive_attempt15 = maxi(0, int(p.get("last_revive_attempt15", 0)))
	var saved_receipts: Variant = p.get("victory_receipts15", {})
	if saved_receipts is Dictionary:
		for receipt_id in saved_receipts:
			var receipt: Variant = saved_receipts[receipt_id]
			if receipt is Dictionary and int(receipt_id) > 0 and int(receipt.get("base", 0)) > 0 and int(receipt.get("multiplier", 0)) in [1, 2, 4, 6]:
				victory_receipts15[String(receipt_id)] = {"base": int(receipt.base), "multiplier": int(receipt.multiplier)}
	pending_victory15 = _validated_pending_victory15(p.get("pending_victory15", {}))
	if not pending_victory15.is_empty():
		victory_serial15 = maxi(victory_serial15, int(pending_victory15.id))
	# Owners of the old campaign finish can continue without replaying 100.
	# A pending victory must still be collected through its original receipt.
	if pending_victory15.is_empty() and unlocked_level == 100 and int(best_stars.get("100", 0)) > 0:
		unlocked_level = 101
		if current_level == 100: current_level = 101
	var saved_escrow: Variant = p.get("revive_escrow15", {})
	if saved_escrow is Dictionary and int(saved_escrow.get("attempt", 0)) > 0 and int(saved_escrow.get("cost", 0)) == REVIVE_DIAMOND_COST:
		revive_escrow15 = {"attempt": int(saved_escrow.attempt), "cost": REVIVE_DIAMOND_COST}
		# Loading means the old level instance no longer exists. Refund only an
		# unconfirmed charge, in the same atomic save as clearing the escrow.
		recover_revive_escrow15()

func save_game() -> bool:
	var data := {
		"schema": 4, "gems": gems, "cash": cash, "current_level": current_level,
		"unlocked_level": unlocked_level, "total_kills": total_kills,
		"flawless_count": flawless_count,
		"mission1_claimed": mission1_claimed, "mission2_claimed": mission2_claimed,
		"mission3_claimed": mission3_claimed, "mission_claims": mission_claims, "sound_enabled": sound_enabled,
		"haptics_enabled": haptics_enabled, "upgrades": upgrades,
		"selected_assassin": selected_assassin, "unlocked_assassins": unlocked_assassins,
		"selected_knife": selected_knife, "unlocked_knives": unlocked_knives,
		"best_stars": best_stars, "last_wheel_day": last_wheel_day, "last_wheel_result": last_wheel_result,
		"daily_reward_index": daily_reward_index, "last_daily_reward_day": last_daily_reward_day,
		"win_streak": win_streak, "streak_pending": streak_pending,
		"streak_node_pending": streak_node_pending, "streak_30_pending": streak_30_pending,
		"keys_collected": keys_collected, "key_levels_claimed": key_levels_claimed,
		"locker_board": locker_board, "superior_unlocks": superior_unlocks, "standard_unlocks": standard_unlocks,
		"weapon_unlocks": weapon_unlocks,
		"pending_bonus_level": pending_bonus_level, "completed_bonus_levels": completed_bonus_levels,
		"special_views": special_views, "peak_stock": peak_stock, "peak_capacity_level": peak_capacity_level,
		"peak_coverage_level": peak_coverage_level, "key_reserve": key_reserve,
		"key_ad_day": key_ad_day, "key_ad_views": key_ad_views,
		"pending_victory15": pending_victory15, "victory_serial15": victory_serial15,
		"victory_receipts15": victory_receipts15, "attempt_serial15": attempt_serial15,
		"last_revive_attempt15": last_revive_attempt15, "revive_escrow15": revive_escrow15,
	}
	var tmp := SAVE_PATH + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Could not write save file")
		return false
	f.store_string(JSON.stringify(data))
	f.flush()
	var error := f.get_error()
	f.close()
	if error != OK:
		push_error("Could not flush save file")
		return false
	if DirAccess.rename_absolute(tmp, SAVE_PATH) != OK:
		push_error("Could not commit save file")
		return false
	_weapon_migration_pending = false
	return true

func mission_progress(stat: String) -> int:
	match stat:
		"kills": return total_kills
		"perfect": return flawless_count
		"levels":
			# Old saves may only retain their unlocked level; level 100 is
			# complete once it has an actual recorded result.
			var completed := maxi(unlocked_level - 1, best_stars.size())
			if best_stars.has("100"): completed = maxi(completed, 100)
			if best_stars.has(str(TOTAL_LEVELS)): completed = TOTAL_LEVELS
			return clampi(completed, 0, TOTAL_LEVELS)
		"stars":
			var count := 0
			for stars in best_stars.values():
				if int(stars) >= 3: count += 1
			return count
	return 0

func is_weapon_unlocked(id: String) -> bool:
	if OFFERS.BLADES.has(id): return int(special_views.get(id, 0)) >= OFFERS.REQUIRED
	var catalogue = load("res://scripts/game/ten_character_selection.gd")
	if not catalogue.WEAPONS.has(id) and not catalogue.LEGACY_WEAPON_MAP.has(id): return false
	return bool(weapon_unlocks.get(catalogue.resolve_weapon(id), false))

func buy_weapon(id: String, currency: String, amount: int) -> bool:
	var catalogue = load("res://scripts/game/ten_character_selection.gd")
	if not catalogue.WEAPONS.has(id) or not catalogue.WEAPON_PRICES.has(id) or is_weapon_unlocked(id): return false
	var price: Dictionary = weapon_price(id)
	if currency not in ["cash", "diamonds"] or currency != String(price.currency) or amount != int(price.amount) or amount <= 0: return false
	if (cash if currency == "cash" else gems) < amount: return false
	if currency == "cash": cash -= amount
	else: gems -= amount
	weapon_unlocks[id] = true
	if not save_game():
		weapon_unlocks.erase(id)
		if currency == "cash": cash += amount
		else: gems += amount
		return false
	return true

func is_standard_unlocked(id: String) -> bool:
	# Free additions are available even to an old save with an explicit owned
	# dictionary. This read does not alter or rewrite that dictionary.
	if id in ["tidal_ronin", "piper"]: return true
	return bool(standard_unlocks.get(id, false))

func buy_standard(id: String, cost: int) -> bool:
	var catalogue = load("res://scripts/game/ten_character_selection.gd")
	if catalogue.free_roster: return false
	if not catalogue.STANDARD_COSTS.has(id) or character_price(id, false) != cost or cost <= 0 or is_standard_unlocked(id) or cash < cost:
		return false
	cash -= cost
	standard_unlocks[id] = true
	if not save_game():
		cash += cost
		standard_unlocks.erase(id)
		return false
	return true

func is_superior_unlocked(id: String) -> bool:
	return bool(superior_unlocks.get(id, false))

func buy_superior(id: String, cost: int) -> bool:
	# The caller supplies the published price; validate it against one canonical
	# catalogue so no arbitrary/negative cost can bypass the diamond balance.
	var catalogue = load("res://scripts/game/ten_character_selection.gd")
	if catalogue.free_roster: return false
	if not catalogue.is_superior(id) or cost <= 0 or character_price(id, true) != cost or is_superior_unlocked(id) or gems < cost:
		return false
	gems -= cost
	superior_unlocks[id] = true
	if not save_game():
		gems += cost
		superior_unlocks.erase(id)
		return false
	return true

func start_level(level: int) -> void:
	# Never bypass a durable, not-yet-collected completion.
	if not pending_victory15.is_empty(): return
	# A queued bonus survives closing the app or returning home. Replaying a
	# previously completed milestone does not give another completion reward.
	if pending_bonus_level > 0:
		active_bonus_level = pending_bonus_level
	else:
		active_bonus_level = 0
		current_level = clampi(level, 1, TOTAL_LEVELS)
	save_game()
	get_tree().change_scene_to_file("res://scenes/level/level.tscn")

func complete_level(kills: int, flawless: bool, stars: int, multiplier: int = 1) -> bool:
	# A pending result must be collected through its idempotent transaction.
	if not pending_victory15.is_empty(): return false
	if multiplier not in [1, 2, 4, 6]: return false
	if cash > MAX_STREAK_INTEGER - completion_cash(current_level) * multiplier: return false
	# Keep completion atomic with its money, unlocked level, knives and locker
	# gate. The end-screen animation never controls or repeats this transaction.
	var before := {"pending": pending_bonus_level, "kills": total_kills, "flawless": flawless_count,
		"cash": cash, "stars": best_stars.duplicate(true), "unlocked_level": unlocked_level,
		"current_level": current_level, "knives": unlocked_knives.duplicate(true), "locker": locker_board.duplicate(true),
		"win_streak": win_streak, "streak_pending": streak_pending.duplicate(true),
		"streak_node_pending": streak_node_pending.duplicate(true), "streak_30_pending": streak_30_pending}
	var cleared := current_level
	if cleared >= 10 and cleared % 10 == 0 and pending_bonus_level == 0 and not bool(completed_bonus_levels.get(str(cleared), false)):
		pending_bonus_level = cleared
	total_kills += kills
	if flawless:
		flawless_count += 1
	cash += completion_cash(current_level) * multiplier
	var key := str(current_level)
	best_stars[key] = maxi(int(best_stars.get(key, 0)), clampi(stars, 1, 3))
	unlocked_level = maxi(unlocked_level, mini(current_level + 1, TOTAL_LEVELS))
	current_level = unlocked_level
	_refresh_level_knives()
	# A newly queued board becomes eligible only at a genuine level win.
	if locker_pending():
		locker_board["eligible"] = true
	_record_streak_win_without_save()
	if not save_game():
		win_streak = before.win_streak
		streak_pending = before.streak_pending
		streak_node_pending = before.streak_node_pending
		streak_30_pending = before.streak_30_pending
		pending_bonus_level = before.pending
		total_kills = before.kills
		flawless_count = before.flawless
		cash = before.cash
		best_stars = before.stars
		unlocked_level = before.unlocked_level
		current_level = before.current_level
		unlocked_knives = before.knives
		locker_board = before.locker
		return false
	return true

func complete_bonus_level(milestone: int, bonus_kills: int, multiplier: int = 1) -> bool:
	if not pending_victory15.is_empty(): return false
	if multiplier not in [1, 2, 4, 6]: return false
	if cash > MAX_STREAK_INTEGER - completion_cash(milestone, true) * multiplier or gems > MAX_STREAK_INTEGER - 10: return false
	if pending_bonus_level != milestone or milestone < 10 or milestone > TOTAL_LEVELS or milestone % 10 != 0 or bool(completed_bonus_levels.get(str(milestone), false)):
		return false
	var before := {"kills": total_kills, "cash": cash, "gems": gems,
		"completed": completed_bonus_levels.duplicate(true), "pending": pending_bonus_level, "active": active_bonus_level,
		"locker": locker_board.duplicate(true), "win_streak": win_streak, "streak_pending": streak_pending.duplicate(true),
		"streak_node_pending": streak_node_pending.duplicate(true), "streak_30_pending": streak_30_pending}
	total_kills += maxi(0, bonus_kills)
	cash += completion_cash(milestone, true) * multiplier
	gems += 10
	completed_bonus_levels[str(milestone)] = true
	pending_bonus_level = 0
	active_bonus_level = 0
	# A genuine bonus win is also a level win. Commit the existing, un-rerolled
	# three-key board with the completion; failures restore the original gate.
	if locker_pending():
		locker_board["eligible"] = true
	_record_streak_win_without_save()
	if not save_game():
		win_streak = before.win_streak
		streak_pending = before.streak_pending
		streak_node_pending = before.streak_node_pending
		streak_30_pending = before.streak_30_pending
		total_kills = before.kills
		cash = before.cash
		gems = before.gems
		completed_bonus_levels = before.completed
		pending_bonus_level = before.pending
		active_bonus_level = before.active
		locker_board = before.locker
		return false
	return true

# Refresh 15 result transactions. Loot and keys picked up during combat have
# already been saved and are intentionally NOT included in the multiplier.
func _validated_pending_victory15(value: Variant) -> Dictionary:
	if not value is Dictionary or value.is_empty(): return {}
	var id := int(value.get("id", 0))
	var level := int(value.get("level", 0))
	var total := int(value.get("total", -1))
	var killed := int(value.get("kills", -1))
	var bonus := bool(value.get("bonus", false))
	if id <= 0 or level < 1 or level > TOTAL_LEVELS or total <= 0 or killed != total: return {}
	if bonus and (level < 10 or level % 10 != 0): return {}
	return {"id": id, "level": level, "bonus": bonus, "kills": killed, "total": total,
		"flawless": bool(value.get("flawless", false)), "stars": clampi(int(value.get("stars", 1)), 1, 3),
		"base_cash": completion_cash(level, bonus),
		"keys_before": clampi(int(value.get("keys_before", 0)), 0, 3),
		"keys_after": clampi(int(value.get("keys_after", 0)), 0, 3),
		"new_keys": clampi(int(value.get("new_keys", 0)), 0, 3)}

func stage_victory15(level: int, bonus: bool, killed: int, total: int, flawless: bool, stars: int, keys_before: int, new_keys: int) -> Dictionary:
	if not pending_victory15.is_empty(): return pending_victory15.duplicate(true)
	if bonus:
		if pending_bonus_level != level or bool(completed_bonus_levels.get(str(level), false)): return {}
	elif current_level != level:
		return {}
	var old_serial := victory_serial15
	victory_serial15 += 1
	var proposed := {"id": victory_serial15, "level": level, "bonus": bonus, "kills": killed, "total": total,
		"flawless": flawless, "stars": stars, "keys_before": keys_before,
		"keys_after": displayed_key_count(), "new_keys": new_keys}
	pending_victory15 = _validated_pending_victory15(proposed)
	if pending_victory15.is_empty() or not save_game():
		victory_serial15 = old_serial
		pending_victory15 = {}
		return {}
	return pending_victory15.duplicate(true)

func collect_victory15(id: int, multiplier: int = 1) -> bool:
	if multiplier not in [1, 2, 4, 6] or pending_victory15.is_empty() or int(pending_victory15.id) != id: return false
	var pending := pending_victory15.duplicate(true)
	# The receipt and pending-marker removal are part of complete_level's ONE
	# save. If it fails, every mutation including these is rolled back.
	var receipt_key := str(id)
	var had_receipt := victory_receipts15.has(receipt_key)
	var old_receipt: Variant = victory_receipts15.get(receipt_key, {}).duplicate(true)
	victory_receipts15[receipt_key] = {"base": int(pending.base_cash), "multiplier": multiplier}
	pending_victory15 = {}
	var saved := false
	if bool(pending.bonus):
		saved = complete_bonus_level(int(pending.level), int(pending.kills), multiplier)
	elif current_level == int(pending.level):
		saved = complete_level(int(pending.kills), bool(pending.flawless), int(pending.stars), multiplier)
	if not saved:
		pending_victory15 = pending
		if had_receipt: victory_receipts15[receipt_key] = old_receipt
		else: victory_receipts15.erase(receipt_key)
		return false
	return true

# Called ONLY by the ad service after an earned callback. A legitimately late
# callback may upgrade an already-collected base reward by the difference;
# a receipt prevents duplicate callbacks and competing ads from paying twice.
func apply_victory_ad_reward15(id: int, multiplier: int) -> String:
	if multiplier not in [2, 4, 6] or id <= 0: return "invalid"
	if not pending_victory15.is_empty() and int(pending_victory15.id) == id:
		return "saved" if collect_victory15(id, multiplier) else "retry"
	var key := str(id)
	if not victory_receipts15.has(key): return "invalid"
	var receipt: Dictionary = victory_receipts15[key]
	if int(receipt.multiplier) != 1: return "already"
	var extra := int(receipt.base) * (multiplier - 1)
	if extra <= 0 or cash > MAX_STREAK_INTEGER - extra: return "retry"
	var old_cash := cash
	cash += extra
	receipt.multiplier = multiplier
	if not save_game():
		cash = old_cash
		receipt.multiplier = 1
		return "retry"
	return "saved"

# A serial is persisted for every attempt, including Retry. It prevents a
# second deduction if duplicate signals are delivered for the same attempt.
func begin_attempt15() -> int:
	if not pending_victory15.is_empty() or attempt_serial15 >= MAX_STREAK_INTEGER: return 0
	# A new level cannot resume the previous instance. If its unconfirmed debit
	# could not be refunded on load, retry the atomic refund before proceeding.
	if not revive_escrow15.is_empty() and not recover_revive_escrow15(): return 0
	attempt_serial15 += 1
	if not save_game():
		attempt_serial15 -= 1
		return 0
	return attempt_serial15

func charge_revive15(attempt: int) -> String:
	if attempt <= 0 or attempt != attempt_serial15 or attempt <= last_revive_attempt15 or not revive_escrow15.is_empty(): return "ineligible"
	if gems < REVIVE_DIAMOND_COST: return "insufficient"
	var old_last := last_revive_attempt15
	gems -= REVIVE_DIAMOND_COST
	last_revive_attempt15 = attempt
	revive_escrow15 = {"attempt": attempt, "cost": REVIVE_DIAMOND_COST}
	if not save_game():
		gems += REVIVE_DIAMOND_COST
		last_revive_attempt15 = old_last
		revive_escrow15 = {}
		return "retry"
	return "saved"

func confirm_revive15(attempt: int) -> bool:
	if revive_escrow15.is_empty() or int(revive_escrow15.attempt) != attempt: return false
	var old := revive_escrow15.duplicate(true)
	revive_escrow15 = {}
	if not save_game():
		revive_escrow15 = old
		return false
	return true

func recover_revive_escrow15() -> bool:
	if revive_escrow15.is_empty(): return true
	var old := revive_escrow15.duplicate(true)
	var cost := int(old.get("cost", 0))
	if cost != REVIVE_DIAMOND_COST or gems > MAX_STREAK_INTEGER - cost: return false
	gems += cost
	revive_escrow15 = {}
	if not save_game():
		gems -= cost
		revive_escrow15 = old
		return false
	return true

func character() -> Dictionary:
	return CHARACTERS.get(selected_assassin, CHARACTERS.ronin)

func knife() -> Dictionary:
	return KNIVES.get(selected_knife, KNIVES.standard)

func max_health() -> float:
	return BASE_HEALTH * (1.0 + float(character().get("health_bonus", 0.0))) + float(upgrades.health) * HEALTH_UPGRADE_AMOUNT

func player_damage() -> int:
	return int(knife().damage) + int(upgrades.damage)

func player_speed() -> float:
	return (BASE_SPEED * (1.0 + float(character().get("speed_bonus", 0.0))) + int(upgrades.speed) * 14.0) * PLAYER_SPEED_MULTIPLIER

func attack_cooldown() -> float:
	return float(knife().cooldown)

func attack_range() -> float:
	return float(knife().range)

func upgrade_cost(kind: String) -> int:
	return 100 + int(upgrades.get(kind, 0)) * 150

func buy_upgrade(kind: String) -> bool:
	if not upgrades.has(kind):
		return false
	var cost := upgrade_cost(kind)
	if cash < cost or int(upgrades[kind]) >= 5:
		return false
	var old_cash := cash
	var old_level := int(upgrades[kind])
	cash -= cost
	upgrades[kind] = old_level + 1
	if not save_game():
		cash = old_cash
		upgrades[kind] = old_level
		return false
	return true

# Legacy IDs continue to own the same bonuses/unlocks; map only their *visible*
# presentation to the supplied roster. Thus old saves neither show obsolete art
# nor lose purchased progress when the game is upgraded.
func visible_character_id(id: String) -> String:
	if CHARACTER_ORDER.has(id):
		return id
	if id == LEGACY_VAULT_CHARACTER:
		return VAULT_CHARACTER
	var reference_index := REFERENCE_ORDER.find(id)
	if reference_index >= 0:
		return V72_FREE_ORDER[reference_index % V72_FREE_ORDER.size()]
	var legacy_index := LEGACY_ORDER.find(id)
	return V72_FREE_ORDER[legacy_index % V72_FREE_ORDER.size()] if legacy_index >= 0 else V72_FREE_ORDER[0]

func display_character_name(id: String) -> String:
	return String(CHARACTERS[visible_character_id(id)].name)

func character_loadouts(visible_id: String) -> Array[String]:
	# All previously available stat profiles remain re-equippable as bonuses
	# on a six-design roster. This preserves purchases without resurrecting old
	# character artwork as extra visible character cards.
	var out: Array[String] = []
	if not CHARACTER_ORDER.has(visible_id):
		return out
	out.append(visible_id)
	for legacy in REFERENCE_ORDER + LEGACY_ORDER + [LEGACY_VAULT_CHARACTER]:
		if visible_character_id(legacy) == visible_id and is_unlocked(legacy):
			out.append(legacy)
	return out

func is_reference_character(id: String) -> bool:
	return REFERENCE_ORDER.has(id) or V72_FREE_ORDER.has(id)

func reference_art_index(id: String) -> int:
	# Historical rig/tests still resolve their twelve source images correctly;
	# the active v72 rig resolves through visible_character_id instead.
	var index := REFERENCE_ORDER.find(id)
	if index >= 0:
		return index + 1
	if LEGACY_ART_INDEX.has(id):
		return int(LEGACY_ART_INDEX[id])
	return CHARACTER_ORDER.find(visible_character_id(id)) + 1

func character_portrait_path(id: String) -> String:
	var visible := visible_character_id(id).trim_prefix("v72_")
	return "res://assets/actors/v72/players/%s.png" % visible

func is_unlocked(id: String) -> bool:
	return CHARACTERS.has(id) and (is_reference_character(id) or bool(unlocked_assassins.get(id, false)))

func unlock_character(id: String) -> bool:
	if not CHARACTERS.has(id) or is_unlocked(id) or id == VAULT_CHARACTER:
		return false
	var cost := int(CHARACTERS[id].cost)
	if gems < cost:
		return false
	var old_gems := gems
	var old_selected := selected_assassin
	var had_entry := unlocked_assassins.has(id)
	var old_entry: Variant = unlocked_assassins.get(id)
	gems -= cost
	unlocked_assassins[id] = true
	selected_assassin = id
	if not save_game():
		gems = old_gems
		selected_assassin = old_selected
		if had_entry: unlocked_assassins[id] = old_entry
		else: unlocked_assassins.erase(id)
		return false
	return true

func select_character(id: String) -> bool:
	if not is_unlocked(id):
		return false
	selected_assassin = id
	save_game()
	return true

func _refresh_level_knives() -> void:
	for id in KNIVES:
		var k: Dictionary = KNIVES[id]
		if int(k.unlock_level) > 1 and unlocked_level >= int(k.unlock_level):
			unlocked_knives[id] = true

func is_knife_unlocked(id: String) -> bool:
	return bool(unlocked_knives.get(id, false))

func knife_count() -> int:
	var n := 0
	for id in KNIVES:
		if is_knife_unlocked(id):
			n += 1
	return n

func buy_knife(id: String) -> bool:
	if not KNIVES.has(id) or is_knife_unlocked(id):
		return false
	var k: Dictionary = KNIVES[id]
	if int(k.unlock_level) > 1:
		return false
	var cost := int(k.cost)
	if gems < cost:
		return false
	var old_gems := gems
	var old_selected := selected_knife
	var had_entry := unlocked_knives.has(id)
	var old_entry: Variant = unlocked_knives.get(id)
	gems -= cost
	unlocked_knives[id] = true
	selected_knife = id
	if not save_game():
		gems = old_gems
		selected_knife = old_selected
		if had_entry: unlocked_knives[id] = old_entry
		else: unlocked_knives.erase(id)
		return false
	return true

func select_knife(id: String) -> bool:
	if not is_knife_unlocked(id):
		return false
	selected_knife = id
	save_game()
	return true

func add_gems(n: int) -> void:
	gems += maxi(0, n)
	save_game()

func add_combat_loot(money: int, diamonds: int) -> void:
	# Keep the historical `gems` save key: existing gems are now diamonds.
	cash += maxi(0, money)
	gems += maxi(0, diamonds)
	save_game()

# Called only after the ad service has received the SDK's earned callback.
# The fixed amount and wallet are saved together; a failed write rolls back.
func credit_rewarded_currency(kind: String) -> bool:
	if not REWARDED_CURRENCY_AMOUNTS.has(kind):
		return false
	var amount := int(REWARDED_CURRENCY_AMOUNTS[kind])
	var old_cash := cash
	var old_gems := gems
	if kind == "cash":
		if cash > 9223372036854775807 - amount: return false
		cash += amount
	else:
		if gems > 9223372036854775807 - amount: return false
		gems += amount
	if not save_game():
		cash = old_cash
		gems = old_gems
		return false
	return true

func peak_skill_count(kind: String) -> int:
	return int(peak_stock.get(kind, 0)) if PEAK_SKILL_PRICES.has(kind) else 0

func buy_peak_skill(kind: String) -> bool:
	if not PEAK_SKILL_PRICES.has(kind):
		return false
	var price := peak_refill_price(kind)
	if cash < price or peak_skill_count(kind) >= PEAK_SKILL_STOCK_LIMIT:
		return false
	cash -= price
	peak_stock[kind] = peak_skill_count(kind) + 1
	if not save_game():
		cash += price
		peak_stock[kind] = peak_skill_count(kind) - 1
		return false
	return true

func consume_peak_skill(kind: String) -> bool:
	if not PEAK_SKILL_PRICES.has(kind) or peak_skill_count(kind) <= 0:
		return false
	peak_stock[kind] = peak_skill_count(kind) - 1
	if not save_game():
		peak_stock[kind] = peak_skill_count(kind) + 1
		return false
	return true

func peak_upgrade_level(kind: String, upgrade: String) -> int:
	if not PEAK_SKILL_PRICES.has(kind): return 0
	if upgrade == "capacity": return clampi(int(peak_capacity_level.get(kind, 1)), 1, PEAK_UPGRADE_MAX)
	if upgrade == "coverage": return clampi(int(peak_coverage_level.get(kind, 1)), 1, PEAK_UPGRADE_MAX)
	return 0

func peak_upgrade_price(kind: String, upgrade: String) -> int:
	var level := peak_upgrade_level(kind, upgrade)
	if level <= 0 or level >= PEAK_UPGRADE_MAX: return 0
	var prices: Dictionary = PEAK_CAPACITY_PRICES if upgrade == "capacity" else PEAK_COVERAGE_PRICES
	return _price(int(prices[kind][level - 1]))

func buy_peak_upgrade(kind: String, upgrade: String) -> bool:
	var price := peak_upgrade_price(kind, upgrade)
	if price <= 0 or cash < price: return false
	var levels: Dictionary = peak_capacity_level if upgrade == "capacity" else peak_coverage_level
	var old_level := int(levels[kind]); var old_cash := cash
	levels[kind] = old_level + 1
	cash -= price
	if not save_game():
		levels[kind] = old_level; cash = old_cash
		return false
	return true

func peak_coverage_multiplier(kind: String) -> float:
	var level := peak_upgrade_level(kind, "coverage")
	return float(PEAK_COVERAGE_MULTIPLIERS[level - 1]) if level > 0 else 1.0

func key_ad_views_left(day: String = "") -> int:
	var today := Time.get_date_string_from_system() if day.is_empty() else day
	return KEY_AD_DAILY_LIMIT - (key_ad_views if key_ad_day == today else 0)

func can_accept_reward_key() -> bool:
	return not locker_pending() or key_reserve < KEY_RESERVE_LIMIT

# Reserve a view before calling the SDK. This prevents a fourth display even
# if a player closes the first three videos without earning a reward. A failed
# show is refunded; a crash between this save and the SDK show may use a slot.
func reserve_key_ad_view(day: String = "") -> Dictionary:
	var today := Time.get_date_string_from_system() if day.is_empty() else day
	if key_ad_views_left(today) <= 0 or not can_accept_reward_key():
		return {}
	var ticket := {"day": today, "old_day": key_ad_day, "old_views": key_ad_views}
	if key_ad_day != today:
		key_ad_day = today
		key_ad_views = 0
	key_ad_views += 1
	ticket["slot"] = key_ad_views
	if not save_game():
		key_ad_day = String(ticket.old_day)
		key_ad_views = int(ticket.old_views)
		return {}
	return ticket

func refund_key_ad_view(ticket: Dictionary) -> bool:
	if ticket.is_empty() or key_ad_day != String(ticket.get("day", "")) or key_ad_views != int(ticket.get("slot", -1)):
		return false
	var current_day := key_ad_day
	var current_views := key_ad_views
	key_ad_day = String(ticket.get("old_day", ""))
	key_ad_views = clampi(int(ticket.get("old_views", 0)), 0, KEY_AD_DAILY_LIMIT)
	if not save_game():
		key_ad_day = current_day
		key_ad_views = current_views
		return false
	return true

# The caller owns the save transaction. Both ad and streak keys use exactly the
# same locker/reserve routing; this helper must never save independently.
func _add_reward_key_without_save() -> bool:
	if not can_accept_reward_key(): return false
	if locker_pending():
		key_reserve += 1
	else:
		keys_collected += 1
		if keys_collected >= 3:
			keys_collected -= 3
			_make_locker_board()
			locker_board["eligible"] = true
	return true

# Called by the ads service only after the earned-reward callback. A board
# already using three keys never blocks or discards another earned key.
func credit_rewarded_key() -> bool:
	if not can_accept_reward_key(): return false
	var before_count := keys_collected
	var before_reserve := key_reserve
	var before_board := locker_board.duplicate(true)
	if not _add_reward_key_without_save(): return false
	if not save_game():
		keys_collected = before_count
		key_reserve = before_reserve
		locker_board = before_board
		return false
	return true

# ISO dates sort chronologically, so a backwards device-clock jump cannot
# immediately claim an earlier day a second time. This remains a local-device
# check, not an online anti-tamper service.
func _valid_daily_day(day: String) -> bool:
	if day.length() != 10 or day.substr(4, 1) != "-" or day.substr(7, 1) != "-": return false
	var ys := day.substr(0, 4); var ms := day.substr(5, 2); var ds := day.substr(8, 2)
	if not ys.is_valid_int() or not ms.is_valid_int() or not ds.is_valid_int(): return false
	var year := int(ys); var month := int(ms); var date := int(ds)
	if year < 1 or month < 1 or month > 12: return false
	var days := [31, 29 if (year % 4 == 0 and (year % 100 != 0 or year % 400 == 0)) else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	return date >= 1 and date <= int(days[month - 1]) and day == "%04d-%02d-%02d" % [year, month, date]

# Only the enclosing level-completion transaction may call this helper.
# Persisting the increment and milestone in the same save as the actual win
# prevents a saved win from being counted twice by a presentation callback.
func _streak_nodes_for_kind(kind: String) -> Array:
	match kind:
		"cash": return [3, 10, 17, 24]
		"diamonds": return [5, 12, 19, 26]
		"key": return [7, 14, 21, 28]
	return []

func streak_node_kind(win: int) -> String:
	if win == 30: return "key30"
	for kind in ["cash", "diamonds", "key"]:
		if win in _streak_nodes_for_kind(kind): return kind
	return ""

func _reconcile_streak_nodes() -> void:
	# The old save only stored aggregate counts. Map those earned claims onto
	# the numbered road without increasing or discarding any entitlement.
	for kind in ["cash", "diamonds", "key"]:
		var nodes := _streak_nodes_for_kind(kind)
		var left := maxi(0, int(streak_pending.get(kind, 0)))
		for win in nodes:
			var key := str(win)
			var kept := mini(left, maxi(0, int(streak_node_pending.get(key, 0))))
			streak_node_pending[key] = kept
			left -= kept
		# Spread legacy claims across distinct markers before stacking repeats.
		for win in nodes:
			if left <= 0: break
			var key := str(win)
			if int(streak_node_pending[key]) == 0:
				streak_node_pending[key] = 1
				left -= 1
		if left > 0:
			var share: int = left / nodes.size()
			var extra: int = left % nodes.size()
			for i in range(nodes.size()):
				var key := str(nodes[i])
				streak_node_pending[key] = int(streak_node_pending[key]) + share + (1 if i < extra else 0)

func streak_node_count(win: int) -> int:
	if win == 30: return maxi(0, streak_30_pending)
	if streak_node_kind(win).is_empty(): return 0
	_reconcile_streak_nodes()
	return maxi(0, int(streak_node_pending.get(str(win), 0)))

func _record_streak_win_without_save() -> void:
	if win_streak >= MAX_STREAK_INTEGER: return
	_reconcile_streak_nodes()
	win_streak += 1
	var cycle_win := ((win_streak - 1) % WIN_STREAK_CYCLE) + 1
	for milestone in WIN_STREAK_MILESTONES:
		if int(milestone.wins) == cycle_win:
			var kind := String(milestone.kind)
			var pending := int(streak_pending.get(kind, 0))
			if pending < MAX_STREAK_INTEGER:
				streak_pending[kind] = pending + 1
				# The same numbered markers represent every group of 28 wins.
				var road_node := ((win_streak - 1) % 28) + 1
				var node_key := str(road_node)
				streak_node_pending[node_key] = int(streak_node_pending.get(node_key, 0)) + 1
	if win_streak == 30 and streak_30_pending < MAX_STREAK_INTEGER:
		streak_30_pending += 1

func streak_cycle_win() -> int:
	return 0 if win_streak <= 0 else ((win_streak - 1) % WIN_STREAK_CYCLE) + 1

func has_pending_streak_rewards() -> bool:
	if streak_30_pending > 0: return true
	for kind in ["cash", "diamonds", "key"]:
		if int(streak_pending.get(kind, 0)) > 0: return true
	return false

func can_claim_streak_reward(kind: String) -> bool:
	if kind not in ["cash", "diamonds", "key"] or int(streak_pending.get(kind, 0)) <= 0: return false
	if kind == "cash": return cash <= MAX_STREAK_INTEGER - int(streak_milestones()[0].amount)
	if kind == "diamonds": return gems <= MAX_STREAK_INTEGER - int(streak_milestones()[1].amount)
	return can_accept_reward_key()

func can_claim_streak_node(win: int) -> bool:
	var kind := streak_node_kind(win)
	if kind == "key30":
		if streak_30_pending <= 0: return false
		# The first three can open one board; all others enter the existing
		# saved reserve. Never partially consume the nine-key entitlement.
		var reserve_needed := 9 if locker_pending() else maxi(0, 9 - (3 - keys_collected))
		return key_reserve <= KEY_RESERVE_LIMIT - reserve_needed
	return not kind.is_empty() and streak_node_count(win) > 0 and can_claim_streak_reward(kind)

func claim_streak_reward(kind: String, selected_node: int = -1) -> Dictionary:
	if not can_claim_streak_reward(kind): return {}
	_reconcile_streak_nodes()
	var node := selected_node
	if node < 0:
		for win in _streak_nodes_for_kind(kind):
			if int(streak_node_pending.get(str(win), 0)) > 0:
				node = int(win); break
	if streak_node_kind(node) != kind or int(streak_node_pending.get(str(node), 0)) <= 0: return {}
	var before_cash := cash; var before_gems := gems
	var before_keys := keys_collected; var before_reserve := key_reserve
	var before_board := locker_board.duplicate(true)
	var before_pending := streak_pending.duplicate(true)
	var before_nodes := streak_node_pending.duplicate(true)
	var amount := 0
	for milestone in streak_milestones():
		if milestone.kind == kind: amount = int(milestone.amount)
	match kind:
		"cash": cash += amount
		"diamonds": gems += amount
		"key":
			if not _add_reward_key_without_save(): return {}
		_: return {}
	streak_pending[kind] = int(streak_pending[kind]) - 1
	streak_node_pending[str(node)] = int(streak_node_pending[str(node)]) - 1
	if not save_game():
		cash = before_cash; gems = before_gems
		keys_collected = before_keys; key_reserve = before_reserve
		locker_board = before_board; streak_pending = before_pending; streak_node_pending = before_nodes
		return {}
	return {"kind": kind, "amount": amount, "node": node}

func claim_streak_node(win: int) -> Dictionary:
	if not can_claim_streak_node(win): return {}
	var kind := streak_node_kind(win)
	if kind != "key30": return claim_streak_reward(kind, win)
	var before_count := keys_collected; var before_reserve := key_reserve
	var before_board := locker_board.duplicate(true); var before_pending := streak_30_pending
	for i in range(9):
		if not _add_reward_key_without_save():
			keys_collected = before_count; key_reserve = before_reserve; locker_board = before_board
			return {}
	streak_30_pending -= 1
	if not save_game():
		keys_collected = before_count; key_reserve = before_reserve
		locker_board = before_board; streak_30_pending = before_pending
		return {}
	return {"kind": "key", "amount": 9, "node": 30}

# A loss never consumes pending claims. The caller must not present the defeat
# as successfully recorded if this durable reset fails.
func reset_win_streak_after_loss() -> bool:
	if win_streak == 0: return true
	var before := win_streak
	win_streak = 0
	if not save_game():
		win_streak = before
		return false
	return true

func level_has_key(number: int) -> bool:
	if number < 1 or number > TOTAL_LEVELS:
		return false
	var key_rng := RandomNumberGenerator.new()
	key_rng.seed = 640019 + number * 97
	return key_rng.randf() < KEY_LEVEL_CHANCE

func key_available(number: int) -> bool:
	return level_has_key(number) and not bool(key_levels_claimed.get(str(number), false)) and locker_board.is_empty()

func collect_level_key(number: int) -> bool:
	if not key_available(number):
		return false
	var previous_count := keys_collected
	var previous_claimed := key_levels_claimed.duplicate(true)
	var previous_board := locker_board.duplicate(true)
	key_levels_claimed[str(number)] = true
	keys_collected += 1
	if keys_collected >= 3:
		keys_collected -= 3
		_make_locker_board()
	# The fixed slot, target and amounts reach disk before the key disappears.
	if not save_game():
		keys_collected = previous_count
		key_levels_claimed = previous_claimed
		locker_board = previous_board
		return false
	return true

func _make_locker_board(seed_value: int = -1) -> void:
	var roll := RandomNumberGenerator.new()
	if seed_value < 0:
		roll.randomize()
	else:
		roll.seed = seed_value
	var amounts := []
	for i in range(9):
		amounts.append(roll.randi_range(5, 15))
	var catalogue = load("res://scripts/game/ten_character_selection.gd")
	var locked: Array[String] = []
	for id in catalogue.gallery_superiors():
		if not is_superior_unlocked(id): locked.append(String(id))
	var target := locked[roll.randi_range(0, locked.size() - 1)] if not locked.is_empty() else ""
	var slot := roll.randi_range(0, 8) if not target.is_empty() else -1
	# Save the replacement value with new boards so later price changes cannot
	# silently change a queued reward. Older boards use their original values.
	locker_board = {"reward_version": 2, "character_id": target, "character_slot": slot,
		"replacement_value": character_price(target, true),
		"amounts": amounts, "opened": [], "eligible": false}

func _validated_locker_board(value: Variant) -> Dictionary:
	if not value is Dictionary or value.is_empty():
		return {}
	var amounts: Variant = value.get("amounts", [])
	var opened: Variant = value.get("opened", [])
	var character_slot := int(value.get("character_slot", -1))
	if not amounts is Array or amounts.size() != 9 or not opened is Array or opened.size() > 3 or character_slot < -1 or character_slot > 8:
		return {}
	var newer: bool = int(value.get("reward_version", 1)) >= 2 or value.has("character_id")
	var target := String(value.get("character_id", "")) if newer else ""
	var safe_amounts := []
	for amount in amounts:
		safe_amounts.append(clampi(int(amount), 1, 50))
	var safe_opened := []
	var seen := {}
	for prize in opened:
		if not prize is Dictionary:
			return {}
		var index := int(prize.get("index", -1))
		var kind := String(prize.get("kind", ""))
		if index < 0 or index > 8 or seen.has(index) or kind not in ["diamonds", "character"]:
			return {}
		seen[index] = true
		var saved := {"index": index, "kind": kind, "amount": maxi(0, int(prize.get("amount", 0)))}
		if newer and kind == "character": saved["character_id"] = String(prize.get("character_id", target))
		if newer and prize.has("replacement_for"): saved["replacement_for"] = String(prize.replacement_for)
		safe_opened.append(saved)
	# Earlier versions already displayed boards immediately; keep their secret
	# slot, already-paid prizes, Elite entitlement and original recovery rules.
	var board := {"character_slot": character_slot, "amounts": safe_amounts, "opened": safe_opened,
		"eligible": bool(value.get("eligible", true))}
	if newer:
		board["reward_version"] = 2
		board["character_id"] = target
		if value.has("replacement_value"):
			board["replacement_value"] = clampi(int(value.replacement_value), 0, 1000000)
	return board

func locker_pending() -> bool:
	return not locker_board.is_empty()

func locker_ready() -> bool:
	return locker_pending() and bool(locker_board.get("eligible", true))

func displayed_key_count() -> int:
	return 3 if locker_pending() else keys_collected

func open_locker(index: int) -> Dictionary:
	if not locker_ready() or index < 0 or index >= 9 or locker_board.opened.size() >= 3:
		return {}
	for previous in locker_board.opened:
		if int(previous.index) == index:
			return {}
	var old_gems := gems
	var old_superior := superior_unlocks.duplicate(true)
	var old_assassins := unlocked_assassins.duplicate(true)
	var prize := {"index": index, "kind": "diamonds", "amount": int(locker_board.amounts[index])}
	if index == int(locker_board.character_slot):
		if int(locker_board.get("reward_version", 1)) >= 2:
			var target := String(locker_board.get("character_id", ""))
			var catalogue = load("res://scripts/game/ten_character_selection.gd")
			if catalogue.is_superior(target):
				if not is_superior_unlocked(target):
					superior_unlocks[target] = true
					prize = {"index": index, "kind": "character", "amount": 1, "character_id": target}
				else:
					# A player can buy the preselected character while the board is
					# queued. Use its saved value, or the original pre-price-change
					# value for an old board, without rerolling an earned reward.
					var fallback: int = int(catalogue.LEGACY_SUPERIOR_COSTS.get(target, 0))
					var replacement: int = int(locker_board.get("replacement_value", fallback))
					prize = {"index": index, "kind": "diamonds", "amount": maxi(int(prize.amount), replacement), "replacement_for": target}
		elif not is_unlocked(VAULT_CHARACTER):
			# Unfinished pre-update boards must still award their original Elite.
			unlocked_assassins[VAULT_CHARACTER] = true
			prize = {"index": index, "kind": "character", "amount": 1}
	if String(prize.kind) == "diamonds":
		gems += int(prize.amount)
	locker_board.opened.append(prize)
	# A reveal is never shown until the entitlement/diamonds and board agree on
	# disk. If writing fails, leave the card available and restore the balances.
	if not save_game():
		locker_board.opened.pop_back()
		gems = old_gems
		superior_unlocks = old_superior
		unlocked_assassins = old_assassins
		return {}
	return prize

func finish_locker_board() -> bool:
	if not locker_ready() or locker_board.opened.size() < 3:
		return false
	var previous_board := locker_board.duplicate(true)
	var previous_claimed := key_levels_claimed.duplicate(true)
	var previous_count := keys_collected
	var previous_reserve := key_reserve
	locker_board = {}
	# A completed board starts a fresh cycle, including any extra earned keys.
	key_levels_claimed = {}
	var moved := mini(key_reserve, 3 - keys_collected)
	keys_collected += moved
	key_reserve -= moved
	if keys_collected >= 3:
		keys_collected -= 3
		_make_locker_board()
		# Reserve keys came from earned ads. If their third key completes
		# another board, it is ready as soon as the current locker finishes.
		locker_board["eligible"] = true
	if not save_game():
		locker_board = previous_board
		key_levels_claimed = previous_claimed
		keys_collected = previous_count
		key_reserve = previous_reserve
		return false
	return true

func can_spin_wheel() -> bool:
	return last_wheel_day != Time.get_date_string_from_system()

## Lucky wheel: 8 segments, weighted. Rolling does not award; claiming does.
const WHEEL_PRIZES := [
	{"kind": "cash", "amount": 50, "weight": 22},
	{"kind": "gems", "amount": 10, "weight": 18},
	{"kind": "cash", "amount": 100, "weight": 18},
	{"kind": "gems", "amount": 20, "weight": 12},
	{"kind": "cash", "amount": 150, "weight": 12},
	{"kind": "gems", "amount": 30, "weight": 8},
	{"kind": "cash", "amount": 250, "weight": 7},
	{"kind": "gems", "amount": 60, "weight": 3},
]

func _validated_wheel_result(value: Variant) -> Dictionary:
	# Do not invent a previous result for older saves or malformed metadata.
	if not value is Dictionary or value.is_empty() or String(value.get("day", "")) != last_wheel_day:
		return {}
	var raw_index: Variant = value.get("index", null)
	if not (raw_index is int or raw_index is float): return {}
	var i := int(raw_index)
	if float(i) != float(raw_index) or i < 0 or i >= WHEEL_PRIZES.size(): return {}
	var tier := int(value.get("tier", 0))
	if tier < 0 or tier > 19: return {}
	var expected := wheel_prize(i, tier)
	var raw_amount: Variant = value.get("amount", null)
	if not (raw_amount is int or raw_amount is float): return {}
	if float(raw_amount) != float(int(expected.amount)) or String(value.get("kind", "")) != String(expected.kind):
		return {}
	var result := {"day": last_wheel_day, "index": i, "kind": String(expected.kind), "amount": int(expected.amount)}
	if value.has("tier"): result["tier"] = tier
	return result

func today_wheel_result() -> Dictionary:
	if can_spin_wheel(): return {}
	return _validated_wheel_result(last_wheel_result)

func roll_wheel() -> int:
	var total := 0
	for p in WHEEL_PRIZES:
		total += int(p.weight)
	var roll := randi() % maxi(1, total)
	for i in range(WHEEL_PRIZES.size()):
		roll -= int(WHEEL_PRIZES[i].weight)
		if roll < 0:
			return i
	return 0

func claim_wheel(index: int) -> Dictionary:
	if not can_spin_wheel():
		return {}
	var i := clampi(index, 0, WHEEL_PRIZES.size() - 1)
	var prize := wheel_prize(i)
	var old_cash := cash
	var old_gems := gems
	var old_day := last_wheel_day
	var old_result := last_wheel_result.duplicate(true)
	if String(prize.kind) == "gems":
		gems += int(prize.amount)
	else:
		cash += int(prize.amount)
	last_wheel_day = Time.get_date_string_from_system()
	last_wheel_result = {"tier": economy_tier(), "day": last_wheel_day, "index": i, "kind": String(prize.kind), "amount": int(prize.amount)}
	# The reward, displayed result and daily entitlement are one atomic save. On failure the
	# player may retry; no unsaved prize or consumed spin is displayed.
	if not save_game():
		cash = old_cash
		gems = old_gems
		last_wheel_day = old_day
		last_wheel_result = old_result
		return {}
	return prize

## Legacy helper kept so older callers still work.
func spin_wheel() -> int:
	if not can_spin_wheel():
		return 0
	var prize := claim_wheel(roll_wheel())
	return int(prize.get("amount", 0)) if String(prize.get("kind", "")) == "cash" else 0

func vibrate(ms: int) -> void:
	if haptics_enabled and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)
