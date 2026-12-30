extends Node
## Android-only, opt-in rewarded keys, cash and diamonds. The approved build
## uses the app's live units; explicitly tagged test builds can use test ads.
## The key limit is device-local, not server-side verification.
signal changed
signal ad_key_locker_ready
# This is a visual notification, not a grant. It is emitted only after the
# earned reward has been successfully committed to the existing save.
signal reward_credited(kind: String, amount: int)
# Outcome callbacks carry the context captured BEFORE the video is shown.
# saved is emitted only after a victory commit, or upon an earned revive.
signal outcome_reward_saved(kind: String, context: Dictionary)
signal outcome_ad_closed(kind: String, context: Dictionary, earned: bool, reason: String)
signal outcome_save_failed(kind: String, context: Dictionary)

const TEST_KEY_UNIT := "ca-app-pub-3940256099942544/5224354917"
const LIVE_KEY_UNIT := "ca-app-pub-8874449394681109/7882402864"
const LIVE_CASH_UNIT := "ca-app-pub-8874449394681109/8492601945"
const LIVE_DIAMOND_UNIT := "ca-app-pub-8874449394681109/9993385879"
const LIVE_VICTORY_UNIT := "ca-app-pub-8874449394681109/9901277726"
const LIVE_REVIVE_UNIT := "ca-app-pub-8874449394681109/2513742299"

var status_message := "Rewarded ads are available in the Android version."
# Kept separately so a later loading/status update cannot hide the UMP cause.
var privacy_diagnostic := ""
var privacy_bridge_diagnostic := ""
var pending_credit := false
var _pending_specials: Array[String] = []
var _privacy_known := false
var _consent_retry_needed := false
var _consent_busy := false
var _sdk_ready := false
var _sdk_initializing := false
var _showing := false
var _settling := false
var _requested_kind := "key"
var _active_ad: RewardedAd
# One separate preloaded ad per reward, so choosing cash never destroys a
# ready key/diamond ad. SDK loaders and callbacks have independent serials.
const AD_MAX_AGE_MS := 50 * 60 * 1000
var _ad_slots := {
	"key": {"ad": null, "loading": false, "serial": 0, "loader": null, "callback": null, "loaded_at": 0, "error": ""},
	"cash": {"ad": null, "loading": false, "serial": 0, "loader": null, "callback": null, "loaded_at": 0, "error": ""},
	"diamonds": {"ad": null, "loading": false, "serial": 0, "loader": null, "callback": null, "loaded_at": 0, "error": ""},
	"victory": {"ad": null, "loading": false, "serial": 0, "loader": null, "callback": null, "loaded_at": 0, "error": ""},
	"revive": {"ad": null, "loading": false, "serial": 0, "loader": null, "callback": null, "loaded_at": 0, "error": ""},
}
var _ad_key_locker_pending := false
var _reward_listener: OnUserEarnedRewardListener
var _content_callback: FullScreenContentCallback
var _view_ticket := {}
var _session := 0
var _reward_seen := false
# Keep a callback record for every shown ad during this process, including
# dismissed ads. Mediation callbacks can arrive after dismissal or even after
# a later ad starts; each record is credited at most once.
var _reward_sessions := {}
# Pending credits stay in memory if a save fails. No further ad is offered
# until the player retries the exact earned kind. A process killed before the
# save recovers cannot guarantee that unsaved callback; this is not SSV.
var _pending_credits := 0 # keys; retained for earlier callers/tests
var _pending_cash_credits := 0
var _pending_diamond_credits := 0
var _privacy_generation := 0
var _outcome_prepared15 := false
# A callback whose save failed stays queued for explicit retry in this process.
var _pending_victory_credits15: Array[Dictionary] = []
# Visual-only queue survives scene changes during this app session. The
# wallet/keys are already saved; losing this queue cannot lose a reward.
var _saved_reward_collections: Array[Dictionary] = []
var _next_collection_id := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _native_available():
		status_message = "Checking ad privacy settings."
		call_deferred("_refresh_consent")
	elif OS.get_name() == "Android":
		status_message = "Ads are unavailable in this Android build."
		var missing: Array[String] = []
		for component in ["PoingGodotAdMob", "PoingGodotAdMobRewardedAd", "PoingGodotAdMobConsentInformation", "PoingGodotAdMobUserMessagingPlatform", "AndroidRuntime", "JavaClassWrapper"]:
			if not Engine.has_singleton(component): missing.append(component)
		privacy_bridge_diagnostic = "Missing Android components: " + ", ".join(missing)
		print("[Ad privacy] ", privacy_bridge_diagnostic)

