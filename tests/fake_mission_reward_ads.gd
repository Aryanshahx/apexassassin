extends "res://scripts/game/rewarded_keys.gd"
## Deterministic test double: no SDK request, ad inventory, UMP or network.
var allowed := true
var requested_loads: Array[String] = []
var requests: Array[Dictionary] = []
var shown_ads := 0
var refreshes := 0

func _ready() -> void: pass
func _native_available() -> bool: return true
func _ump_can_request_ads() -> bool: return allowed
func _refresh_consent() -> void: refreshes += 1

func _start_native_load(kind: String, unit: String, generation: int, serial: int) -> void:
	requested_loads.append(kind)
	requests.append({"kind": kind, "unit": unit, "generation": generation, "serial": serial})

func _show_native_ad(_ad: RewardedAd, _listener: OnUserEarnedRewardListener) -> void:
	shown_ads += 1

func complete_synthetic_load(kind: String, uid: int) -> void:
	var slot: Dictionary = _ad_slots[kind]
	_ad_loaded(RewardedAd.new(uid), _privacy_generation, kind, int(slot.serial))
