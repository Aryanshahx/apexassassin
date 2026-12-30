extends Node2D

enum Kind { AUTO, GLASS, MANUAL, ICE }
var kind := Kind.AUTO
var opened := 0.0
var latched := false
var entrance := false
var span := 40.0
var hold := 0.0

func install(level: Node2D, point: Vector2, normal: Vector2, style: int, entry := false) -> void:
	kind = style
	entrance = entry
	position = point
	rotation = normal.angle() - PI/2
	z_index = 3
	level.add_child(self)
	for width in [54.0,42.0,30.0,20.0]:
		var edge: Vector2 = normal.orthogonal() * width
		if level._los(point-edge,point+edge):
			span = width
			break

func tap(point: Vector2) -> bool:
	if entrance or kind != Kind.MANUAL or latched: return false
	var p := (point-position).rotated(-rotation)
	if absf(p.x) > span+10 or absf(p.y) > 28: return false
	latched = true
	return true

func blocks(a: Vector2, b: Vector2) -> bool:
	if entrance or opened >= 0.84: return false
	var start := (a-position).rotated(-rotation)
	var end := (b-position).rotated(-rotation)
	if absf(start.y) < 12 and absf(end.y) > absf(start.y) and start.y*end.y >= 0: return false
	if absf(end.y) <= 12 and absf(end.x) <= span: return true
	if start.y*end.y >= 0: return false
	return absf(start.lerp(end,start.y/(start.y-end.y)).x) <= span

func tick(level: Node2D, dt: float) -> void:
	var near := position.distance_to(level.player_pos) < span + 52
	if entrance:
		near = level.arrival_fx.age < 0.86 or position.distance_to(level.player_pos) < 26
	if kind == Kind.ICE and near: latched = true
	if kind == Kind.MANUAL: near = false
	if not latched and not entrance:
		for g in level.guards:
			if g.alive and position.distance_to(g.pos) < span + 55:
				near = true
				break
	hold = 0.45 if near else maxf(0.0,hold-dt)
	var before := opened
	opened = move_toward(opened,1.0 if latched or hold > 0 else 0.0,dt*(2.4 if kind==Kind.ICE else 4.5))
	if before != opened: queue_redraw()

func _draw() -> void:
	var tint: Color = [Color("52ffcd"),Color("76ddff"),Color("ffbb37"),Color("ccffff")][kind]
	var dark := Color("112038")
	var u := smoothstep(0,1,opened)
	if entrance:
		draw_rect(Rect2(-span,-span,span*2,span*2),Color("0b1423"))
		for side in [-1.0,1.0]:
			var x: float = side*span
			var edge := x*u
			draw_rect(Rect2(minf(edge,x),-span,span*(1-u),span*2),Color("425775"))
			for k in 5:
				var y := span*(-0.8+k*0.4)
				draw_line(Vector2(x,y),Vector2(edge,y),dark,3)
			draw_line(Vector2(edge,-span),Vector2(edge,span),tint,2)
			draw_line(Vector2(x,-span),Vector2(x,span),dark,6)
			draw_circle(Vector2(x,0),4,tint)
		return
	draw_rect(Rect2(-span,-7,span*2,14),Color("05122666"))
	for side in [-1.0,1.0]:
		var x: float = side*span
		draw_rect(Rect2(x-6,-14,12,28),dark)
		draw_rect(Rect2(x-4,-11,8,18),Color("506987"))
		draw_rect(Rect2(x-4,-10,8,5),tint)
		if kind == Kind.MANUAL:
			draw_set_transform(Vector2(x,0),side*u*PI*0.49)
			draw_rect(Rect2(minf(0,-x),-5,span,10),dark)
			draw_line(Vector2.ZERO,Vector2(-x,0),tint,4)
			draw_set_transform(Vector2.ZERO)
		elif kind == Kind.ICE:
			for n in 6:
				var a := Vector2(x*n/6.0,-9)
				var b := Vector2(x*(n+1)/6.0,-9)
				var c := a+Vector2(x/12,18)
				var shift := Vector2(side*12,(-1 if n%2 else 1)*22)*u
				draw_colored_polygon(PackedVector2Array([a+shift,b+shift,c+shift]),Color(tint,1-u))
				draw_colored_polygon(PackedVector2Array([a+shift,c+shift,a+Vector2(0,18)+shift]),Color("46bffe",1-u))
		elif u < 1:
			var panel := Rect2(minf(x,x*u),-8,span*(1-u),16)
			draw_rect(panel,Color("6dd9fb77") if kind==Kind.GLASS else Color("324158"))
			draw_rect(panel,tint,false,1.5)
			if kind==Kind.GLASS:
				draw_line(panel.get_center()+Vector2(-4,6),panel.get_center()+Vector2(4,-6),Color.WHITE,2)
			else:
				draw_line(panel.get_center(),Vector2(x*u,0),tint,3)
	if kind==Kind.MANUAL and opened==0:
		draw_circle(Vector2.ZERO,15,dark)
		draw_circle(Vector2.ZERO,11,tint)
		draw_string(ThemeDB.fallback_font,Vector2(-14,4),"TAP",HORIZONTAL_ALIGNMENT_CENTER,28,11,dark)