func _native_available() -> bool:
	return OS.get_name() == "Android" and Engine.has_singleton("PoingGodotAdMob") and Engine.has_singleton("PoingGodotAdMobRewardedAd") and Engine.has_singleton("PoingGodotAdMobConsentInformation") and Engine.has_singleton("PoingGodotAdMobUserMessagingPlatform") and Engine.has_singleton("AndroidRuntime") and Engine.has_singleton("JavaClassWrapper")

func privacy_options_required() -> bool:
	return _native_available() and _privacy_known and UserMessagingPlatform.consent_information.get_privacy_options_requirement_status() == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED

func _valid_reward_kind(kind: String) -> bool:
	return kind in ["key", "cash", "diamonds", "victory", "revive"]

func _reward_description(kind: String) -> String:
	match kind:
		"key": return "+1 KEY"
		"cash": return "+500 CASH"
		"diamonds": return "+10 DIAMONDS"
		"victory": return "THE COMPLETION BONUS"
		"revive": return "A REVIVE"
	return ""

func _pending_for(kind: String) -> int:
	match kind:
		"key": return _pending_credits
		"cash": return _pending_cash_credits + _pending_specials.size()
		"diamonds": return _pending_diamond_credits
		"victory": return _pending_victory_credits15.size()
	return 0

func _sync_pending() -> void:
	pending_credit = (_pending_specials.size() + _pending_credits + _pending_cash_credits + _pending_diamond_credits + _pending_victory_credits15.size()) > 0

func rewarded_unit_for_build(kind: String, _debug_build: bool, explicit_test_mode: bool = false) -> String:
	if not _valid_reward_kind(kind): return ""
	# By request both the installed preview and release use the real units.
	# An explicitly tagged test export can still use Google's test unit safely.
	if explicit_test_mode: return TEST_KEY_UNIT
	match kind:
		"key": return LIVE_KEY_UNIT
		"cash": return LIVE_CASH_UNIT
		"diamonds": return LIVE_DIAMOND_UNIT
		"victory": return LIVE_VICTORY_UNIT
		"revive": return LIVE_REVIVE_UNIT
	return ""

func _has_ready_ad(kind: String) -> bool:
	if not _valid_reward_kind(kind): return false
	var slot: Dictionary = _ad_slots[kind]
	if slot.ad == null: return false
	var age := Time.get_ticks_msec() - int(slot.loaded_at)
	return age >= 0 and age < AD_MAX_AGE_MS

func ad_button_text(kind: String) -> String:
	if not _valid_reward_kind(kind): return "UNAVAILABLE"
	if pending_credit:
		return "RETRY SAVE" if _pending_for(kind) > 0 else "SAVE REWARD"
	if not _native_available(): return "ANDROID ONLY" if OS.get_name() != "Android" else "UNAVAILABLE"
	if kind == "key" and GameState.key_ad_views_left() <= 0: return "DAILY LIMIT"
	if kind == "key" and not GameState.can_accept_reward_key(): return "STORAGE FULL"
	if _showing or _settling: return "AD PLAYING"
	if _consent_busy: return "PRIVACY..."
	if _sdk_initializing or bool(_ad_slots[kind].loading): return "LOADING..."
	return "Watch Ad" if _has_ready_ad(kind) else "Retry Ad"

