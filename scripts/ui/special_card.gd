extends Control

const Offers := preload("res://scripts/game/specials.gd")
const Preview := preload("res://scripts/ui/animated_look_preview.gd")
const FontFace := preload("res://assets/fonts/LilitaOne-Regular.ttf")
# Shared across offers. Only the background quad animates, keeping text and art steady.
static var rays: Shader
var item: String
var overlay := Control.new()
var action := Button.new()
var count := 0
var equipped := false

func setup(id: String, callback: Callable) -> void:
	item = id
	name = "Offer_" + item
	custom_minimum_size = Vector2(640, 274)
	mouse_filter = MOUSE_FILTER_IGNORE
	if rays == null:
		rays = Shader.new()
		rays.code = """
shader_type canvas_item;
void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(300.0,230.0);
	float d = length(p);
	float a = atan(p.y,p.x + 0.0001);
	float ray = smoothstep(-0.12,0.12,cos(8.0*a - TIME*1.5));
	float pulse = 0.5 + 0.5*sin(TIME*2.4);
	vec3 sky = mix(vec3(0.10,0.43,0.87),vec3(0.10,0.74,0.98),ray);
	float glow = 1.0 - smoothstep(14.0,100.0 + 24.0*pulse,d);
	COLOR = vec4(mix(sky,vec3(0.84,1.0,1.0),glow*(0.75+0.22*pulse)),1.0);
}
"""
	var light := ColorRect.new()
	light.name = "RotatingGlow"
	light.position = Vector2(20,29)
	light.size = Vector2(300,230)
	light.mouse_filter = MOUSE_FILTER_IGNORE
	var fx := ShaderMaterial.new()
	fx.shader = rays
	light.material = fx
	add_child(light)
	# Layer the animated panel behind the captions but above the frame.
	overlay.mouse_filter = MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	overlay.draw.connect(_draw_labels)
	add_child(overlay)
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
		blade.size = Vector2(272,180)
		blade.pivot_offset = blade.size * 0.5
		blade.rotation = 0.38
		blade.position = Vector2(34,55)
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
	overlay.queue_redraw()

func caption(panel: Control, at: Vector2, title: String, px: int, color := Color.WHITE) -> void:
	var origin := at - Vector2(FontFace.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x * 0.5,0)
	panel.draw_string_outline(FontFace,origin,title,HORIZONTAL_ALIGNMENT_LEFT,-1,px,7,Color("111536"))
	panel.draw_string(FontFace,origin,title,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _draw() -> void:
	var frame := StyleBoxFlat.new()
	frame.set_corner_radius_all(21)
	frame.set_border_width_all(4)
	frame.border_color = Color("131552")
	frame.bg_color = Color("1646bf")
	frame.shadow_size = 3
	frame.shadow_offset = Vector2(0,5)
	draw_style_box(frame,Rect2(10,20,640,246))
	draw_colored_polygon(PackedVector2Array([Vector2(320,28),Vector2(364,28),Vector2(320,259)]),Color("228be1"))

func _draw_labels() -> void:
	var panel := overlay
	caption(panel,Vector2(172,42),"SPECIAL OFFER",34,Color("ffe669"))
	caption(panel,Vector2(468,91),Offers.ITEMS[item].to_upper(),29)
	caption(panel,Vector2(488,133),"UNLOCKED" if count >= 5 else "WATCH 5 ADS",21,Color("acfaff"))
	for i in range(5):
		panel.draw_rect(Rect2(381+i*44,146,38,9),Color("fbdf45") if count>i else Color("082674"))
	var badge := Vector2(599,49)
	panel.draw_circle(badge,45,Color.WHITE)
	panel.draw_circle(badge,41,Color("ed315f"))
	caption(panel,badge+Vector2(0,10),"%d/5" % count,28)
	var detail := "+40% SPEED" if item=="jackal" else "+75% HEALTH" if item=="nautilus" else "HITS 2 NEARBY" if item=="orbit_disc" else "+50% REACH"
	caption(panel,Vector2(170,252),detail,22)
