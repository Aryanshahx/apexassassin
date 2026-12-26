extends "res://scripts/game/rewarded_keys.gd"
## Synthetic permission/loader only; never use in the Android application.
var allowed := false
var states: Array[bool] = []
var load_calls := 0
var refresh_calls := 0
var use_bridge_result := false
var bridge_value: Variant = null
var bridge_exception := false

func _native_available() -> bool: return true

func _ump_can_request_ads() -> bool:
	if use_bridge_result:
		return _interpret_ump_permission(bridge_value, bridge_exception)
	var result := bool(states.pop_front()) if not states.is_empty() else allowed
	privacy_bridge_diagnostic = "" if result else "TEST: UMP returned false"
	return result

func _load_key_ad() -> void: load_calls += 1
# Privacy tests must not exercise native loads or the editor's mock plugin.
func _start_native_load(_kind: String, _unit: String, _generation: int, _serial: int) -> void: pass
func _refresh_consent() -> void: refresh_calls += 1
