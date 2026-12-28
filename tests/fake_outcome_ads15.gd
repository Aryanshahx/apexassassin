extends "res://scripts/game/rewarded_keys.gd"
## No SDK, UMP, network or live ad. Exercises the real callback/credit code.
var permit := true
var show_count := 0
func _ready() -> void: pass
func prepare_outcome_ads15() -> void: pass
func _preload_reward_ads() -> void: pass
func request_outcome_ad15(kind: String, context: Dictionary) -> bool:
	if not permit or _showing or pending_credit or kind not in ["victory", "revive"]: return false
	_session += 1
	_showing = true
	_settling = false
	_reward_seen = false
	show_count += 1
	_reward_sessions[_session] = {"earned": false, "failed": false, "closed": false, "ad": null,
		"kind": kind, "context": context.duplicate(true)}
	return true
func earned(token: int) -> void:
	_on_earned_reward(token, null)
func dismiss(token: int) -> void:
	_on_dismissed(token)
func fail(token: int) -> void:
	_on_show_failed(token, null)
