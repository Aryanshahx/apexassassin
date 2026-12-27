extends Control
## Nine genuine buttons over a rebuilt locker screen. Every prize,
## including its exact character ID, is saved before the card is revealed.
signal completed
const FONT := preload("res://assets/fonts/LilitaOne-Regular.ttf")
const DIAMOND_TEX := preload("res://assets/ui/gem.png")
const KEY_TEX := preload("res://assets/ui/v72/key.png")
const SECRET_TEX := preload("res://assets/actors/v72/players/elite.png")
# Match the blue collection screens while keeping every locker interactive.
const VAULT_BG := preload("res://assets/ui/reference_selection4/blue_skull_background.png")
const Choice := preload("res://scripts/game/ten_character_selection.gd")
const DESIGN := Vector2(720, 1280)

# Decorative frame only: the nine rewards remain individual live controls.
class VaultTrim extends Control:
	func _draw() -> void:
		var edge := Color(0.20, 0.80, 1.0, 0.35)
		draw_line(Vector2(26, 135), Vector2(694, 135), edge, 2.0)
		draw_line(Vector2(43, 1137), Vector2(677, 1137), edge, 2.0)
		for x in [28.0, 692.0]:
			draw_circle(Vector2(x, 136), 4.0, Color("75eaff"))
			draw_circle(Vector2(x, 1137), 4.0, Color("75eaff"))

# Each locker is drawn independently inside its own actual Button.
class LockerGlyph extends Control:
	func _draw() -> void:
		draw_rect(Rect2(15, 6, 100, 86), Color("001b51"))
		draw_rect(Rect2(20, 9, 90, 78), Color("2ba7e5"))
		draw_rect(Rect2(25, 14, 80, 68), Color("075495"))
		draw_rect(Rect2(30, 18, 70, 59), Color("0966ad"))
		draw_rect(Rect2(31, 19, 8, 57), Color(0.35, 0.78, 1.0, 0.22))
		for y in [25.0, 34.0, 43.0]:
			draw_line(Vector2(46, y), Vector2(72, y), Color("004277"), 3.0)
		draw_rect(Rect2(83, 39, 11, 23), Color("ffca4b"))
		draw_rect(Rect2(86, 42, 5, 17), Color("8c5a17"))
		draw_circle(Vector2(24, 13), 2.0, Color("b0f4ff"))
		draw_circle(Vector2(106, 13), 2.0, Color("b0f4ff"))
		draw_circle(Vector2(24, 83), 2.0, Color("044576"))
		draw_circle(Vector2(106, 83), 2.0, Color("044576"))

