extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var sfx = root.get_node("Sfx")
	for unit in ["guard","soldier","officer","heavy","swat","sniper","medic","engineer","bomber","shield","mutant","boss","breacher","tracker","sentry"]:
		var key := "shot_" + str(unit)
		var stream = sfx.streams.get(key)
		if sfx.gun_clip(unit) != key or not stream is AudioStreamWAV or stream.resource_path != "res://assets/audio/guns/" + key + ".wav" or stream.get_length() < 0.05:
			push_error("Missing gun effect for " + str(unit))
			quit(1)
			return
		sfx.play_gun(unit)
		var heard := false
		for player in sfx.players:
			if player.playing and player.stream == stream:
				heard = true
				player.stop()
		if not heard:
			push_error("Gun playback failed for " + str(unit))
			quit(1)
			return
	# Fill the pool with one non-gun cue and overlapping automatic fire.
	var cue = sfx.streams["throw_air"]
	sfx.play("throw_air")
	for index in range(sfx.players.size() - 1):
		sfx.play_gun("heavy")
	sfx.play_gun("guard")
	var playing := []
	for voice in sfx.players:
		if voice.playing:
			playing.append(voice.stream)
		voice.stop()
	if not playing.has(cue) or not playing.has(sfx.streams["shot_guard"]):
		push_error("Crowded gun mix lost either the new shot or the protected cue")
		quit(1)
		return
	await create_timer(0.25).timeout
	print("15 gun effects loaded and triggered")
	quit(0)
