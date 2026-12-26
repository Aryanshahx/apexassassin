extends Node
## Android-only, optional rewarded keys. Debug APKs use Google's test unit.
## This is a client-side daily view limit, not anti-fraud protection or SSV.
signal changed

const TEST_KEY_UNIT := "ca-app-pub-3940256099942544/5224354917"
const LIVE_KEY_UNIT := "ca-app-pub-8874449394681109/7882402864"

var status_message := "Rewarded ads are available in the Android version."
# Kept separately so a later loading/status update cannot hide the UMP cause.
var privacy_diagnostic := ""
var privacy_bridge_diagnostic := ""
var pending_credit := false
var _privacy_known := false
var _consent_retry_needed := false
var _consent_busy := false
var _sdk_ready := false
var _sdk_initializing := false
var _loading := false
var _showing := false
var _settling := false
var _loaded_ad: RewardedAd
var _active_ad: RewardedAd
var _loader: RewardedAdLoader
var _load_callback: RewardedAdLoadCallback
var _reward_listener: OnUserEarnedRewardListener
var _content_callback: FullScreenContentCallback
var _view_ticket := {}
var _session := 0
var _reward_seen := false
# Keep a callback record for every shown ad during this process, including
# dismissed ads. Mediation callbacks can arrive after dismissal or even after
# a later ad starts; each record is credited at most once.
var _reward_sessions := {}
var _pending_credits := 0
var _privacy_generation := 0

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

func key_button_text() -> String:
	if pending_credit: return "RETRY SAVING YOUR KEY"
	if not _native_available(): return "ADS UNAVAILABLE IN THIS BUILD" if OS.get_name() == "Android" else "ADS AVAILABLE ON ANDROID"
	if GameState.key_ad_views_left() <= 0: return "DAILY AD LIMIT REACHED"
	if not GameState.can_accept_reward_key(): return "KEY STORAGE IS FULL"
	if _showing or _settling: return "AD IN PROGRESS"
	if _consent_busy: return "CHECKING PRIVACY..."
	if _loading or _sdk_initializing: return "LOADING AD..."
	if _loaded_ad != null: return "WATCH AD  •  +1 KEY"
	return "RETRY REWARDED AD"

func can_press_key_ad() -> bool:
	if pending_credit:
		return not _showing
	if not _native_available() or not GameState.can_accept_reward_key() or GameState.key_ad_views_left() <= 0:
		return false
	return not (_showing or _settling or _consent_busy or _loading or _sdk_initializing)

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
		_load_key_ad()

func _sdk_initialized(_status: InitializationStatus) -> void:
	_sdk_initializing = false
	_sdk_ready = true
	_load_key_ad()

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

func _load_key_ad() -> void:
	if not _sdk_ready or _consent_busy or _loading or _showing or _settling or _loaded_ad != null:
		return
	if GameState.key_ad_views_left() <= 0:
		_changed("The daily ad limit resets at the device's local midnight.")
		return
	if not _ump_can_request_ads():
		_consent_retry_needed = true
		_changed("Ads cannot be requested with the current privacy settings. Tap Retry.")
		return
	_loading = true
	_load_callback = RewardedAdLoadCallback.new()
	var generation := _privacy_generation
	_load_callback.on_ad_loaded = func(ad: RewardedAd): _ad_loaded(ad, generation)
	_load_callback.on_ad_failed_to_load = _ad_load_failed
	_loader = RewardedAdLoader.new()
	# Never request a live unit in a debug build or while testing in the editor.
	var unit := TEST_KEY_UNIT if OS.has_feature("debug") or OS.has_feature("editor") else LIVE_KEY_UNIT
	_changed("Loading a rewarded ad; it will not play until you choose Watch.")
	_loader.load(unit, AdRequest.new(), _load_callback)