func ad_status_text(kind: String) -> String:
	if not _valid_reward_kind(kind): return "Unknown reward."
	if pending_credit:
		return "Keep the app open and retry saving the earned reward." if _pending_for(kind) > 0 else "Save your earned reward first."
	if not _native_available(): return "Rewarded ads are available in the Android build."
	if kind == "key" and GameState.key_ad_views_left() <= 0: return "Key ad limit reached for today."
	if kind == "key" and not GameState.can_accept_reward_key(): return "Key storage is full."
	if _consent_busy: return "Checking privacy settings."
	if _sdk_initializing: return "Starting the ad service."
	if _showing or _settling: return "Finish the current ad first."
	var slot: Dictionary = _ad_slots[kind]
	if bool(slot.loading): return "Loading in the background."
	if _has_ready_ad(kind): return "Ready when you choose to watch."
	if not String(slot.error).is_empty(): return String(slot.error)
	if _consent_retry_needed: return "Privacy needs attention. Tap Retry."
	return "Ad not ready. Tap Retry."

func can_press_reward_ad(kind: String) -> bool:
	if not _valid_reward_kind(kind): return false
	if pending_credit: return _pending_for(kind) > 0 and not _showing
	if not _native_available(): return false
	if kind == "key" and (not GameState.can_accept_reward_key() or GameState.key_ad_views_left() <= 0): return false
	if _showing or _settling or _consent_busy or _sdk_initializing: return false
	return not bool(_ad_slots[kind].loading)

func key_button_text() -> String:
	return ad_button_text("key")

func can_press_key_ad() -> bool:
	return can_press_reward_ad("key")

func _changed(message: String) -> void:
	status_message = message
	changed.emit()

func privacy_diagnostic_text() -> String:
	var details: Array[String] = []
	if not privacy_diagnostic.is_empty(): details.append(privacy_diagnostic)
	if not privacy_bridge_diagnostic.is_empty(): details.append(privacy_bridge_diagnostic)
	return "\n".join(details)

func _refresh_consent() -> void:
	if not _native_available() or _consent_busy or _showing:
		return
	_consent_busy = true
	_privacy_generation += 1
	_destroy_loaded()
	_changed("Checking ad privacy settings.")
	var request := ConsentRequestParameters.new()
	# The audience starts at 13, so use the conservative under-age-of-consent
	# treatment for all ad requests; do not assume every player is an adult.
	request.tag_for_under_age_of_consent = true
	UserMessagingPlatform.consent_information.update(request, _consent_updated, _consent_update_failed)

func _consent_updated() -> void:
	_privacy_known = true
	_consent_retry_needed = false
	privacy_diagnostic = ""
	var consent := UserMessagingPlatform.consent_information
	if consent.get_consent_status() == ConsentInformation.ConsentStatus.REQUIRED:
		if not consent.get_is_consent_form_available():
			_consent_failed(FormError.new(-1, "A required privacy form is unavailable."), "required form")
			return
		UserMessagingPlatform.load_consent_form(_consent_form_loaded, _consent_form_failed)
		return
	_finish_consent()

func _consent_update_failed(error: FormError) -> void:
	_consent_failed(error, "update")

func _consent_form_failed(error: FormError) -> void:
	_consent_failed(error, "form")

func _consent_form_loaded(form: ConsentForm) -> void:
	if form == null:
		_consent_failed(null, "form")
		return
	form.show(_consent_form_dismissed)

func _consent_form_dismissed(error: FormError) -> void:
	if error != null:
		_consent_failed(error, "form")
		return
	_consent_retry_needed = false
	privacy_diagnostic = ""
	_finish_consent()

func _consent_failed(error: FormError, stage: String = "update") -> void:
	_consent_busy = false
	# An update was attempted. UMP itself can report previous-session privacy
	# options even if this particular network refresh failed.
	_privacy_known = true
	_consent_retry_needed = true
	var code := "unknown"
	var detail := "No error detail was supplied."
	if error != null:
		code = str(error.error_code)
		detail = error.message.replace("\n", " ").replace("\r", " ").strip_edges()
		if detail.is_empty(): detail = "No error detail was supplied."
	if detail.length() > 240: detail = detail.left(237) + "..."
	privacy_diagnostic = "Privacy %s: UMP code %s — %s" % [stage, code, detail]
	print("[Ad privacy] ", privacy_diagnostic)
	# An update/form error does not itself grant permission. Google permits the
	# SDK's prior-session state only if the real UMP canRequestAds() says true.
	if _ump_can_request_ads():
		# Emit even if an SDK initialization or earlier ad load is already busy;
		# otherwise the new UMP diagnostic might not reach the open Shop UI.
		_changed("Privacy refresh failed; UMP permits the current ad state.")
		_finish_consent()
	else:
		_destroy_loaded()
		_changed("Privacy check failed; no ad is ready. Tap Retry.")
	_maybe_emit_ad_key_locker()

