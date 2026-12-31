extends Control
## Reference-styled presentation of the existing, already-saved three-key
## board. The nine cards, target, amounts, balances and picks are all live.
signal completed
signal postponed

const FONT := preload("res://assets/fonts/LilitaOne-Regular.ttf")
const DIAMOND_TEX := preload("res://assets/ui/gem.png")
const KEY_TEX := preload("res://assets/ui/v72/key.png")
const USED_KEY_TEX := preload("res://assets/ui/locker16/key_used.png")
const CHEST_TEX := preload("res://assets/ui/locker16/chest.png")
const GIFT_TEX := preload("res://assets/ui/home_reference10/gift.png")
const CLOSE_TEX := preload("res://assets/ui/reference_selection4/close_red.png")
const SECRET_TEX := preload("res://assets/actors/v72/players/elite.png")
const VAULT_BG := preload("res://assets/ui/reference_selection4/blue_skull_background.png")
const Choice := preload("res://scripts/game/ten_character_selection.gd")
const DESIGN := Vector2(720, 1280)

class FeatureRays extends Control:
	func _draw() -> void:
		var center := Vector2(132, 102)
		for i in range(16):
			var a := TAU * float(i) / 16.0
			var b := a + 0.19
			var points := PackedVector2Array([center, center + Vector2.from_angle(a) * 300.0, center + Vector2.from_angle(b) * 300.0])
			draw_colored_polygon(points, Color(0.10, 0.65, 1.0, 0.12))

class HeadingLines extends Control:
	func _draw() -> void:
		draw_line(Vector2(10, 25), Vector2(90, 25), Color("ffd82b"), 6.0, true)
		draw_line(Vector2(590, 25), Vector2(670, 25), Color("ffd82b"), 6.0, true)

var stage: Control
var remaining: Label
var status: Label
var diamonds_saved: Label
var feature_art: TextureRect
var feature_label: Label
var feature_name: Label
var feature_bonus: Label
var feature_note: Label
var buttons: Array[Button] = []
var used_key_overlays: Array[Control] = []
var done: Button

