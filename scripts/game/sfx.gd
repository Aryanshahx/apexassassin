extends Node
## Pooled sound effects plus opt-in user-supplied button audio.
## A global button-down hook gives all buttons a brief visual tap response.
const BackgroundMusicScript := preload("res://scripts/game/background_music.gd")
var enabled := true
var players: Array[AudioStreamPlayer] = []
var streams := {}

func _ready() -> void:
	for variant in ["guard","soldier","officer","heavy","swat","sniper","medic","engineer","bomber","shield","mutant","boss","breacher","tracker","sentry"]:
		var clip := "shot_" + str(variant)
		for suffix in ["guns/%s.wav", "%s.wav", "%s.mp3"]:
			var file := "res://assets/audio/" + (str(suffix) % clip)
			if ResourceLoader.exists(file):
				streams[clip] = load(file)
				break
	for n in ["blade", "shot", "alert", "coin", "hurt", "win", "lose", "upgrade"]:
		var path := "res://assets/audio/%s.wav" % n
		if ResourceLoader.exists(path):
			streams[n] = load(path)
	# This optional resource is supplied by the user; no unrelated substitute is
	# silently installed when it is absent.
	var user_audio := {
		"ui_tap": "res://assets/audio/ui_tap_audio.mp3",
		"stab": "res://assets/audio/stab2.mp3",
		"suspect": "res://assets/audio/suspect2.mp3",
		"pickkey": "res://assets/audio/pickkey.mp3",
		"unlockkey": "res://assets/audio/unlockkey.mp3",
		"grass": "res://assets/audio/grass.mp3",
		"money_collection": "res://assets/audio/money_collection.mp3",
		"hurt": "res://assets/audio/hurt.mp3",
		"airstrike": "res://assets/audio/airstrike.mp3",
		"peak_grenade": "res://assets/audio/peak_grenade.mp3",
		"peak_smoke": "res://assets/audio/peak_smoke.mp3",
	}
	for effect in user_audio:
		var path: String = user_audio[effect]
		if ResourceLoader.exists(path):
			streams[effect] = load(path)
	# Tiny locally generated cues do not replace or overwrite the player's audio.
	# They use the same sound switch and pooled voices as every existing effect.
	streams["throw_air"] = _air(0.21, 0.15)
	streams["stealth_hit"] = _tone(132.0, 0.10)
	streams["streak_claim"] = _tone(940.0, 0.16, true)
	streams["skill_select"] = _tone(520.0, 0.05, true)
	streams["outcome_tick"] = _tone(680.0, 0.035)
	streams["revive_power"] = _tone(440.0, 0.22, true)
	get_tree().node_added.connect(_register_button)
	for i in range(10):
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	var background_music := BackgroundMusicScript.new()
	background_music.name = "BackgroundMusic"
	add_child(background_music)

# Generate once at startup. A local RNG keeps the gameplay seed untouched.
func _air(seconds: float, cutoff: float) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.mix_rate = 22050
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	var count := roundi(seconds * stream.mix_rate)
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	var noise := RandomNumberGenerator.new()
	noise.seed = 734
	var air := 0.0
	for i in count:
		var t := float(i) / count
		air = lerpf(air, noise.randf_range(-1.0, 1.0), cutoff * (1.0 - 0.75 * t))
		pcm.encode_s16(i * 2, roundi(air * 28500.0 * sin(PI * t)))
	stream.data = pcm
	return stream

func _tone(frequency: float, seconds: float, rising: bool = false) -> AudioStreamWAV:
	var rate := 22050
	var count := maxi(1, roundi(float(rate) * seconds))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var wave_phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var envelope := minf(1.0, t * 15.0) * pow(1.0 - t, 1.7)
		wave_phase += TAU * frequency * (1.0 + 0.55 * t if rising else 1.0) / float(rate)
		bytes.encode_s16(i * 2, roundi(sin(wave_phase) * envelope * 9000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = bytes
	return stream

const SHARED_GUNS := {"breacher":"heavy", "tracker":"guard", "sentry":"engineer"}

func gun_clip(variant: String) -> String:
	var own := "shot_" + variant
	if streams.has(own): return own
	var shared := "shot_" + str(SHARED_GUNS.get(variant, ""))
	return shared if streams.has(shared) else "shot"

func gun_volume(variant: String) -> float:
	return -3.0 if gun_clip(variant) == "shot_guard" else -6.0

func play_gun(variant: String) -> void:
	play(gun_clip(variant), gun_volume(variant))

func play(name: String, volume_db: float = -6.0) -> void:
	if not enabled or not GameState.sound_enabled or not streams.has(name):
		return
	for p in players:
		if not p.playing:
			p.stream = streams[name]
			p.volume_db = volume_db
			p.play()
			return
	# In a crowd, replace the most faded gun tail before dropping a new shot.
	# Leave alerts, hits and the rest of the sound pool alone.
	if name.begins_with("shot_"):
		var oldest: AudioStreamPlayer = null
		var progress := -1.0
		for voice in players:
			if voice.stream == null or not voice.stream.resource_path.begins_with("res://assets/audio/guns/"):
				continue
			var elapsed := voice.get_playback_position() / maxf(0.001, voice.stream.get_length())
			if elapsed > progress:
				progress = elapsed
				oldest = voice
		if oldest != null:
			oldest.stop()
			oldest.stream = streams[name]
			oldest.volume_db = volume_db
			oldest.play()
		return
	# If every voice is busy, play the user's collection sound without ever
	# interrupting the existing damage effect.
	if name == "money_collection":
		for p in players:
			if p.stream != streams.get("hurt") and p.stream != streams.get("suspect"):
				p.stop()
				p.stream = streams[name]
				p.volume_db = volume_db
				p.play()
				return
		return
	# User-provided effects are important even if the ordinary pool is full.
	# Reuse a voice so a stab, detection or button press is not silently lost.
	if name in ["ui_tap", "stab", "suspect", "pickkey", "unlockkey", "grass", "hurt", "peak_grenade", "peak_smoke", "airstrike"] and not players.is_empty():
		var p := players[0]
		if p.stream == streams.get("suspect") and name != "suspect":
			if players.size() < 2: return
			p = players[1]
		p.stop()
		p.stream = streams[name]
		p.volume_db = volume_db
		p.play()

func _register_button(node: Node) -> void:
	if node is not BaseButton:
		return
	var button: BaseButton = node
	if button.has_meta("apex_tap_feedback"):
		return
	button.set_meta("apex_tap_feedback", true)
	button.button_down.connect(_button_down.bind(button))

func _button_down(button: BaseButton) -> void:
	if not is_instance_valid(button) or button.disabled:
		return
	if not bool(button.get_meta("apex_suppress_ui_tap", false)):
		play("ui_tap", -3.0)
	# A scale pulse belongs to the pressed button itself. It does not draw a
	# destination ring or touch highlight on the gameplay field.
	if button.has_meta("apex_tap_tween"):
		var previous: Variant = button.get_meta("apex_tap_tween")
		if previous is Tween and previous.is_valid():
			previous.kill()
		button.scale = button.get_meta("apex_tap_original_scale", button.scale)
	var original: Vector2 = button.scale
	button.set_meta("apex_tap_original_scale", original)
	button.pivot_offset = button.size * 0.5
	var tween := button.create_tween().set_ignore_time_scale(true)
	button.set_meta("apex_tap_tween", tween)
	var press_scale := clampf(float(button.get_meta("apex_press_scale", 0.93)), 0.80, 1.0)
	tween.tween_property(button, "scale", original * press_scale, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", original, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
