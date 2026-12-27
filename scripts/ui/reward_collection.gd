extends RefCounted
## Visual feedback only. Rewards are committed by the caller first; no timer,
## tween, scene change or sound callback ever changes the wallet.
const CASH := preload("res://assets/ui/cash.png")
const DIAMOND := preload("res://assets/ui/gem.png")
const KEY := preload("res://assets/ui/v72/key.png")
const FONT := preload("res://assets/fonts/Baloo2.ttf")

static func show_reward(layer: Control, source: Control, destination: Control, amount: int) -> void:
	_show_collection(layer, source, destination, amount, "cash", true)

static func show_diamond_reward(layer: Control, source: Control, destination: Control, amount: int, play_sound: bool = false) -> void:
	_show_collection(layer, source, destination, amount, "diamond", play_sound)

static func show_key_reward(layer: Control, source: Control, destination: Control, amount: int, play_sound: bool = false) -> void:
	_show_collection(layer, source, destination, amount, "key", play_sound)

static func _show_collection(layer: Control, source: Control, destination: Control, amount: int, kind: String, play_sound: bool) -> void:
	if amount <= 0 or not is_instance_valid(layer) or not is_instance_valid(source) or not is_instance_valid(destination):
		return
	var is_diamond := kind == "diamond"
	var is_key := kind == "key"
	# Convert through viewport coordinates so this works both on the scaled home
	# canvas and in the level HUD's independent CanvasLayer.
	var inverse := layer.get_global_transform_with_canvas().affine_inverse()
	var start := inverse * (source.get_global_transform_with_canvas() * (source.size * 0.5))
	var finish := inverse * (destination.get_global_transform_with_canvas() * (destination.size * 0.5))
	var effect := Control.new()
	effect.name = "KeyCollectionEffect" if is_key else ("DiamondCollectionEffect" if is_diamond else "CashCollectionEffect")
	effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effect.z_index = 100
	layer.add_child(effect)
	effect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var amount_label := Label.new()
	amount_label.name = "CollectedKeyAmount" if is_key else ("CollectedDiamondAmount" if is_diamond else "CollectedCashAmount")
	amount_label.text = "+%d KEY" % amount if is_key else ("+%d DIAMONDS" % amount if is_diamond else "+%d CASH" % amount)
	amount_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	amount_label.add_theme_font_override("font", FONT)
	amount_label.add_theme_font_size_override("font_size", 31 if is_diamond else 38)
	amount_label.add_theme_color_override("font_color", Color("ffe379") if is_key else (Color("a3f6ff") if is_diamond else Color("baff8f")))
	amount_label.add_theme_color_override("font_outline_color", Color("533512") if is_key else (Color("123540") if is_diamond else Color("173526")))
	amount_label.add_theme_constant_override("outline_size", 5)
	amount_label.position = start + Vector2(-160, -92 if is_diamond else -54)
	amount_label.size = Vector2(320, 56)
	amount_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effect.add_child(amount_label)
	var label_tween := effect.create_tween().set_parallel(true)
	label_tween.tween_property(amount_label, "position:y", amount_label.position.y - 38.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	label_tween.tween_property(amount_label, "modulate:a", 0.0, 0.35).set_delay(0.55)

	for i in range(6):
		var icon := TextureRect.new()
		icon.name = ("FlyingKey%d" if is_key else ("FlyingDiamond%d" if is_diamond else "FlyingCash%d")) % i
		icon.texture = KEY if is_key else (DIAMOND if is_diamond else CASH)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size = Vector2(46, 46) if is_diamond else Vector2(50, 50)
		icon.pivot_offset = icon.size * 0.5
		icon.position = start - icon.pivot_offset
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		effect.add_child(icon)
		var spread := Vector2(float(i - 2) * 15.0, -30.0 - float(i % 3) * 11.0)
		var tween := effect.create_tween()
		tween.tween_interval(float(i) * 0.055)
		tween.tween_property(icon, "position", start + spread - icon.pivot_offset, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(icon, "position", finish - icon.pivot_offset, 0.52).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(icon, "scale", Vector2.ONE * 0.55, 0.52)
		tween.parallel().tween_property(icon, "modulate:a", 0.15, 0.52).set_delay(0.08)

	if play_sound:
		var tree := Engine.get_main_loop() as SceneTree
		var sound := tree.root.get_node_or_null("Sfx") if tree != null else null
		if sound != null: sound.play("money_collection", -3.0)
	var cleanup := effect.create_tween()
	cleanup.tween_interval(1.35)
	cleanup.tween_callback(effect.queue_free)