func _ready() -> void:
	name = "LockerRewards"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := TextureRect.new()
	bg.name = "VaultBackdrop"
	bg.texture = VAULT_BG
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	stage = Control.new()
	stage.name = "LockerStage"
	stage.size = DESIGN
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)

	var header := Panel.new()
	header.name = "LockerHeader"
	header.position = Vector2(70, 35); header.size = Vector2(525, 81)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_stylebox_override("panel", _box(Color("0755b6"), Color("29d5ff"), 22, 6, 5))
	stage.add_child(header)
	var title := _label(39, 4)
	title.name = "VaultTitle"
	title.text = "SPECIAL REWARDS"
	title.position = Vector2(90, 5); title.size = Vector2(420, 70)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.clip_text = true
	header.add_child(title)
	var gift := _art("HeaderGift", Vector2(75, 14), Vector2(112, 106))
	gift.texture = GIFT_TEX
	stage.add_child(gift)
	var close := Button.new()
	close.name = "CloseLocker"
	close.tooltip_text = "Close and keep your remaining picks"
	close.position = Vector2(600, 35); close.size = Vector2(75, 75)
	for state in ["normal", "hover", "pressed", "focus"]:
		var art := StyleBoxTexture.new()
		art.texture = CLOSE_TEX
		close.add_theme_stylebox_override(state, art)
	close.pressed.connect(_close_board)
	stage.add_child(close)

	# The saved board determines this feature; no reward is invented or rerolled.
	var feature := Panel.new()
	feature.name = "FeaturedReward"
	feature.position = Vector2(40, 139); feature.size = Vector2(640, 198)
	feature.clip_contents = true
	feature.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feature.add_theme_stylebox_override("panel", _box(Color("063c9a"), Color("27d7ff"), 28, 6, 5))
	stage.add_child(feature)
	var rays := FeatureRays.new()
	rays.name = "FeatureRays"
	rays.size = feature.size
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feature.add_child(rays)
	feature_art = _art("FeaturedArtwork", Vector2(15, 10), Vector2(245, 177))
	feature.add_child(feature_art)
	var badge := Panel.new()
	badge.name = "FeatureBadge"
	badge.position = Vector2(265, 19); badge.size = Vector2(352, 39)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", _box(Color("ffce21"), Color("8a4b04"), 14, 3, 2))
	feature.add_child(badge)
	feature_label = _label(23, 0)
	feature_label.name = "FeaturedLabel"
	feature_label.position = Vector2(8, 1); feature_label.size = Vector2(336, 35)
	feature_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	feature_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	feature_label.add_theme_color_override("font_color", Color("161326"))
	feature_label.clip_text = true
	badge.add_child(feature_label)
	feature_name = _label(37, 4)
	feature_name.name = "FeaturedName"
	feature_name.position = Vector2(268, 62); feature_name.size = Vector2(350, 47)
	feature_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	feature_name.clip_text = true
	feature.add_child(feature_name)
	feature_bonus = _label(26, 3)
	feature_bonus.name = "FeaturedBonus"
	feature_bonus.position = Vector2(270, 108); feature_bonus.size = Vector2(340, 33)
	feature_bonus.add_theme_color_override("font_color", Color("a4ff32"))
	feature_bonus.clip_text = true
	feature.add_child(feature_bonus)
	feature_note = _label(20, 2)
	feature_note.name = "FeaturedNote"
	feature_note.position = Vector2(271, 142); feature_note.size = Vector2(342, 48)
	feature_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feature_note.clip_text = true
	feature.add_child(feature_note)

	var lines := HeadingLines.new()
	lines.position = Vector2(20, 350); lines.size = Vector2(680, 52)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(lines)
	var heading := _label(32, 4)
	heading.name = "ChooseLockersHeading"
	heading.text = "CHOOSE YOUR LOCKERS"
	heading.position = Vector2(110, 349); heading.size = Vector2(500, 52)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading.clip_text = true
	stage.add_child(heading)
	for index in range(9):
		var card := Button.new()
		card.name = "Locker%d" % index
		card.tooltip_text = "Open locker %d" % (index + 1)
		card.position = Vector2(30 + (index % 3) * 221, 409 + int(index / 3) * 174)
		card.size = Vector2(218, 161)
		card.focus_mode = Control.FOCUS_ALL
		card.clip_contents = true
		card.set_meta("apex_suppress_ui_tap", true)
		card.add_theme_stylebox_override("normal", _box(Color("084cbd"), Color("2fd4ff"), 22, 6, 4))
		card.add_theme_stylebox_override("disabled", _box(Color("0847ad"), Color("198de0"), 22, 5, 3))
		card.add_theme_stylebox_override("hover", _box(Color("116bd3"), Color("b8f6ff"), 22, 6, 5))
		card.add_theme_stylebox_override("pressed", _box(Color("073d9b"), Color("ffe070"), 22, 6, 2))
		card.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0), Color.WHITE, 22, 3))
		card.pressed.connect(_pick.bind(index))
		stage.add_child(card)
		buttons.append(card)

	var footer := Panel.new()
	footer.name = "PicksPanel"
	footer.position = Vector2(35, 950); footer.size = Vector2(650, 284)
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_theme_stylebox_override("panel", _box(Color("062d8c"), Color("27d7ff"), 30, 6, 5))
	stage.add_child(footer)
	remaining = _label(34, 4)
	remaining.name = "RemainingPicks"
	remaining.position = Vector2(30, 6); remaining.size = Vector2(590, 48)
	remaining.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	remaining.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(remaining)
	for i in range(3):
		var position := Vector2(203 + i * 95, 58)
		var key := _art("Key%d" % i, position, Vector2(68, 82))
		key.texture = KEY_TEX
		key.pivot_offset = key.size * 0.5
		key.rotation = deg_to_rad(-135.0)
		footer.add_child(key)
		var used := _art("UsedKey%d" % i, position, Vector2(68, 82))
		used.texture = USED_KEY_TEX
		used.pivot_offset = used.size * 0.5
		used.rotation = deg_to_rad(-135.0)
		used.visible = false
		footer.add_child(used)
		used_key_overlays.append(used)
	var diamond := _art("SavedDiamondArtwork", Vector2(116, 151), Vector2(70, 65))
	diamond.texture = DIAMOND_TEX
	footer.add_child(diamond)
	diamonds_saved = _label(29, 3)
	diamonds_saved.name = "DiamondsSaved"
	diamonds_saved.position = Vector2(188, 154); diamonds_saved.size = Vector2(415, 55)
	diamonds_saved.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	diamonds_saved.add_theme_color_override("font_color", Color("ffe82d"))
	diamonds_saved.clip_text = true
	footer.add_child(diamonds_saved)
	status = _label(19, 2)
	status.name = "PrizeMessage"
	status.position = Vector2(20, 216); status.size = Vector2(610, 48)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.add_child(status)
	done = Button.new()
	done.name = "ContinueButton"
	done.text = "CONTINUE  ›"
	done.position = Vector2(165, 214); done.size = Vector2(320, 58)
	done.add_theme_font_override("font", FONT)
	done.add_theme_font_size_override("font_size", 27)
	done.add_theme_color_override("font_color", Color("352204"))
	done.add_theme_stylebox_override("normal", _box(Color("ffc548"), Color("fff2a9"), 17, 4, 4))
	done.add_theme_stylebox_override("hover", _box(Color("ffe187"), Color.WHITE, 17, 4, 4))
	done.add_theme_stylebox_override("pressed", _box(Color("d39e37"), Color("ffe59b"), 17, 4, 2))
	done.pressed.connect(_finish)
	footer.add_child(done)
	get_viewport().size_changed.connect(_fit)
	ScreenUtil.watch(self, _fit)
	_fit()
	_refresh()