# Poing 5.1.0 wraps UMP consent status and privacy forms but does not expose
# canRequestAds(). Ask the actual Android UMP API using Godot 4.7's built-in
# Java bridge. If any part is missing, fail closed rather than requesting ads.
func _bridge_denied(reason: String) -> bool:
	privacy_bridge_diagnostic = reason
	return false

# A Java primitive boolean is jboolean (an unsigned byte). Godot 4.7.2's
# JavaClassWrapper can return that as a Variant int, not a Variant bool.
# Accept only the two exact representations of a successful Java boolean.
# Exceptions, unexpected types and other integer values always fail closed.
func _interpret_ump_permission(result: Variant, java_exception: bool) -> bool:
	if java_exception:
		return _bridge_denied("UMP check unavailable: canRequestAds Java exception.")
	var allowed := false
	if typeof(result) == TYPE_BOOL:
		allowed = result
	elif typeof(result) == TYPE_INT and (result == 0 or result == 1):
		allowed = (result == 1)
	else:
		var actual := type_string(typeof(result))
		if typeof(result) == TYPE_INT: actual += " (" + str(result) + ")"
		return _bridge_denied("UMP check unavailable: canRequestAds returned unexpected " + actual + ".")
	if not allowed:
		return _bridge_denied("UMP canRequestAds returned false; ads remain blocked.")
	privacy_bridge_diagnostic = ""
	return true

func _ump_can_request_ads() -> bool:
	if not _native_available():
		return _bridge_denied("UMP check unavailable: Android ad or Java bridge component missing.")
	var bridge: Object = Engine.get_singleton("JavaClassWrapper")
	var android: Object = Engine.get_singleton("AndroidRuntime")
	if bridge == null or android == null:
		return _bridge_denied("UMP check unavailable: Android Java bridge missing.")
	var ump: Variant = bridge.call("wrap", "com.google.android.ump.UserMessagingPlatform")
	var failure: Variant = bridge.call("get_exception")
	if failure != null or ump == null:
		return _bridge_denied("UMP check unavailable: UMP Java class could not be loaded.")
	if not ump.has_java_method("getConsentInformation"):
		return _bridge_denied("UMP check unavailable: getConsentInformation method missing.")
	var context: Variant = android.call("getApplicationContext")
	failure = bridge.call("get_exception")
	if failure != null or context == null:
		return _bridge_denied("UMP check unavailable: Android application context missing.")
	var info: Variant = ump.call("getConsentInformation", context)
	failure = bridge.call("get_exception")
	if failure != null or info == null:
		return _bridge_denied("UMP check unavailable: consent information call failed.")
	if not info.has_java_method("canRequestAds"):
		return _bridge_denied("UMP check unavailable: canRequestAds method missing.")
	var result: Variant = info.call("canRequestAds")
	failure = bridge.call("get_exception")
	return _interpret_ump_permission(result, failure != null)

func _finish_consent() -> void:
	_consent_busy = false
	if not _ump_can_request_ads():
		_consent_retry_needed = true
		_destroy_loaded()
		_changed("Ads cannot be requested with the current privacy settings. Tap Retry.")
		_maybe_emit_ad_key_locker()
		return
	if not _sdk_ready and not _sdk_initializing:
		_sdk_initializing = true
		var config := RequestConfiguration.new()
		config.tag_for_under_age_of_consent = RequestConfiguration.TagForUnderAgeOfConsent.TRUE
		config.max_ad_content_rating = RequestConfiguration.MAX_AD_CONTENT_RATING_T
		MobileAds.set_request_configuration(config)
		var listener := OnInitializationCompleteListener.new()
		listener.on_initialization_complete = _sdk_initialized
		_changed("Starting rewarded ads.")
		MobileAds.initialize(listener)
	elif _sdk_ready:
		_preload_reward_ads()
	_maybe_emit_ad_key_locker()

