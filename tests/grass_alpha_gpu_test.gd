extends SceneTree
## Optional display-backed regression for the visual prop/grass seam.
## Run with a real graphical display, not --headless:
## godot --audio-driver Dummy --path . --script tests/grass_alpha_gpu_test.gd
## It creates only in-memory fixtures and never reads or changes player saves.

class FakeLevel extends Node2D:
	const GRASS_TILE := 32.0
	var grass_groups: Array[Dictionary] = []
	var grass_rects: Array[Rect2] = []
	var crate_rects: Array[Rect2] = []

class SeamCanvas extends "res://scripts/game/world_backplate.gd":
	var sample: Texture2D
	func _prop_art_parts(index: int) -> Array[Dictionary]:
		return [{"rect":level.crate_rects[index], "texture":sample}]
	func _draw() -> void:
		# Bright magenta makes any floor gap easy to detect in a captured pixel.
		draw_rect(Rect2(0,0,720,720),Color(1,0,1))
		for group: Dictionary in level.grass_groups:
			draw_rect(group.bounds,Color("74a317"))
		_draw_source_grass()
		for prop: Rect2 in level.crate_rects:
			draw_texture_rect(sample,prop,false)

var checks := 0
var failures := 0
func _init() -> void: call_deferred("_run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", message)
func is_magenta(color: Color) -> bool:
	return color.r > 0.8 and color.b > 0.8 and color.g < 0.2

func _scenario(texture: Texture2D, overlap: bool) -> void:
	var fixture := FakeLevel.new()
	fixture.crate_rects.assign([Rect2(160,40,160,160),Rect2(400,40,160,160),Rect2(40,400,160,160),Rect2(400,400,160,160)])
	var patches: Array[Rect2] = []
	if overlap:
		patches.assign([Rect2(40,40,136,160),Rect2(544,40,136,160),Rect2(40,264,160,152),Rect2(400,544,160,136)])
	else:
		patches.assign([Rect2(40,40,120,160),Rect2(560,40,120,160),Rect2(40,280,160,120),Rect2(400,560,160,120)])
	for patch: Rect2 in patches: fixture.grass_groups.append({"bounds":patch})
	var stage := SeamCanvas.new()
	stage.level = fixture; stage.sample = texture
	stage.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	root.add_child(stage)
	await process_frame; await process_frame; await RenderingServer.frame_post_draw
	var rendered := root.get_texture().get_image()
	var first_depth := 16 if overlap else 0
	for depth in range(first_depth,44):
		for point: Vector2i in [Vector2i(160+depth,120),Vector2i(559-depth,120),Vector2i(120,400+depth),Vector2i(480,559-depth)]:
			check(not is_magenta(rendered.get_pixelv(point)), "%s seam has a bare pixel at %s" % ["overlap" if overlap else "flush",point])
	check(is_magenta(rendered.get_pixel(180,45)), "an entirely transparent ray does not grow unrelated grass")
	stage.queue_free(); await process_frame; fixture.free()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("FAIL: grass_alpha_gpu_test needs a display-backed renderer; do not use --headless.")
		quit(1); return
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(720,720)
	var image := Image.create(128,128,false,Image.FORMAT_RGBA8)
	image.fill(Color(0,0,0,0))
	for y in range(36,92):
		for x in range(36,92): image.set_pixel(x,y,Color(0.35,0.37,0.39,1))
	var texture := ImageTexture.create_from_image(image)
	await _scenario(texture,false)
	await _scenario(texture,true)
	print("GRASS ALPHA GPU SEAMS: ",checks," checks, ",failures," failures; flush and partial overlaps on all four sides")
	quit(1 if failures else 0)
