extends RefCounted
## One cached, lit turbulence texture. Only transforms change during play.
static var cloud: Texture2D

static func prepare() -> void:
	if cloud != null: return
	var noise := FastNoiseLite.new()
	noise.seed = 341
	noise.frequency = 0.039
	noise.fractal_octaves = 5
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	var image := Image.create(96,96,false,Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var distance := Vector2(x-47.5,y-47.5).length() / 47.5
			var n := noise.get_noise_2d(x,y)
			var density := (1.0 - smoothstep(0.16, 0.98, distance - n * 0.32)) * (0.76 + n * 0.36)
			var light := clampf(0.7 + (n - noise.get_noise_2d(x-3,y-4)) * 0.48 + (96-x-y)*0.002, 0.29, 1.0)
			image.set_pixel(x,y,Color(light,light,light,density * (1.0 - smoothstep(0.84,1.0,distance))))
	cloud = ImageTexture.create_from_image(image)

static func puff(canvas: Node2D, p: Vector2, size: float, angle: float, tint: Color) -> void:
	if tint.a <= 0.001: return
	prepare()
	canvas.draw_set_transform(p,angle)
	canvas.draw_texture_rect(cloud,Rect2(-Vector2.ONE * size,Vector2.ONE * size * 2.0),false,tint)
	canvas.draw_set_transform(Vector2.ZERO)