func _sdk_initialized(_status: InitializationStatus) -> void:
	_sdk_initializing = false
	_sdk_ready = true
	_preload_reward_ads()

func show_privacy_options() -> void:
	if not privacy_options_required() or _consent_busy or _showing:
		return
	_privacy_generation += 1
	_destroy_loaded()
	_consent_busy = true
	_changed("Opening ad privacy choices.")
	UserMessagingPlatform.show_privacy_options_form(_privacy_form_dismissed)

func _privacy_form_dismissed(error: FormError) -> void:
	if error != null:
		_consent_failed(error, "privacy choices")
		return
	_consent_retry_needed = false
	privacy_diagnostic = ""
	_finish_consent()

func _load_requested_ad() -> void:
	if _requested_kind == "key": _load_key_ad()
	else: _load_ad(_requested_kind)

func _load_key_ad() -> void:
	_load_ad("key")

func prepare_reward_ads() -> void:
	# Called when the Shop opens as well as after SDK initialization.
	# No fullscreen ad is ever shown by preloading.
	if _sdk_ready and not _consent_busy and not _showing and not _settling and not pending_credit:
		_preload_reward_ads()

func prepare_outcome_ads15() -> void:
	# Preloading never shows an ad. Consent and the shared SDK gate are unchanged.
	_outcome_prepared15 = true
	if _sdk_ready and not _consent_busy and not _showing and not _settling and not pending_credit:
		_load_ad("victory")
		_load_ad("revive")

func _preload_reward_ads() -> void:
	if not _sdk_ready or _consent_busy or _showing or _settling or pending_credit: return
	_load_key_ad()
	_load_ad("cash")
	_load_ad("diamonds")
	if _outcome_prepared15:
		_load_ad("victory")
		_load_ad("revive")

func _load_ad(kind: String) -> void:
	if not _valid_reward_kind(kind) or not _sdk_ready or _consent_busy or _showing or _settling or pending_credit: return
	if kind == "key" and (GameState.key_ad_views_left() <= 0 or not GameState.can_accept_reward_key()): return
	var slot: Dictionary = _ad_slots[kind]
	if bool(slot.loading) or _has_ready_ad(kind): return
	if slot.ad != null:
		slot.ad.destroy()
		slot.ad = null
	if not _ump_can_request_ads():
		_consent_retry_needed = true
		_destroy_loaded()
		_changed("Ads cannot be requested with the current privacy settings. Tap Retry.")
		return
	slot.loading = true
	slot.serial = int(slot.serial) + 1
	slot.error = ""
	var serial := int(slot.serial)
	var generation := _privacy_generation
	var unit := rewarded_unit_for_build(kind, OS.has_feature("debug") or OS.has_feature("editor"), OS.has_feature("apex_admob_test"))
	_start_native_load(kind, unit, generation, serial)
	changed.emit()

func _start_native_load(kind: String, unit: String, generation: int, serial: int) -> void:
	var slot: Dictionary = _ad_slots[kind]
	var callback := RewardedAdLoadCallback.new()
	callback.on_ad_loaded = func(ad: RewardedAd): _ad_loaded(ad, generation, kind, serial)
	callback.on_ad_failed_to_load = func(error: LoadAdError): _ad_load_failed(error, generation, kind, serial)
	var loader := RewardedAdLoader.new()
	slot.callback = callback
	slot.loader = loader
	loader.load(unit, AdRequest.new(), callback)

