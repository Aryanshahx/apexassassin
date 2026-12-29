extends Control
## Menu display only: the real equipped melee rig runs in place; no input or
## combat, save, collision, or gameplay movement logic is changed.
const PlayerRig := preload("res://scripts/game/ten_character_player.gd")
const Choice := preload("res://scripts/game/ten_character_selection.gd")

var rig
var appearance := "standard"
var weapon := "energy_sword"
# Collection cards can use more of their illustrated window without changing
# the home-stage scale or any gameplay rig.
var collection_card := false
var display_zoom := 1.0
var display_offset := Vector2.ZERO
# Home and collection cards walk in place by default.
var preview_idle := false
var _bounce: Tween

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	resized.connect(_layout_actor)
	_update_actor()

func configure(look_id: String, weapon_id: String) -> void:
	appearance = look_id
	weapon = weapon_id
	if is_inside_tree():
		_update_actor()

func _update_actor() -> void:
	if rig != null and is_instance_valid(rig) and rig.current_look == appearance:
		rig.set_knife(weapon)
		rig.set_moving(not preview_idle)
		_layout_actor()
		return
	if rig != null and is_instance_valid(rig):
		remove_child(rig)
		rig.queue_free()
	rig = PlayerRig.new()
	rig.name = "RunningEquippedCharacter"
	add_child(rig)
	if Choice.playable(appearance) != appearance and Choice.SUPERIOR_LOOKS.has(appearance):
		rig.setup(appearance) # Preserve the actual prize on archived boards.
	else:
		rig.setup_equipped(appearance)
	rig.set_knife(weapon)
	rig.set_moving(not preview_idle)
	_layout_actor()

func _layout_actor() -> void:
	if rig == null or not is_instance_valid(rig):
		return
	var dim := maxf(1.0, minf(size.x, size.y))
	# The equipped weapon extends in front of the fist. Fit the complete rig,
	# not just the torso, so the equipped illustrated weapon stays in the card.
	# Superior now includes actual feet. Leave room for their entire stride and
	# long weapons, instead of cutting the bottom of the animated card.
	var superior := Choice.SUPERIOR_LOOKS.has(appearance)
	if collection_card:
		# Reserve space for the longest blade and the selection bounce on wide cards.
		dim = minf(dim, size.y * 0.78)
	elif superior and rig.costume.is_empty() and size.x > size.y:
		dim = minf(dim, size.y * 0.72)
	var zoom := display_zoom
	# Menu portraits have their own framing, independent of world size.
	if not rig.costume.is_empty():
		zoom *= 1.18
	elif collection_card and superior:
		# The archived rig extends farther on attack. Keep its original framing.
		zoom = minf(zoom, 1.12)
	var lift := dim * 0.01 if superior and (collection_card or rig.costume.is_empty()) else 0.0
	if preview_idle:
		rig.position = size * 0.5 + Vector2(0, dim * (0.18 if superior else 0.15)) + display_offset
	else:
		rig.position = size * 0.5 + Vector2(0, dim * 0.17 - lift) + display_offset
	rig.scale = Vector2.ONE * (dim / 60.0) * zoom

func play_selection_bounce() -> void:
	if not is_instance_valid(rig): return
	if _bounce != null and _bounce.is_running(): _bounce.kill()
	var neutral: Vector2 = rig.scale
	rig.scale = neutral * 0.96
	_bounce = create_tween().set_ignore_time_scale(true)
	_bounce.tween_property(rig, "scale", neutral * 1.04, 0.09).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_bounce.tween_property(rig, "scale", neutral, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