func _ad_loaded(ad: RewardedAd, generation: int) -> void:
	_loading = false
	_loader = null
	if generation != _privacy_generation or _consent_busy or not _ump_can_request_ads():
		if ad != null: ad.destroy()
		_changed("Privacy settings changed; no ad is ready.")
		# A privacy refresh can finish while an older ad is still loading.
		# Once that stale ad is discarded, request a fresh one only if allowed.
		if not _consent_busy and _sdk_ready and not _showing: _load_key_ad()
		return
	_loaded_ad = ad
	_changed("Ready. A completed ad earns one key.")

func _ad_load_failed(_error: LoadAdError) -> void:
	_loading = false
	_loader = null
	_changed("No ad is available right now. You can retry; no view was used.")

func _destroy_loaded() -> void:
	if _loaded_ad != null:
		_loaded_ad.destroy()
		_loaded_ad = null

func request_key_ad() -> void:
	if pending_credit:
		_retry_credit()
		return
	if not can_press_key_ad():
		return
	if _loaded_ad == null:
		if _consent_retry_needed or not _sdk_ready:
			_refresh_consent()
		else:
			_load_key_ad()
		return
	if not _ump_can_request_ads():
		_consent_retry_needed = true
		_destroy_loaded()
		_changed("Ads cannot be shown with the current privacy settings.")
		return
	# Record a view before the SDK can display the ad. Closing without earning
	# still counts, while an SDK failed-to-show callback refunds the view.
	_view_ticket = GameState.reserve_key_ad_view()
	if _view_ticket.is_empty():
		_changed("Could not save an ad view, or today's limit is reached.")
		return
	_session += 1
	var token := _session
	_reward_seen = false
	_showing = true
	_active_ad = _loaded_ad
	_loaded_ad = null
	_reward_sessions[token] = {"earned": false, "failed": false, "closed": false, "ad": _active_ad}
	_reward_listener = OnUserEarnedRewardListener.new()
	_reward_listener.on_user_earned_reward = func(item: RewardedItem): _on_earned_reward(token, item)
	_content_callback = FullScreenContentCallback.new()
	_content_callback.on_ad_dismissed_full_screen_content = func(): _on_dismissed(token)
	_content_callback.on_ad_failed_to_show_full_screen_content = func(error: AdError): _on_show_failed(token, error)
	_active_ad.full_screen_content_callback = _content_callback
	_changed("Ad in progress. The key is granted only when the reward is earned.")
	_active_ad.show(_reward_listener)

func _on_earned_reward(token: int, _item: RewardedItem) -> void:
	if not _reward_sessions.has(token):
		return
	var record: Dictionary = _reward_sessions[token]
	if bool(record.earned) or bool(record.failed):
		return
	record.earned = true
	if token == _session:
		_reward_seen = true
	_pending_credits += 1
	pending_credit = true
	_retry_credit()
	if bool(record.closed):
		_release_reward_ad(record)

func _retry_credit() -> void:
	if not pending_credit:
		return
	while _pending_credits > 0:
		if not GameState.credit_rewarded_key():
			_changed("Reward earned but saving failed or key storage is full. Tap Retry saving your key.")
			return
		_pending_credits -= 1
	pending_credit = false
	_changed("Earned keys were saved. Extra keys wait safely for the next locker.")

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
	if not _reward_seen:
		_changed("Ad closed without an earned reward. No key was added.")
	else:
		changed.emit()
	# Allow the UI to settle before another ad. The callback record and its ad
	# listener remain alive after this timer if no reward has arrived yet.
	get_tree().create_timer(2.0).timeout.connect(func(): _finish_session(token), CONNECT_ONE_SHOT)

func _on_show_failed(token: int, _error: AdError) -> void:
	if token != _session or not _showing:
		return
	_showing = false
	_settling = false
	if _reward_sessions.has(token):
		_reward_sessions[token].closed = true
		if not _reward_seen:
			_reward_sessions[token].failed = true
	if not _reward_seen:
		if not GameState.refund_key_ad_view(_view_ticket):
			_changed("The ad failed to show and its view could not be refunded to the save.")
		else:
			_changed("The ad could not be shown. No view was used.")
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
	if not pending_credit:
		_load_key_ad()
