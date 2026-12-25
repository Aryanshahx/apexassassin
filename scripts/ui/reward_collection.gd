extends RefCounted
## Visual feedback only. Cash is credited and saved by the caller first; no
## timer, tween, scene change or sound callback ever changes the wallet.
const CASH := preload("res://assets/ui/cash.png")
const FONT := preload("res://assets/fonts/Baloo2.ttf")

static func show_reward(layer: Control, source: Control, destination: Control, amount: int) -> void:
	if amount <= 0 or not is_instance_valid(layer) or not is_instance_valid(source) or not is_instance_valid(destination):
		return
	# Convert through viewport coordinates so this works both on the scaled home
	# canvas and in the level HUD's independent CanvasLayer.
	var inverse := layer.get_global_transform_with_canvas().affine_inverse()
	var start := inverse * (source.get_global_transform_with_canvas() * (source.size * 0.5))
	var finish := inverse * (destination.get_global_transform_with_canvas() * (destination.size * 0.5))
	var effect := Control.new()
	effect.name = "CashCollectionEffect"
	effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effect.z_index = 100
	layer.add_child(effect)
	effect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var amount_label := Label.new()
	amount_label.name = "CollectedCashAmount"
	amount_label.text = "+%d CASH" % amount
	amount_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	amount_label.add_theme_font_override("font", FONT)
	amount_label.add_theme_font_size_override("font_size", 38)
	amount_label.add_theme_color_override("font_color", Color("baff8f"))
	amount_label.add_theme_color_override("font_outline_color", Color("173526"))
	amount_label.add_theme_constant_override("outline_size", 5)
	amount_label.position = start + Vector2(-160, -54)
	amount_label.size = Vector2(320, 56)
	amount_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effect.add_child(amount_label)
	var label_tween := effect.create_tween().set_parallel(true)
	label_tween.tween_property(amount_label, "position:y", amount_label.position.y - 38.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	label_tween.tween_property(amount_label, "modulate:a", 0.0, 0.35).set_delay(0.55)

	for i in range(6):
		var icon := TextureRect.new()
		icon.name = "FlyingCash%d" % i
		icon.texture = CASH
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size = Vector2(50, 50)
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

	Sfx.play("money_collection", -3.0)
	var cleanup := effect.create_tween()
	cleanup.tween_interval(1.35)
	cleanup.tween_callback(effect.queue_free)