var stage: Control
var remaining: Label
var status: Label
var feature_art: TextureRect
var feature_label: Label
var feature_name: Label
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
	bg.modulate = Color(0.75, 0.88, 1.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var tint := ColorRect.new()
	tint.name = "VaultTint"
	tint.color = Color(0.0, 0.035, 0.16, 0.34)
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tint)
	stage = Control.new()
	stage.name = "LockerStage"
	stage.size = DESIGN
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	var trim := VaultTrim.new()
	trim.name = "TacticalVaultTrim"
	trim.size = DESIGN
	trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(trim)

	var header := Panel.new()
	header.name = "LockerHeader"
	header.position = Vector2(34, 22); header.size = Vector2(652, 80)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_stylebox_override("panel", _box(Color("075fc6"), Color("26d9ff"), 20, 4, 5))
	stage.add_child(header)
	var title := _label(47, 4)
	title.name = "VaultTitle"
	title.text = "LOCKER REWARDS"
	title.position = Vector2(18, 5); title.size = Vector2(616, 67)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(title)
	var subtitle := _label(22, 2)
	subtitle.name = "LockerSubtitle"
	subtitle.text = "THREE KEYS  •  NINE LOCKERS"
	subtitle.position = Vector2(30, 105); subtitle.size = Vector2(660, 28)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_color", Color("d3f5ff"))
	stage.add_child(subtitle)

	# The feature is the exact saved target, or diamonds when no character
	# remains. It never invents or rerolls a prize for a partially opened board.
	var feature := Panel.new()
	feature.name = "FeaturedReward"
	feature.position = Vector2(44, 148); feature.size = Vector2(632, 202)
	feature.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feature.add_theme_stylebox_override("panel", _box(Color("063576"), Color("25c9ff"), 23, 4, 5))
	stage.add_child(feature)
	var art_back := Panel.new()
	art_back.position = Vector2(14, 13); art_back.size = Vector2(186, 176)
	art_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_back.add_theme_stylebox_override("panel", _box(Color("0a2458"), Color("4289cc"), 18, 2))
	feature.add_child(art_back)
	feature_art = _art("FeaturedArtwork", Vector2(20, 16), Vector2(174, 169))
	feature.add_child(feature_art)
	feature_label = _label(21, 2)
	feature_label.name = "FeaturedLabel"
	feature_label.position = Vector2(218, 17); feature_label.size = Vector2(390, 31)
	feature_label.add_theme_color_override("font_color", Color("7be5ff"))
	feature.add_child(feature_label)
	feature_name = _label(37, 3)
	feature_name.name = "FeaturedName"
	feature_name.position = Vector2(217, 49); feature_name.size = Vector2(396, 50)
	feature_name.add_theme_color_override("font_color", Color("fff0a4"))
	feature.add_child(feature_name)
	feature_note = _label(20, 1)
	feature_note.name = "FeaturedNote"
	feature_note.position = Vector2(220, 105); feature_note.size = Vector2(386, 80)
	feature_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feature_note.add_theme_color_override("font_color", Color("def5ff"))
	feature.add_child(feature_note)

	var heading := _label(30, 3)
	heading.name = "ChooseLockersHeading"
	heading.text = "CHOOSE YOUR LOCKERS"
	heading.position = Vector2(40, 362); heading.size = Vector2(640, 44)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage.add_child(heading)
	for index in range(9):
		var card := Button.new()
		card.name = "Locker%d" % index
		card.tooltip_text = "Open locker %d" % (index + 1)
		card.position = Vector2(45 + (index % 3) * 215, 414 + int(index / 3) * 175)
		card.size = Vector2(200, 155)
		card.focus_mode = Control.FOCUS_ALL
		card.clip_contents = true
		card.set_meta("apex_suppress_ui_tap", true)
		card.add_theme_stylebox_override("normal", _box(Color("0752a4"), Color("30d1ff"), 19, 4, 5))
		card.add_theme_stylebox_override("disabled", _box(Color("062b6b"), Color("32659a"), 19, 3, 2))
		card.add_theme_stylebox_override("hover", _box(Color("117bcb"), Color("b8f6ff"), 19, 4, 6))
		card.add_theme_stylebox_override("pressed", _box(Color("0b4492"), Color("ffe070"), 19, 4, 2))
		card.add_theme_stylebox_override("focus", _box(Color(0,0,0,0), Color("e1faff"), 19, 3))
		card.pressed.connect(_pick.bind(index))
		stage.add_child(card)
		buttons.append(card)

	remaining = _label(29, 3)
	remaining.name = "RemainingPicks"
	remaining.position = Vector2(35, 947); remaining.size = Vector2(650, 45)
	remaining.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	remaining.add_theme_color_override("font_color", Color("ffe17a"))
	stage.add_child(remaining)
	for i in range(3):
		var key := _art("Key%d" % i, Vector2(244 + i * 78, 993), Vector2(60, 87))
		stage.add_child(key)
		key.texture = KEY_TEX
		var used := Panel.new()
		used.name = "UsedKey%d" % i
		used.position = Vector2(240 + i * 78, 991); used.size = Vector2(68, 92)
		used.mouse_filter = Control.MOUSE_FILTER_IGNORE
		used.add_theme_stylebox_override("panel", _box(Color(0.01, 0.04, 0.14, 0.78), Color(0,0,0,0), 12, 0))
		var used_label := _label(16, 1)
		used_label.text = "USED"
		used_label.position = Vector2(0, 59); used_label.size = Vector2(68, 25)
		used_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		used.add_child(used_label)
		stage.add_child(used)
		used_key_overlays.append(used)
	status = _label(24, 2)
	status.name = "PrizeMessage"
	status.position = Vector2(30, 1087); status.size = Vector2(660, 54)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_color_override("font_color", Color("e1f5ff"))
	stage.add_child(status)
	done = Button.new()
	done.name = "ContinueButton"
	done.text = "CONTINUE  ›"
	done.position = Vector2(188, 1155); done.size = Vector2(344, 78)
	done.add_theme_font_override("font", FONT)
	done.add_theme_font_size_override("font_size", 34)
	done.add_theme_color_override("font_color", Color("352204"))
	done.add_theme_stylebox_override("normal", _box(Color("ffc548"), Color("fff2a9"), 20, 4, 7))
	done.add_theme_stylebox_override("hover", _box(Color("ffe187"), Color.WHITE, 20, 4, 7))
	done.add_theme_stylebox_override("pressed", _box(Color("d39e37"), Color("ffe59b"), 20, 4, 2))
	done.pressed.connect(_finish)
	stage.add_child(done)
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
	box.shadow_color = Color(0, 0, 0, 0.42)
	box.shadow_size = shadow
	box.shadow_offset = Vector2(0, 4)
	return box

func _label(size: int, outline: int) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_constant_override("outline_size", outline)
	label.add_theme_color_override("font_outline_color", Color("101e1b"))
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
	var s := minf(safe.size.x / DESIGN.x, safe.size.y / DESIGN.y)
	stage.scale = Vector2.ONE * s
	stage.position = safe.position + (safe.size - DESIGN * s) * 0.5

func _opened_prize(index: int) -> Dictionary:
	for prize in GameState.locker_board.get("opened", []):
		if int(prize.index) == index:
			return prize
	return {}

func _reward_id(prize: Dictionary) -> String:
	return String(prize.get("character_id", GameState.VAULT_CHARACTER))

func _character_name(id: String) -> String:
	return String(Choice.LOOK_LABELS.get(id, "Elite" if id == GameState.VAULT_CHARACTER else "Character"))

