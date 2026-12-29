extends SceneTree
## Run before the long gameplay suites. Check the same imported layers as the rig test.
const Choice := preload("res://scripts/game/ten_character_selection.gd")

func _init() -> void:
	var failed := false
	var layers := {"res://assets/ui/peak_burst.png": true}
	for body in ["frost", "prism", "oni", "skipper"]:
		layers["res://assets/characters/hands38/%s.png" % body] = true
	for id in Choice.SCOUTS:
		layers[Choice.portrait_path(id)] = true
	for id in Choice.SUPERIOR_LOOKS:
		var folder := "res://assets/characters/superior-rig-v13/%s/" % Choice.limb_set(id)
		for path in [Choice.portrait_path(id), folder + "knife.png", folder + "free.png"]:
			layers[path] = true
	for path in layers:
		var texture := load(path) as Texture2D
		var count := detached_alpha_pixels(texture) if texture != null else -1
		if count != 0:
			printerr("FAIL: ", path, " unreadable" if count < 0 else " has %d detached alpha pixels" % count)
			failed = true
	print("SPRITE INTEGRITY: ", layers.size(), " unique layers checked")
	quit(1 if failed else 0)

static func detached_alpha_pixels(texture: Texture2D) -> int:
	# Inspect EACH independently moving layer, not just their composite. A
	# hidden orphan on the static torso becomes a floating hand as limbs move.
	var image := texture.get_image()
	if image == null: return -1
	if image.is_compressed(): image.decompress()
	var w := image.get_width(); var h := image.get_height()
	var seen := PackedByteArray(); seen.resize(w*h)
	var total := 0; var largest := 0
	for y in range(h):
		for x in range(w):
			if image.get_pixel(x,y).a > 0.0:
				seen[y*w+x] = 1; total += 1
	for index in range(w*h):
		if seen[index] != 1: continue
		var queue := PackedInt32Array([index]); seen[index] = 2; var cursor := 0
		while cursor < queue.size():
			var current := queue[cursor]; cursor += 1
			var x := int(current % w); var y := int(current / w)
			for dy in range(-1,2):
				for dx in range(-1,2):
					var nx := x+dx; var ny := y+dy
					if nx < 0 or ny < 0 or nx >= w or ny >= h: continue
					var next := ny*w+nx
					if seen[next] == 1: seen[next] = 2; queue.append(next)
		largest = maxi(largest,queue.size())
	return total-largest
