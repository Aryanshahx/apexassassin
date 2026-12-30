extends Control

const Offers := preload("res://scripts/game/specials.gd")
const Preview := preload("res://scripts/ui/animated_look_preview.gd")
const FontFace := preload("res://assets/fonts/LilitaOne-Regular.ttf")
var item: String
var action := Button.new()
var count := 0
var equipped := false

func setup(id: String, callback: Callable) -> void:
	item = id
	name = "Offer_" + item
	custom_minimum_size = Vector2(640, 274)
	mouse_filter = MOUSE_FILTER_IGNORE
	if Offers.HEROES.has(item):
		var actor := Preview.new()
		actor.configure(item, "knife")
		actor.position = Vector2(56,35)
		actor.size = Vector2(230,206)
		actor.display_zoom = 1.35
		add_child(actor)
	else:
		var blade := TextureRect.new()
		blade.texture = Offers.art(item)
		blade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		blade.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		blade.size = Vector2(255,175)
		blade.pivot_offset = blade.size * 0.5
		blade.rotation = -0.38
		blade.position = Vector2(47,64)
		blade.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(blade)
	action.position = Vector2(365,172)
	action.size = Vector2(246,68)
	action.name = "Unlock_" + id
	action.add_theme_font_override("font", FontFace)
	action.add_theme_font_size_override("font_size",26)
	action.add_theme_constant_override("outline_size",5)
	action.add_theme_color_override("font_outline_color",Color("10203d"))
	action.add_theme_color_override("font_disabled_color",Color.WHITE)
	for state in ["normal","hover","pressed","disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("35ce27") if state == "normal" else Color("65eb32") if state == "hover" else Color("189929") if state == "pressed" else Color("4266ae")
		style.set_corner_radius_all(21)
		style.set_border_width_all(4)
		style.border_color = Color("072450")
		style.shadow_size = 3
		style.shadow_offset = Vector2(0,4)
		action.add_theme_stylebox_override(state,style)
	action.pressed.connect(callback.bind(id))
	add_child(action)

func refresh(selection: Dictionary) -> void:
	count = int(GameState.special_views.get(item,0))
	equipped = item in [selection.weapon, selection.look]
	var owned := count >= Offers.REQUIRED
	action.disabled = equipped or (not owned and not Ads.can_press_reward_ad("cash"))
	action.text = "EQUIPPED" if equipped else "EQUIP" if owned else Ads.ad_button_text("cash").to_upper()
	queue_redraw()

func caption(at: Vector2, title: String, px: int, color := Color.WHITE) -> void:
	var origin := at - Vector2(FontFace.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x * 0.5,0)
	draw_string_outline(FontFace,origin,title,HORIZONTAL_ALIGNMENT_LEFT,-1,px,7,Color("111536"))
	draw_string(FontFace,origin,title,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _draw() -> void:
	var frame := StyleBoxFlat.new()
	frame.set_corner_radius_all(21)
	frame.set_border_width_all(4)
	frame.border_color = Color("131552")
	frame.bg_color = Color("1646bf")
	frame.shadow_size = 3
	frame.shadow_offset = Vector2(0,5)
	draw_style_box(frame,Rect2(10,20,640,246))
	var center := Vector2(170,144)
	for i in range(16):
		var angle := TAU * i / 16
		var points := PackedVector2Array([center])
		for a in [angle,angle+TAU/16]:
			var ray := Vector2.from_angle(a)
			points.append(center + ray / maxf(absf(ray.x)/150,absf(ray.y)/115))
		draw_colored_polygon(points, Color("228be1") if i%2 else Color("19baf7"))
	for i in range(24):
		draw_circle(center,114-i*4,Color(0.65,1,1,0.053))
	draw_colored_polygon(PackedVector2Array([Vector2(320,28),Vector2(364,28),Vector2(320,259)]),Color("228be1"))
	caption(Vector2(172,42),"SPECIAL OFFER",34,Color("ffe669"))
	caption(Vector2(468,91),Offers.ITEMS[item].to_upper(),29)
	caption(Vector2(488,133),"UNLOCKED" if count >= 5 else "WATCH 5 ADS",21,Color("acfaff"))
	for i in range(5):
		draw_rect(Rect2(381+i*44,146,38,9),Color("fbdf45") if count>i else Color("082674"))
	var badge := Vector2(599,49)
	draw_circle(badge,45,Color.WHITE)
	draw_circle(badge,41,Color("ed315f"))
	caption(badge+Vector2(0,10),"%d/5" % count,28)
	var detail := "+40% SPEED" if item=="jackal" else "+75% HEALTH" if item=="nautilus" else "ORBITAL CUT" if item=="orbit_disc" else "PIERCING THRUST"
	caption(Vector2(170,252),detail,22)
