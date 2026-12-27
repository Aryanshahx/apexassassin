extends RefCounted
## Shared, dynamic version of the selected purchase-confirmation concept.
## The caller supplies the real item, price and currency and owns the actual
## transaction. Nothing is charged while this dialog is being constructed.

const FONT := preload("res://assets/fonts/LilitaOne-Regular.ttf")
const PANEL := preload("res://assets/ui/purchase_confirmation7/panel.png")
const ITEM_PANEL := preload("res://assets/ui/purchase_confirmation7/item_panel.png")
const CANCEL_ART := preload("res://assets/ui/purchase_confirmation7/cancel.png")
const WARNING := preload("res://assets/ui/purchase_confirmation7/warning.svg")
const SPEED_ART := preload("res://assets/ui/purchase_confirmation7/speed.svg")
const GOLD_BUTTON := preload("res://assets/ui/reference_selection4/button_gold.png")
const CASH_ART := preload("res://assets/ui/shop/shop_foreground_cash.png")
const DIAMOND_ART := preload("res://assets/ui/shop/shop_foreground_diamond.png")
const GRENADE_ART := preload("res://assets/ui/reference_selection4/grenade_reference.png")
const SMOKE_ART := preload("res://assets/ui/reference_selection4/smoke_reference.png")
const HEALTH_ART := preload("res://assets/ui/heart.png")
const DAMAGE_ART := preload("res://assets/ui/target.png")
const Choice := preload("res://scripts/game/ten_character_selection.gd")
const LiveCharacter := preload("res://scripts/ui/animated_look_preview.gd")

const BASE_WIDTH := 620.0
const BASE_HEIGHT := 680.0

static func _surface(texture: Texture2D, edge: float, margin: float) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.texture_margin_left = edge; style.texture_margin_right = edge
	style.texture_margin_top = edge; style.texture_margin_bottom = edge
	style.content_margin_left = margin; style.content_margin_right = margin
	style.content_margin_top = margin; style.content_margin_bottom = margin
	return style

static func _label(font_size: int, outline := 3, color := Color.WHITE) -> Label:
	var result := Label.new()
	result.add_theme_font_override("font", FONT)
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_constant_override("outline_size", outline)
	result.add_theme_color_override("font_color", color)
	result.add_theme_color_override("font_outline_color", Color("071540"))
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result

static func _image(texture: Texture2D, node_name: String) -> TextureRect:
	var result := TextureRect.new()
	result.name = node_name
	result.texture = texture
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result

static func _action(button: Button, texture: Texture2D, dark_text: bool) -> void:
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := _surface(texture, 0.0, 0.0)
		style.content_margin_bottom = 9.0
		if state == "pressed": style.modulate_color = Color(0.82, 0.82, 0.82, 1.0)
		if state == "disabled": style.modulate_color = Color(0.70, 0.70, 0.70, 1.0)
		button.add_theme_stylebox_override(state, style)
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color(0, 0, 0, 0)
	focus.border_color = Color.WHITE
	focus.set_border_width_all(2); focus.set_corner_radius_all(14)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", 35)
	button.add_theme_constant_override("outline_size", 1 if dark_text else 3)
	var ink := Color("082055") if dark_text else Color.WHITE
	for name in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		button.add_theme_color_override(name, ink)
	button.add_theme_color_override("font_outline_color", Color("12235a") if not dark_text else Color("ffdf6d"))