func _ad_loaded(ad: RewardedAd, generation: int, kind: String, serial: int) -> void:
	if not _valid_reward_kind(kind):
		if ad != null: ad.destroy()
		return
	var slot: Dictionary = _ad_slots[kind]
	if serial != int(slot.serial) or not bool(slot.loading):
		if ad != null: ad.destroy()
		return
	slot.loading = false
	slot.loader = null
	slot.callback = null
	if generation != _privacy_generation or _consent_busy or not _ump_can_request_ads():
		if ad != null: ad.destroy()
		_consent_retry_needed = true
		_destroy_loaded()
		_changed("Privacy settings changed; no ad is ready.")
		return
	if ad == null:
		slot.error = "No ad is available right now. Tap Retry."
		_changed("An ad was unavailable. You can retry.")
		return
	slot.ad = ad
	slot.loaded_at = Time.get_ticks_msec()
	slot.error = ""
	_changed("A rewarded ad is ready when you choose Watch.")

func _ad_load_failed(error: LoadAdError, generation: int, kind: String, serial: int) -> void:
	if not _valid_reward_kind(kind): return
	var slot: Dictionary = _ad_slots[kind]
	if serial != int(slot.serial) or not bool(slot.loading): return
	slot.loading = false
	slot.loader = null
	slot.callback = null
	if generation != _privacy_generation or _consent_busy:
		changed.emit()
		return
	var detail := "No ad is available right now. Tap Retry."
	if error != null:
		var message := error.message.replace("\n", " ").replace("\r", " ").strip_edges().left(120)
		detail = "Ad load code %d: %s" % [error.code, message]
	slot.error = detail
	_changed("An ad could not load. You can retry.")

func _destroy_loaded() -> void:
	# Increment each serial too: old callbacks cannot replace a newer ad after
	# privacy refresh, even when Android delivers them out of order.
	for kind in ["key", "cash", "diamonds", "victory", "revive"]:
		var slot: Dictionary = _ad_slots[kind]
		slot.serial = int(slot.serial) + 1
		if slot.ad != null: slot.ad.destroy()
		slot.ad = null
		slot.loading = false
		slot.loader = null
		slot.callback = null
		slot.loaded_at = 0

func request_key_ad() -> void:
	_request_reward_ad("key")

func request_cash_ad() -> void:
	_request_reward_ad("cash")

func request_diamond_ad() -> void:
	_request_reward_ad("diamonds")

# Returns true only when an actual fullscreen request was started. A failed
# load/consent/not-ready request leaves the normal collect/revive choices live.
func request_outcome_ad15(kind: String, context: Dictionary) -> bool:
	if kind == "victory":
		if int(context.get("id", 0)) <= 0 or int(context.get("multiplier", 0)) not in [2, 4, 6]: return false
		if GameState.pending_victory15.is_empty() or int(GameState.pending_victory15.id) != int(context.id): return false
	elif kind == "revive":
		if int(context.get("attempt", 0)) <= 0 or int(context.attempt) != GameState.attempt_serial15: return false
	else:
		return false
	return _request_reward_ad(kind, context)

# Reuse the preloaded cash placement, with an exclusive per-view reward.
func request_special(id: String) -> void:
	if GameState.OFFERS.ITEMS.has(id) and not GameState.OFFERS.owned(id):
		_request_reward_ad("cash", {"special":id})

func _request_reward_ad(kind: String, context: Dictionary = {}) -> bool:
	if pending_credit and _pending_for(kind) > 0:
		_retry_credit()
		return false
	if not can_press_reward_ad(kind): return false
	_requested_kind = kind
	var slot: Dictionary = _ad_slots[kind]
	if not _has_ready_ad(kind):
		if slot.ad != null:
			slot.ad.destroy()
			slot.ad = null
		if _consent_retry_needed or not _sdk_ready:
			_refresh_consent()
		else:
			_load_ad(kind)
		return false
	if not _ump_can_request_ads():
		_consent_retry_needed = true
		_destroy_loaded()
		_changed("Ads cannot be shown with the current privacy settings.")
		return false
	_view_ticket = {}
	if kind == "key":
		_view_ticket = GameState.reserve_key_ad_view()
		if _view_ticket.is_empty():
			_changed("Could not save a key ad view, or today's limit is reached.")
			return false
	_session += 1
	var token := _session
	_reward_seen = false
	_showing = true
	_active_ad = slot.ad
	slot.ad = null
	slot.loaded_at = 0
	_reward_sessions[token] = {"earned": false, "failed": false, "closed": false, "ad": _active_ad, "kind": kind, "context": context.duplicate(true)}
	_reward_listener = OnUserEarnedRewardListener.new()
	_reward_listener.on_user_earned_reward = func(item: RewardedItem): _on_earned_reward(token, item)
	_content_callback = FullScreenContentCallback.new()
	_content_callback.on_ad_dismissed_full_screen_content = func(): _on_dismissed(token)
	_content_callback.on_ad_failed_to_show_full_screen_content = func(error: AdError): _on_show_failed(token, error)
	_active_ad.full_screen_content_callback = _content_callback
	_changed("Watch to earn one unlock step." if context.has("special") else "Ad in progress. %s is granted only when the reward is earned." % _reward_description(kind))
	_show_native_ad(_active_ad, _reward_listener)
	return true

