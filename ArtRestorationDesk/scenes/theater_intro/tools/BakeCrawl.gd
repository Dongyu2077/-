extends SceneTree

const CELL := 104
const STEPS := 12
const COLUMNS := 4
const DESTINATION := "res://scenes/theater_intro/assets/"


func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.is_empty():
		printerr("Provide the four-view sprite sheet as a user argument.")
		quit(2)
		return
	var sheet := Image.load_from_file(arguments[0])
	if not sheet or sheet.is_empty():
		quit(3)
		return
	sheet.convert(Image.FORMAT_RGBA8)
	var size := sheet.get_size()
	var half := size / 2
	var views: Array[Image] = []
	for quadrant in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
		var view := sheet.get_region(Rect2i(quadrant * half, half))
		remove_matte(view)
		var art := view.get_region(view.get_used_rect())
		art.resize(roundi(76.0 * art.get_width() / art.get_height()), 76, Image.INTERPOLATE_LANCZOS)
		views.append(art)
	for clip in ["emerge", "climb", "jump", "peek"]:
		var atlas := Image.create(CELL * COLUMNS, CELL * (STEPS / COLUMNS), false, Image.FORMAT_RGBA8)
		for step in range(STEPS):
			var pose := frame(clip, step, views)
			var cell := Vector2i(step % COLUMNS, step / COLUMNS) * CELL
			atlas.blit_rect(pose, Rect2i(0, 0, CELL, CELL), cell)
		var error := atlas.save_png(DESTINATION + "zhao_" + clip + ".png")
		if error != OK:
			quit(error)
			return
		print(clip, ": ", STEPS, " frames baked")
	quit()


func remove_matte(image: Image) -> void:
	var width := image.get_width()
	var height := image.get_height()
	var marked := PackedByteArray()
	marked.resize(width * height)
	var queue := PackedInt32Array()
	for x in range(width):
		queue.append(x)
		queue.append(x + (height - 1) * width)
	for y in range(1, height - 1):
		queue.append(y * width)
		queue.append(y * width + width - 1)
	var cursor := 0
	while cursor < queue.size():
		var at := queue[cursor]
		cursor += 1
		if at < 0 or at >= marked.size() or marked[at]:
			continue
		marked[at] = 1
		var point := Vector2i(at % width, at / width)
		var color := image.get_pixelv(point)
		if color.a > 0.04 and maxf(color.r, maxf(color.g, color.b)) > 0.045:
			continue
		image.set_pixelv(point, Color.TRANSPARENT)
		if point.x > 0:
			queue.append(at - 1)
		if point.x < width - 1:
			queue.append(at + 1)
		queue.append(at - width)
		queue.append(at + width)


func frame(clip: String, step: int, views: Array[Image]) -> Image:
	var age := float(step) / (STEPS - 1)
	var art := views[2]
	var squash := 1.0
	var nod := Vector2i.ZERO
	var sleeve_offset := Vector2i.ZERO
	match clip:
		"peek":
			art = views[0]
			squash = 0.89 + 0.11 * smoothstep(0.1, 0.65, age)
			nod = Vector2i(roundi(sin(age * TAU) * 2), 0)
		"emerge":
			art = views[0] if step in [4, 5, 6, 7] else views[2]
			squash = 0.80 + 0.17 * smoothstep(0.1, 0.8, age)
			nod = Vector2i(roundi(4 * sin(age * PI)), roundi(-5 * sin(age * PI)))
			sleeve_offset = Vector2i(roundi(10 * sin(age * PI)), roundi(-12 * sin(age * PI)))
		"climb":
			art = views[3] if step in [5, 6, 7] else views[2]
			squash = 0.81 + 0.13 * cos(age * TAU)
			nod = Vector2i(2, roundi(-4 * sin(age * TAU)))
			sleeve_offset = Vector2i(roundi(4 * sin(age * TAU)), roundi(-7 * sin(age * TAU)))
		"jump":
			art = views[3]
			squash = 0.83 + sin(age * PI) * 0.26
			nod = Vector2i(roundi(-4 * sin(age * PI)), -2)
			sleeve_offset = Vector2i(roundi(-7 * sin(age * PI)), roundi(-5 * sin(age * PI)))
	var canvas := Image.create(CELL, CELL, false, Image.FORMAT_RGBA8)
	var body := art.get_region(Rect2i(0, 41, art.get_width(), 35))
	body.resize(roundi(body.get_width() * (1.13 - squash * 0.13)), roundi(body.get_height() * squash), Image.INTERPOLATE_NEAREST)
	var body_at := Vector2i((CELL - body.get_width()) / 2, 93 - body.get_height())
	canvas.blend_rect(body, Rect2i(Vector2i.ZERO, body.get_size()), body_at)
	var head := art.get_region(Rect2i(0, 0, art.get_width(), 45))
	var head_at := Vector2i((CELL - head.get_width()) / 2, body_at.y - 41) + nod
	canvas.blend_rect(head, Rect2i(Vector2i.ZERO, head.get_size()), head_at)
	if sleeve_offset.length() > 2:
		var sleeve_width := 13
		var source_x := (art.get_width() - sleeve_width) / 2 + (5 if sleeve_offset.x > 0 else -5)
		var sleeve := art.get_region(Rect2i(source_x, 55, sleeve_width, 12))
		if sleeve.get_used_rect().has_area():
			canvas.blend_rect(sleeve, Rect2i(Vector2i.ZERO, sleeve.get_size()),
				body_at + Vector2i(source_x, 12) + sleeve_offset)
	return canvas