func _box(fill: Color, border: Color, radius: int, width: int, shadow := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	box.shadow_color = Color(0.0, 0.02, 0.15, 0.9)
	box.shadow_size = shadow
	box.shadow_offset = Vector2(0, 4)
	return box

func _label(size: int, outline: int) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_constant_override("outline_size", outline)
	label.add_theme_color_override("font_outline_color", Color("0c1028"))
	label.add_theme_color_override("font_color", Color.WHITE)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _art(node_name: String, where: Vector2, dimensions: Vector2) -> TextureRect:
	var artwork := TextureRect.new()
	artwork.name = node_name
	artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	artwork.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
	artwork.position = where
	artwork.size = dimensions
	return artwork

func _fit() -> void:
	var safe := ScreenUtil.safe_rect(get_viewport())
	_layout_in_safe_rect(safe)

func _layout_in_safe_rect(safe: Rect2) -> void:
	var s := minf(safe.size.x / DESIGN.x, safe.size.y / DESIGN.y)
	stage.scale = Vector2.ONE * s
	stage.position = safe.position + (safe.size - DESIGN * s) * 0.5

func _opened_prize(index: int) -> Dictionary:
	for prize in GameState.locker_board.get("opened", []):
		if int(prize.index) == index: return prize
	return {}

func _reward_id(prize: Dictionary) -> String:
	return String(prize.get("character_id", GameState.VAULT_CHARACTER))

func _character_name(id: String) -> String:
	return String(Choice.LOOK_LABELS.get(id, "Elite" if id == GameState.VAULT_CHARACTER else "Character"))

func _character_art(id: String) -> Texture2D:
	if Choice.is_superior(id): return Choice.portrait(id)
	if id == GameState.VAULT_CHARACTER: return SECRET_TEX
	return DIAMOND_TEX

const Runner := preload("res://scripts/ui/animated_look_preview.gd")
const ClassicRunner := preload("res://scripts/game/v72_sprite_rig.gd")

func _show_runner(frame: TextureRect, id: String) -> void:
	var old := frame.get_node_or_null("PrizeRunner")
	frame.self_modulate.a = 1.0 if id.is_empty() else 0.0
	if old != null:
		if old.get_meta("prize") == id: return
		frame.remove_child(old)
		old.queue_free()
	if id.is_empty(): return
	var actor: Node
	if id == GameState.VAULT_CHARACTER:
		var classic := ClassicRunner.new()
		classic.setup(id)
		classic.scale = Vector2.ONE * minf(frame.size.x, frame.size.y) / 50.0
		classic.position = frame.size * 0.5
		classic.set_moving(true)
		actor = classic
	else:
		var runner := Runner.new()
		runner.display_zoom = 1.19 * 1.4
		# Run across the wide card so the blade and feet fit at full stride.
		runner.display_offset = Vector2(0, frame.size.y * 0.095)
		runner.pivot_offset = frame.size * 0.5
		runner.rotation = PI * 0.5
		runner.ready.connect(func(): runner.clip_contents = false, CONNECT_ONE_SHOT)
		runner.configure(id, Choice.read_selection().weapon)
		runner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		actor = runner
	actor.name = "PrizeRunner"
	actor.set_meta("prize", id)
	frame.add_child(actor)

func _refresh_feature() -> void:
	var board: Dictionary = GameState.locker_board
	var legacy := int(board.get("reward_version", 1)) < 2
	var target := GameState.VAULT_CHARACTER if legacy else String(board.get("character_id", ""))
	feature_bonus.text = ""
	if int(board.get("character_slot", -1)) < 0 or (not legacy and not Choice.is_superior(target)):
		_show_runner(feature_art, "")
		feature_art.texture = DIAMOND_TEX
		feature_label.text = "DIAMOND VAULT"
		feature_name.text = "DIAMONDS"
		feature_note.text = "Every locker contains diamonds."
		return
	feature_art.texture = _character_art(target)
	_show_runner(feature_art, target)
	feature_label.text = "CLASSIC REWARD" if legacy else "FEATURED SUPERIOR"
	feature_name.text = _character_name(target).to_upper()
	if not legacy: feature_bonus.text = Choice.bonus_label(target)
	var already_revealed := false
	for prize in board.get("opened", []):
		if String(prize.kind) == "character" and _reward_id(prize) == target: already_revealed = true
	if already_revealed:
		feature_note.text = "Unlocked and saved."
	elif (not legacy and GameState.is_superior_unlocked(target)) or (legacy and GameState.is_unlocked(target)):
		feature_note.text = "Owned. Diamonds replace a duplicate."
	else:
		feature_note.text = "Hidden in one locker"

func _refresh() -> void:
	if not GameState.locker_ready(): return
	_refresh_feature()
	var opened: int = GameState.locker_board.opened.size()
	var left := 3 - opened
	remaining.text = "%d PICK%s LEFT" % [left, "" if left == 1 else "S"] if left > 0 else "ALL REWARDS SECURED"
	done.visible = opened >= 3
	status.visible = opened < 3
	status.text = ""
	var saved_diamonds := 0
	for prize in GameState.locker_board.opened:
		if String(prize.kind) == "diamonds": saved_diamonds += int(prize.amount)
	diamonds_saved.text = "%d DIAMONDS SAVED" % saved_diamonds
	for i in range(used_key_overlays.size()): used_key_overlays[i].visible = i < opened
	for i in range(buttons.size()):
		var card := buttons[i]
		for child in card.get_children():
			card.remove_child(child)
			child.queue_free()
		var prize := _opened_prize(i)
		card.disabled = not prize.is_empty() or opened >= 3
		if prize.is_empty():
			var art := _art("LockerArtwork", Vector2(30, 17), Vector2(158, 100))
			art.texture = CHEST_TEX
			if opened >= 3: art.modulate = Color(0.58, 0.66, 0.78)
			card.add_child(art)
			var caption := _label(20, 3)
			caption.name = "Caption"
			caption.text = "LOCKED" if opened >= 3 else "TAP TO OPEN"
			caption.position = Vector2(4, 118); caption.size = Vector2(210, 31)
			caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			caption.clip_text = true
			if opened >= 3: caption.add_theme_color_override("font_color", Color("9fb8d7"))
			card.add_child(caption)
			continue
		var reveal := Panel.new()
		reveal.name = "RevealedPrize"
		reveal.position = Vector2(3, 3); reveal.size = card.size - Vector2(6, 6)
		reveal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		reveal.add_theme_stylebox_override("panel", _box(Color("0751a9"), Color("94ff3d"), 19, 6, 2))
		card.add_child(reveal)
		var artwork := _art("Artwork", Vector2(52, 9), Vector2(102, 86))
		var caption := _label(23, 3)
		caption.name = "Caption"
		caption.position = Vector2(3, 95); caption.size = Vector2(206, 32)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.clip_text = true
		var sub := _label(15, 2)
		sub.name = "SavedCaption"
		sub.position = Vector2(4, 127); sub.size = Vector2(204, 22)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if String(prize.kind) == "character":
			artwork.texture = _character_art(_reward_id(prize))
			_show_runner(artwork, _reward_id(prize))
			caption.text = _character_name(_reward_id(prize)).to_upper()
			sub.text = "UNLOCKED ✓"
		else:
			artwork.texture = DIAMOND_TEX
			caption.text = "+%d" % int(prize.amount)
			sub.text = "OWNED BONUS ✓" if prize.has("replacement_for") else "SAVED ✓"
		reveal.add_child(artwork)
		reveal.add_child(caption)
		reveal.add_child(sub)

func _pick(index: int) -> void:
	var prize: Dictionary = GameState.open_locker(index)
	if prize.is_empty():
		if index >= 0 and index < buttons.size() and not buttons[index].disabled:
			status.text = "Could not save this reward. Please try again."
		return
	Sfx.play("unlockkey", -3.0)
	_refresh()
	var card := buttons[index]
	card.pivot_offset = card.size * 0.5
	card.scale = Vector2.ONE * 0.93
	var tween := create_tween().set_ignore_time_scale(true)
	tween.tween_property(card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if prize.kind == "character":
		_reveal_character(_reward_id(prize))

func _reveal_character(id: String) -> void:
	# Keep every remaining pick visible and tappable during the celebration.
	var feature: Control = stage.get_node("FeaturedReward")
	var shade := Panel.new()
	shade.name = "CharacterUnlock"
	shade.position = feature.position
	shade.size = feature.size
	shade.clip_contents = true
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.add_theme_stylebox_override("panel", _box(Color("122c89"), Color("ffdc51"), 28, 6))
	shade.modulate.a = 0.0
	stage.add_child(shade)
	var center := feature_art.position + feature_art.size * 0.5
	var rays := FeatureRays.new()
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rays.pivot_offset = Vector2(132,102)
	rays.position = center - rays.pivot_offset
	shade.add_child(rays)
	var hero := _art("UnlockedHero", feature_art.position, feature_art.size)
	hero.pivot_offset = hero.size * 0.5
	hero.position.y += 64.0
	hero.scale = Vector2.ONE * 0.22
	shade.add_child(hero)
	_show_runner(hero, id)
	var title := _label(34, 6)
	title.text = "NEW CHARACTER!"
	title.position = Vector2(265, 41)
	title.size = Vector2(352, 50)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("ffdf55"))
	shade.add_child(title)
	var caption := _label(37, 5)
	caption.text = _character_name(id).to_upper()
	caption.position = Vector2(265, 96)
	caption.size = Vector2(352, 64)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.modulate.a = 0.0
	shade.add_child(caption)
	var reveal := shade.create_tween().set_ignore_time_scale(true)
	reveal.tween_property(shade, "modulate:a", 1.0, 0.16)
	reveal.parallel().tween_property(hero, "position", center - hero.pivot_offset, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	reveal.parallel().tween_property(hero, "scale", Vector2.ONE, 0.46).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	reveal.parallel().tween_property(caption, "modulate:a", 1.0, 0.20).set_delay(0.32)
	reveal.parallel().tween_property(rays, "rotation", 0.85, 1.85)
	reveal.tween_property(shade, "modulate:a", 0.0, 0.22)
	reveal.tween_callback(shade.queue_free)

func _close_board() -> void:
	if GameState.locker_ready() and GameState.locker_board.opened.size() >= 3:
		_finish()
		return
	# The board and its unopened picks are already saved. Only defer reopening
	# for this app session; the Home key control reopens it explicitly.
	GameState.locker_deferred16 = true
	postponed.emit()
	queue_free()

func _finish() -> void:
	if GameState.finish_locker_board():
		GameState.locker_deferred16 = false
		completed.emit()
		queue_free()
	else:
		status.visible = true
		status.text = "Could not save your progress. Please try Continue again."