func _show_native_ad(ad: RewardedAd, listener: OnUserEarnedRewardListener) -> void:
	ad.show(listener)

func can_present_ad_key_locker() -> bool:
	return not _showing and not _consent_busy

func has_saved_reward_collection() -> bool:
	return not _saved_reward_collections.is_empty()

func peek_saved_reward_collection() -> Dictionary:
	return {} if _saved_reward_collections.is_empty() else _saved_reward_collections[0].duplicate(true)

func acknowledge_saved_reward_collection(id: int) -> bool:
	# Only the currently displayed head may be acknowledged. If the scene is
	# destroyed before its animation completes, the next home can replay it.
	if _saved_reward_collections.is_empty() or int(_saved_reward_collections[0].id) != id: return false
	_saved_reward_collections.pop_front()
	return true

func _queue_saved_reward_collection(kind: String) -> void:
	var amount := 1 if kind == "key" else int(GameState.REWARDED_CURRENCY_AMOUNTS.get(kind, 0))
	if amount <= 0: return
	_next_collection_id += 1
	_saved_reward_collections.append({"id": _next_collection_id, "kind": kind, "amount": amount})
	reward_credited.emit(kind, amount)

func _maybe_emit_ad_key_locker() -> void:
	if not _ad_key_locker_pending or not can_present_ad_key_locker(): return
	if not GameState.locker_ready():
		_ad_key_locker_pending = false
		return
	_ad_key_locker_pending = false
	ad_key_locker_ready.emit()

func _on_earned_reward(token: int, _item: RewardedItem) -> void:
	if not _reward_sessions.has(token):
		return
	var record: Dictionary = _reward_sessions[token]
	if bool(record.earned) or bool(record.failed):
		return
	var kind := String(record.get("kind", "key"))
	if not _valid_reward_kind(kind):
		_changed("The earned reward could not be identified; no currency was added.")
		return
	# Mark the exact shown ad before any save attempt. Duplicate SDK callbacks
	# can neither credit nor enqueue this record twice, including late callbacks.
	record.earned = true
	if token == _session:
		_reward_seen = true
	match kind:
		"key": _pending_credits += 1
		"cash":
			var offer := str(record.get("context", {}).get("special", ""))
			if offer.is_empty(): _pending_cash_credits += 1
			else: _pending_specials.append(offer)
		"diamonds": _pending_diamond_credits += 1
		"victory":
			_pending_victory_credits15.append({"context": record.get("context", {}).duplicate(true)})
		"revive":
			# No currency is paid for this action. The live attempt decides whether
			# the offer is still eligible and freezes its countdown immediately.
			outcome_reward_saved.emit("revive", record.get("context", {}).duplicate(true))
	_sync_pending()
	_retry_credit()
	if bool(record.closed):
		_release_reward_ad(record)

