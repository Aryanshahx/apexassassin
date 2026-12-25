extends SceneTree
## Static synthetic rendering fixture only. No gameplay scene is instantiated.
const Layer = preload("res://scripts/game/blood_decals.gd")
class Floor extends Node2D:
 func _draw() -> void:
  draw_rect(Rect2(-50,-50,420,420),Color("4c7355"))
  draw_rect(Rect2(20,30,110,90),Color("758d91"))
  draw_line(Vector2(0,170),Vector2(300,170),Color("dbca79"),4.0)
class Cover extends Node2D:
 func _draw() -> void:
  draw_rect(Rect2(90,80,100,48),Color(0.3,0.2,0.6,0.85))
  draw_rect(Rect2(180,120,40,100),Color(0.8,0.65,0.2,1))
class Fixture extends Node2D:
 const BLOOD_DECAL_SIZE := 132.0
 const BLOOD_TEX := preload("res://assets/fx/blood_splatter_game.png")
 const BLOOD_FOOTPRINT_TEX := preload("res://assets/fx/blood_footprint.png")
 var retained := false
 var blood_splats: Array[Dictionary] = []
 var blood_footprints: Array[Dictionary] = []
 func setup(use_retained: bool) -> void:
  retained = use_retained
  blood_splats=[{"pos":Vector2(125,115),"size":132.0},{"pos":Vector2(195,170),"size":74.0}]
  blood_footprints=[{"pos":Vector2(80,70),"angle":0.6,"left":true,"opacity":0.82},{"pos":Vector2(160,154),"angle":-0.9,"left":false,"opacity":0.38},{"pos":Vector2(220,210),"angle":1.8,"left":true,"opacity":0.65}]
  var floor := Floor.new();floor.show_behind_parent=true;add_child(floor)
  if retained:
   var layer=Layer.new();layer.setup(self);add_child(layer)
  add_child(Cover.new())
  queue_redraw()
 func _draw() -> void:
  if not retained:
   for splat in blood_splats:
    var side := float(splat.get("size", BLOOD_DECAL_SIZE))
    draw_texture_rect(BLOOD_TEX, Rect2(Vector2(splat.pos) - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)
   for print_data in blood_footprints:
    var mirror := -1.0 if bool(print_data.left) else 1.0
    draw_set_transform(Vector2(print_data.pos), float(print_data.angle), Vector2(mirror, 1.0))
    draw_texture_rect(BLOOD_FOOTPRINT_TEX, Rect2(Vector2(-7.0, -13.0), Vector2(14.0, 26.0)), false, Color(1, 1, 1, float(print_data.opacity)))
   draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
  draw_line(Vector2(0,100),Vector2(260,180),Color(1,0.8,0.2,0.8),7)
  draw_circle(Vector2(170,105),35,Color(1,1,0.4,0.3))
func _init() -> void: call_deferred("run")
func make_view(retained: bool, pos: Vector2, scale_factor: float, rotation: float) -> SubViewport:
 var view := SubViewport.new();view.size=Vector2i(320,320);view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(view)
 var bg:=ColorRect.new();bg.color=Color("172332");bg.size=Vector2(320,320);view.add_child(bg)
 var fixture:=Fixture.new();view.add_child(fixture);fixture.position=pos;fixture.scale=Vector2.ONE*scale_factor;fixture.rotation=rotation;fixture.setup(retained)
 return view
func run() -> void:
 var pairs:=[]
 for spec in [[Vector2(12,15),1.0,0.0],[Vector2(45,10),0.7,0.15],[Vector2(140,25),0.9,0.55],[Vector2(-30,5),1.4,-0.10]]:
  pairs.append([make_view(false,spec[0],spec[1],spec[2]),make_view(true,spec[0],spec[1],spec[2])])
 for i in range(6): await process_frame
 await RenderingServer.frame_post_draw
 var mismatch:=0
 for i in range(pairs.size()):
  var a: Image = pairs[i][0].get_texture().get_image()
  var b: Image = pairs[i][1].get_texture().get_image()
  var ad := a.get_data();var bd := b.get_data(); var different:=0
  for j in range(ad.size()):
   if ad[j]!=bd[j]: different+=1
  print("STATIC DECAL PIXELS case=",i," bytes=",ad.size()," different=",different)
  mismatch+=different
 if mismatch: printerr("STATIC DECAL RENDER MISMATCH: ",mismatch)
 else: print("STATIC DECAL RENDER: pixel-identical in four transforms")
 quit(1 if mismatch else 0)