func _character_art(id: String) -> Texture2D:
	if Choice.SUPERIOR_LOOKS.has(id): return Choice.portrait(id)
	if id == GameState.VAULT_CHARACTER: return SECRET_TEX
	return DIAMOND_TEX

func _refresh_feature() -> void:
	var board: Dictionary = GameState.locker_board
	var legacy := int(board.get("reward_version", 1)) < 2
	var target := GameState.VAULT_CHARACTER if legacy else String(board.get("character_id", ""))
	if int(board.get("character_slot", -1)) < 0 or (not legacy and not Choice.SUPERIOR_LOOKS.has(target)):
		feature_art.texture = DIAMOND_TEX
		feature_label.text = "DIAMOND VAULT"
		feature_name.text = "DIAMONDS"
		feature_note.text = "Every locker contains diamonds.\nAll Superior characters are owned." if not legacy else "Every locker contains diamonds."
		return
	feature_art.texture = _character_art(target)
	feature_label.text = "CLASSIC REWARD" if legacy else "FEATURED SUPERIOR"
	feature_name.text = _character_name(target).to_upper()
	var already_revealed := false
	for prize in board.get("opened", []):
		if String(prize.kind) == "character" and _reward_id(prize) == target: already_revealed = true
	if already_revealed:
		feature_note.text = "Unlocked and saved.\n" + ("Find this character in Superior." if not legacy else "Your Elite reward is preserved.")
	elif (not legacy and GameState.is_superior_unlocked(target)) or (legacy and GameState.is_unlocked(target)):
		feature_note.text = "Already owned.\nDiamonds replace a duplicate."
	else:
		feature_note.text = (Choice.bonus_label(target) + "  •  " if not legacy else "") + "Hidden in one of nine lockers."

func _refresh() -> void:
	if not GameState.locker_ready(): return
	_refresh_feature()
	var opened: int = GameState.locker_board.opened.size()
	remaining.text = "%d OF 3 PICKS REMAINING" % (3 - opened) if opened < 3 else "ALL REWARDS SECURED"
	done.visible = opened >= 3
	status.text = "Choose a locker to reveal your reward" if opened < 3 else "Your rewards are saved"
	for i in range(used_key_overlays.size()): used_key_overlays[i].visible = i < opened
	for i in range(buttons.size()):
		var card := buttons[i]
		for child in card.get_children():
			card.remove_child(child)
			child.queue_free()
		var prize := _opened_prize(i)
		card.disabled = not prize.is_empty() or opened >= 3
		if prize.is_empty():
			var glyph := LockerGlyph.new()
			glyph.name = "LockerArtwork"
			glyph.position = Vector2(35, 12)
			glyph.size = Vector2(130, 95)
			glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if opened >= 3: glyph.modulate = Color(0.50, 0.62, 0.76)
			card.add_child(glyph)
			var lock_text := _label(19, 1)
			lock_text.name = "Caption"
			lock_text.text = "LOCKED" if opened >= 3 else "TAP TO OPEN"
			lock_text.position = Vector2(6, 112)
			lock_text.size = Vector2(188, 31)
			lock_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lock_text.add_theme_color_override("font_color", Color("9bb7d4") if opened >= 3 else Color("e4f5ff"))
			card.add_child(lock_text)
			continue
		var reveal := Panel.new()
		reveal.name = "RevealedPrize"
		reveal.position = Vector2(4, 4)
		reveal.size = card.size - Vector2(8, 8)
		reveal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		reveal.add_theme_stylebox_override("panel", _box(Color("075e91"), Color("ffd35d"), 18, 3))
		card.add_child(reveal)
		var artwork := _art("Artwork", Vector2(42, 8), Vector2(108, 91))
		var caption := _label(20, 1)
		caption.name = "Caption"
		caption.position = Vector2(4, 102)
		caption.size = Vector2(184, 27)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var sub := _label(15, 1)
		sub.position = Vector2(4, 126)
		sub.size = Vector2(184, 19)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if String(prize.kind) == "character":
			var id := _reward_id(prize)
			artwork.texture = _character_art(id)
			caption.text = _character_name(id).to_upper()
			caption.add_theme_color_override("font_color", Color("ffe19a"))
			sub.text = "UNLOCKED"
		else:
			artwork.texture = DIAMOND_TEX
			caption.text = "+%d DIAMONDS" % int(prize.amount)
			caption.add_theme_color_override("font_color", Color("91edf4"))
			sub.text = "OWNED BONUS" if prize.has("replacement_for") else "SAVED"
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
	if String(prize.kind) == "character":
		status.text = _character_name(_reward_id(prize)).to_upper() + " UNLOCKED!"
	elif prize.has("replacement_for"):
		status.text = "ALREADY OWNED  •  +%d DIAMONDS" % int(prize.amount)
	else:
		status.text = "+%d DIAMONDS SAVED" % int(prize.amount)
	var card := buttons[index]
	card.pivot_offset = card.size * 0.5
	card.scale = Vector2.ONE * 0.91
	var tween := create_tween()
	tween.tween_property(card, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _finish() -> void:
	if GameState.finish_locker_board():
		completed.emit()
		queue_free()
	else:
		status.text = "Could not save your progress. Please try Continue again."