func _retry_credit() -> void:
	if not pending_credit:
		return
	while not _pending_specials.is_empty():
		if not GameState.credit_special(_pending_specials[0]):
			_changed("Unlock progress could not be saved. Retry saving.")
			return
		_pending_specials.pop_front()
		_sync_pending()
	for kind in ["key", "cash", "diamonds"]:
		while _pending_for(kind) > 0:
			var had_board: bool = GameState.locker_pending()
			var saved := GameState.credit_rewarded_key() if kind == "key" else GameState.credit_rewarded_currency(kind)
			if not saved:
				_sync_pending()
				_changed("%s was earned but could not be saved. Keep the app open and tap Retry saving." % _reward_description(kind))
				return
			match kind:
				"key":
					_pending_credits -= 1
					if not had_board and GameState.locker_ready(): _ad_key_locker_pending = true
				"cash": _pending_cash_credits -= 1
				"diamonds": _pending_diamond_credits -= 1
			# Only after the existing save succeeds, once per granted reward.
			_queue_saved_reward_collection(kind)
	while not _pending_victory_credits15.is_empty():
		var request: Dictionary = _pending_victory_credits15[0]
		var context: Dictionary = request.context
		var status: String = GameState.apply_victory_ad_reward15(int(context.get("id", 0)), int(context.get("multiplier", 0)))
		if status == "retry":
			_sync_pending()
			_changed("The earned completion reward could not be saved. Keep the app open and retry saving.")
			outcome_save_failed.emit("victory", context.duplicate(true))
			return
		_pending_victory_credits15.pop_front()
		if status in ["saved", "already"]:
			outcome_reward_saved.emit("victory", context.duplicate(true))
		else:
			_changed("This completion is no longer available; no reward was added.")
	_sync_pending()
	_changed("Your earned reward was saved.")
	_maybe_emit_ad_key_locker()

func retry_outcome_save15() -> void:
	_retry_credit()

func _release_reward_ad(record: Dictionary) -> void:
	var ad: Variant = record.get("ad")
	if ad != null:
		ad.destroy()
		record.ad = null

func _on_dismissed(token: int) -> void:
	if token != _session or not _showing:
		return
	_showing = false
	_settling = true
	if _reward_sessions.has(token):
		_reward_sessions[token].closed = true
		var record: Dictionary = _reward_sessions[token]
		var kind := String(record.get("kind", "key"))
		if kind in ["victory", "revive"]:
			outcome_ad_closed.emit(kind, record.get("context", {}).duplicate(true), bool(record.earned), "closed")
	if not _reward_seen:
		_changed("Ad closed without an earned reward. Nothing was added.")
	else:
		changed.emit()
	# A key board earned by this ad opens as soon as the fullscreen ad closes.
	# The listener remains available for a legitimately late earned callback.
	_maybe_emit_ad_key_locker()
	get_tree().create_timer(0.25, true, false, true).timeout.connect(func(): _finish_session(token), CONNECT_ONE_SHOT)

func _on_show_failed(token: int, _error: AdError) -> void:
	if token != _session or not _showing:
		return
	_showing = false
	_settling = false
	if _reward_sessions.has(token):
		_reward_sessions[token].closed = true
		if not _reward_seen:
			_reward_sessions[token].failed = true
		var record: Dictionary = _reward_sessions[token]
		var outcome_kind := String(record.get("kind", "key"))
		if outcome_kind in ["victory", "revive"]:
			outcome_ad_closed.emit(outcome_kind, record.get("context", {}).duplicate(true), bool(record.earned), "failed")
	if not _reward_seen:
		var kind := "key"
		if _reward_sessions.has(token): kind = String(_reward_sessions[token].get("kind", "key"))
		if kind == "key" and not GameState.refund_key_ad_view(_view_ticket):
			_changed("The key ad failed to show and its view could not be refunded to the save.")
		else:
			_changed("The ad could not be shown. No reward was added.")
	_finish_session(token)

func _finish_session(token: int) -> void:
	if token != _session:
		return
	_settling = false
	if _reward_sessions.has(token):
		var record: Dictionary = _reward_sessions[token]
		if bool(record.earned) or bool(record.failed):
			_release_reward_ad(record)
	# If this was dismissed without a reward, keep the listener/ad until a
	# possible late earned callback or process exit. Nothing is paid on close.
	_active_ad = null
	_view_ticket = {}
	_reward_listener = null
	_content_callback = null
	changed.emit()
	_maybe_emit_ad_key_locker()
	if not pending_credit:
		_preload_reward_ads()