static func create(owner: Node, node_name: String, item_name: String, item_id: String, kind: String, amount: int, currency: String, detail: String) -> ConfirmationDialog:
	# One live confirmation at a time across the game, including the legacy
	# selector. Ignore a dialog already queued for deletion after cancellation.
	for existing: Node in owner.get_tree().root.find_children("*PurchaseConfirmation", "ConfirmationDialog", true, false):
		if not existing.is_queued_for_deletion(): return null
	if currency not in ["cash", "diamonds"] or amount < 0:
		return null
	var game_state := owner.get_tree().root.get_node_or_null("GameState")
	var balance: int = 0
	if game_state != null: balance = game_state.cash if currency == "cash" else game_state.gems
	var affordable := balance >= amount
	var scrim := ColorRect.new()
	scrim.name = node_name + "Scrim"
	scrim.color = Color(0.01, 0.03, 0.12, 0.43)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	owner.add_child(scrim)
	var dialog := ConfirmationDialog.new()
	dialog.name = node_name
	dialog.set_meta("purchase_design", "blue-item-confirmation-10")
	dialog.title = "Confirm purchase?"
	dialog.dialog_text = "Purchase %s for %d %s?" % [item_name, amount, currency]
	dialog.ok_button_text = "BUY"
	dialog.cancel_button_text = "CANCEL"
	dialog.borderless = true
	dialog.transparent = true
	dialog.transparent_bg = true
	dialog.exclusive = true
	dialog.add_theme_stylebox_override("panel", _surface(PANEL, 48.0, 23.0))
	owner.add_child(dialog)
	var parent_view := owner.get_viewport()
	var refit := func():
		if is_instance_valid(dialog): fit(dialog)
	parent_view.size_changed.connect(refit)
	dialog.tree_exiting.connect(func():
		if is_instance_valid(scrim): scrim.queue_free()
		if is_instance_valid(parent_view) and parent_view.size_changed.is_connected(refit): parent_view.size_changed.disconnect(refit))
	if OS.has_feature("mobile"):
		ScreenUtil.watch(dialog, refit, func() -> Rect2: return ScreenUtil.safe_rect(parent_view))
	# A platform/window dismissal must be treated as cancellation too. In
	# particular, a late signal after Back or a hidden popup must never spend.
	var has_been_visible := [false]
	dialog.visibility_changed.connect(func():
		if dialog.visible:
			has_been_visible[0] = true
		elif has_been_visible[0] and not dialog.is_queued_for_deletion():
			dialog.canceled.emit())
	dialog.close_requested.connect(func():
		if is_instance_valid(dialog) and not dialog.is_queued_for_deletion(): dialog.canceled.emit())
	dialog.get_label().hide()
	dialog.get_ok_button().get_parent().hide()

	var content := VBoxContainer.new()
	content.name = "SelectionPurchaseCard"
	content.custom_minimum_size = Vector2(555, 575)
	content.add_theme_constant_override("separation", 10)
	dialog.add_child(content)

	var title_area := Control.new()
	title_area.custom_minimum_size = Vector2(0, 143)
	title_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(title_area)
	var title := _label(56, 6)
	title.name = "PurchaseHeading"
	title.text = "CONFIRM\nPURCHASE?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("line_spacing", -2)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_area.add_child(title)
	var warning := _image(WARNING, "PurchaseWarning")
	warning.anchor_left = 0.5; warning.anchor_right = 0.5
	warning.offset_left = -211; warning.offset_right = -147
	warning.offset_top = 14; warning.offset_bottom = 74
	title_area.add_child(warning)

	var body := PanelContainer.new()
	body.name = "PurchaseItemPanel"
	body.custom_minimum_size = Vector2(0, 250)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_stylebox_override("panel", _surface(ITEM_PANEL, 30.0, 13.0))
	content.add_child(body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	body.add_child(row)
	var art_frame := PanelContainer.new()
	art_frame.name = "PurchaseArtwork"
	art_frame.custom_minimum_size = Vector2(180, 190)
	art_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var art_style := StyleBoxFlat.new()
	art_style.bg_color = Color("315db7")
	art_style.border_color = Color("0b245f")
	art_style.set_border_width_all(5); art_style.set_corner_radius_all(16)
	art_style.content_margin_left = 6; art_style.content_margin_right = 6
	art_style.content_margin_top = 6; art_style.content_margin_bottom = 6
	art_frame.add_theme_stylebox_override("panel", art_style)
	row.add_child(art_frame)
	var art := Control.new()
	art.clip_contents = true
	art.custom_minimum_size = Vector2(160, 170)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_frame.add_child(art)
	if kind == "character":
		var actor := LiveCharacter.new()
		actor.name = "PurchaseLiveCharacter"
		actor.display_zoom = 1.25
		actor.configure(item_id, Choice.read_selection().weapon)
		actor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.add_child(actor)
	else:
		var texture: Texture2D
		var art_name := "PurchaseItemArtwork"
		match kind:
			"weapon":
				texture = Choice.weapon_icon(item_id)
				art_name = "PurchaseWeaponArtwork"
			"skill": texture = GRENADE_ART if item_id == "grenade" else SMOKE_ART
			"upgrade":
				match item_id:
					"health": texture = HEALTH_ART
					"damage": texture = DAMAGE_ART
					_: texture = SPEED_ART
			"legacy_character":
				var state := owner.get_tree().root.get_node("GameState")
				texture = load(state.character_portrait_path(item_id))
		var icon := _image(texture, art_name)
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.add_child(icon)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 4)
	row.add_child(info)
	var item := _label(38, 4)
	item.name = "PurchaseItemName"; item.text = item_name.to_upper()
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	info.add_child(item)
	var category := _label(20, 2, Color("8ce6f7"))
	category.name = "PurchaseItemDetail"; category.text = detail.to_upper()
	category.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(category)
	var price := HBoxContainer.new()
	price.name = "PurchasePrice"
	price.add_theme_constant_override("separation", 4)
	info.add_child(price)
	var currency_icon := _image(CASH_ART if currency == "cash" else DIAMOND_ART, "PurchaseCurrencyIcon")
	currency_icon.custom_minimum_size = Vector2(60, 57)
	price.add_child(currency_icon)
	var price_words := VBoxContainer.new()
	price_words.add_theme_constant_override("separation", -8)
	price.add_child(price_words)
	var amount_label := _label(57, 4, Color("68f654") if currency == "cash" else Color("70ecff"))
	amount_label.name = "PurchaseAmount"; amount_label.text = str(amount)
	price_words.add_child(amount_label)
	var currency_label := _label(18, 2, Color("ddf6ff"))
	currency_label.name = "PurchaseCurrency"; currency_label.text = currency.to_upper()
	price_words.add_child(currency_label)
	var explain := _label(18, 2, Color("e7f8ff"))
	explain.name = "PurchaseExplanation"
	explain.text = "You are about to purchase this item." if affordable else "Not enough %s to buy this item." % currency
	if not affordable: explain.add_theme_color_override("font_color", Color("ffcf76"))
	explain.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(explain)

	var actions := HBoxContainer.new()
	actions.name = "PurchaseActions"
	actions.add_theme_constant_override("separation", 14)
	content.add_child(actions)
	for confirm in [false, true]:
		var button := Button.new()
		button.name = "ConfirmPurchase" if confirm else "CancelPurchase"
		button.text = "BUY" if confirm else "CANCEL"
		# Keep the approved blue confirmation visible even for a short wallet.
		# The transaction handler independently rechecks funds on confirmation.
		button.disabled = confirm and not affordable
		button.custom_minimum_size = Vector2(0, 100)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_action(button, GOLD_BUTTON if confirm else CANCEL_ART, confirm)
		if confirm: button.pressed.connect(func(): dialog.confirmed.emit())
		else: button.pressed.connect(func(): dialog.canceled.emit())
		actions.add_child(button)
	var footer := _label(20, 2, Color("e6f7ff"))
	footer.name = "PurchaseCancelHint"
	footer.text = "You can cancel before buying."
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.custom_minimum_size = Vector2(0, 29)
	content.add_child(footer)
	return dialog

