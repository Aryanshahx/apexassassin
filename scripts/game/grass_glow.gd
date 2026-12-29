extends Node2D
## Trace the animated parts above the canopy, without replacing rig materials.
var actors: Array[Node2D] = []
var hero: Node2D
var power := 0.0

func _ready() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
render_mode unshaded, blend_add;
varying vec4 ink;
void vertex(){ ink = COLOR; }
void fragment(){
	vec2 u = dFdx(UV) * 3.0;
	vec2 v = dFdy(UV) * 3.0;
	float a = texture(TEXTURE,UV).a;
	float around = texture(TEXTURE,UV+u).a + texture(TEXTURE,UV-u).a
		+ texture(TEXTURE,UV+v).a + texture(TEXTURE,UV-v).a;
	float soft = texture(TEXTURE,UV+u+v).a + texture(TEXTURE,UV-u-v).a
		+ texture(TEXTURE,UV+u-v).a + texture(TEXTURE,UV-u+v).a;
	float edge = abs(a - around*0.25);
	COLOR = vec4(ink.rgb, ink.a * (a*0.24 + edge*1.3 + soft*0.085*(1.0-a)));
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	material = mat

func sync(level: Node2D, age: float) -> void:
	var had := not actors.is_empty()
	actors.clear()
	hero = level.player_rig
	if level.in_grass(level.player_pos): actors.append(hero)
	for g in level.guards:
		if g.alive and level.in_grass(g.pos): actors.append(g.rig)
	power = 0.86 + 0.11 * sin(age * 4.0)
	if had or not actors.is_empty(): queue_redraw()

func _draw() -> void:
	var inverse := global_transform.affine_inverse()
	for actor in actors:
		if not is_instance_valid(actor) or not actor.visible: continue
		var tint := Color("37ffc1") if actor == hero else Color("ff632a")
		tint.a = power
		_trace(actor,inverse,tint)
	draw_set_transform(Vector2.ZERO)

func _trace(node: Node, inverse: Transform2D, tint: Color) -> void:
	if node is CanvasItem and not node.visible: return
	if node is Sprite2D and node.texture and node.modulate.a * node.self_modulate.a > 0.05:
		var transform: Transform2D = inverse * node.global_transform
		if absf(transform.determinant()) < 0.0000001: return
		draw_set_transform_matrix(transform)
		var rect: Rect2 = node.get_rect()
		if node.flip_h: rect.size.x *= -1
		if node.flip_v: rect.size.y *= -1
		if node.region_enabled: draw_texture_rect_region(node.texture,rect,node.region_rect,tint)
		else: draw_texture_rect(node.texture,rect,false,tint)
	elif node is Polygon2D and node.texture and node.uv.size() == node.polygon.size() and node.polygon.size() >= 3:
		var uv: PackedVector2Array = node.uv
		for i in uv.size(): uv[i] /= node.texture.get_size()
		draw_set_transform_matrix(inverse * node.global_transform)
		if node.polygons.is_empty():
			draw_colored_polygon(node.polygon,tint,uv,node.texture)
		else:
			var vertices: PackedVector2Array = node.polygon
			for face in node.polygons:
				var points := PackedVector2Array()
				var coords := PackedVector2Array()
				for index in face:
					points.append(vertices[index])
					coords.append(uv[index])
				# A folding elbow can momentarily flatten or cross its own quad.
				for j in range(1,points.size()-1):
					var a := points[0]
					var b := points[j]
					var c := points[j+1]
					if absf((b-a).cross(c-a)) < 0.01: continue
					draw_colored_polygon(PackedVector2Array([a,b,c]),tint,PackedVector2Array([coords[0],coords[j],coords[j+1]]),node.texture)
	for child in node.get_children(): _trace(child,inverse,tint)
