extends "res://scripts/game/rewarded_keys.gd"
## Test double only. No Android SDK, network ad, UMP response or real ad load.
var allowed := true
var requested_loads: Array[String] = []
var refreshes := 0

func _ready() -> void:
	pass

func _native_available() -> bool:
	return true

func _ump_can_request_ads() -> bool:
	return allowed

func _load_ad(kind: String) -> void:
	requested_loads.append(kind)

func _refresh_consent() -> void:
	refreshes += 1