# Embedded popups use virtual viewport coordinates. Native subwindows use
# screen pixels instead, so both the safe rectangle AND the popup's size must
# pass through the parent viewport's stretch transform before positioning.
static func fitted_geometry(safe: Rect2, stretch: Transform2D, native: bool, parent_position: Vector2i) -> Dictionary:
	var factor := minf(1.0, minf(safe.size.x / (BASE_WIDTH + 20.0), safe.size.y / (BASE_HEIGHT + 20.0)))
	factor = maxf(0.01, factor)
	if native:
		safe = stretch * safe
		var stretch_scale := stretch.get_scale().abs()
		factor *= minf(stretch_scale.x, stretch_scale.y)
	factor = maxf(0.001, factor)
	var size := Vector2i(ceil(BASE_WIDTH * factor), ceil(BASE_HEIGHT * factor))
	var position := Vector2i(safe.position + (safe.size - Vector2(size)) * 0.5)
	if native: position += parent_position
	return {"factor": factor, "size": size, "position": position}

static func fit(dialog: ConfirmationDialog) -> void:
	if not is_instance_valid(dialog) or not dialog.visible: return
	var parent_view := dialog.get_parent().get_viewport()
	var safe := ScreenUtil.safe_rect(parent_view)
	var native := not parent_view.gui_embed_subwindows and DisplayServer.has_feature(DisplayServer.FEATURE_SUBWINDOWS)
	var parent_position := Vector2i.ZERO
	if native:
		var parent_window := dialog.get_parent().get_window()
		if parent_window != null: parent_position = parent_window.position
	var geometry := fitted_geometry(safe, parent_view.get_stretch_transform(), native, parent_position)
	dialog.content_scale_factor = geometry.factor
	dialog.size = geometry.size
	dialog.position = geometry.position
