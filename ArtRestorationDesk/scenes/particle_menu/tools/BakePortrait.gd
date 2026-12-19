extends SceneTree

const DIRECTORY := "res://scenes/particle_menu/"
const CloudData := preload("../ParticleCloudData.gd")
const SAMPLE_LIMIT := 96000
const RECORD := 12


func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	var source := arguments[0] if not arguments.is_empty() else DIRECTORY + "assets/zhao_yanrong.png"
	var image := Image.load_from_file(source)
	if image == null or image.is_empty():
		printerr("Cannot read portrait: ", source)
		quit(1)
		return
	image.convert(Image.FORMAT_RGB8)
	image.resize(roundi(780.0 * image.get_width() / image.get_height()), 780, Image.INTERPOLATE_LANCZOS)
	var width := image.get_width()
	var height := image.get_height()
	var rgb := image.get_data()
	var background := connected_background(rgb, width, height)
	var candidates: Array[Vector2] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3264313
	for index in range(width * height):
		if background[index]:
			continue
		var uv := Vector2(float(index % width) / (width - 1), float(floori(float(index) / width)) / (height - 1))
		var importance := 1.0 + 1.28 * head_mask(uv) + 0.92 * face_mask(uv)
		if is_edge(background, width, height, index):
			importance *= 0.78
		candidates.append(Vector2(-log(maxf(rng.randf(), 0.000001)) / importance, index))
	candidates.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var count := mini(SAMPLE_LIMIT, candidates.size())
	var samples := PackedByteArray()
	samples.resize(count * RECORD)
	for slot in range(count):
		var index := int(candidates[slot].y)
		var x := index % width
		var y := floori(float(index) / width)
		var uv := Vector2(float(x) / (width - 1), float(y) / (height - 1))
		var color := image.get_pixel(x, y)
		var face := face_mask(uv)
		var head := head_mask(uv)
		var sleeve := sleeve_mask(uv, color)
		var edge := is_edge(background, width, height, index)
		var depth := -0.32 + 0.59 * head + 0.33 * face + 0.64 * sleeve
		depth += 0.12 * sin(uv.x * 10.0 + uv.y * 7.0) * (1.0 - face)
		depth += rng.randf_range(-0.095, 0.095) * (1.0 - face * 0.77)
		var offset := slot * RECORD
		samples.encode_u16(offset, roundi(uv.x * 65535))
		samples.encode_u16(offset + 2, roundi(uv.y * 65535))
		samples.encode_s16(offset + 4, roundi(clampf(depth, -1.0, 1.0) * 32767))
		samples[offset + 6] = rgb[index * 3]
		samples[offset + 7] = rgb[index * 3 + 1]
		samples[offset + 8] = rgb[index * 3 + 2]
		samples[offset + 9] = roundi(sleeve * 255.0)
		samples[offset + 10] = 255 if edge else roundi(head * 70.0)
		samples[offset + 11] = rng.randi_range(0, 255)
	var data := CloudData.new()
	data.image_size = image.get_size()
	data.samples = samples
	var destination := DIRECTORY + "cache/zhao_yanrong_samples.res"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(destination.get_base_dir()))
	var result := ResourceSaver.save(data, destination, ResourceSaver.FLAG_COMPRESS)
	print("Portrait cache: %d accepted pixels, %d sampled points, %s" % [candidates.size(), count, error_string(result)])
	quit(0 if result == OK else 2)


func connected_background(rgb: PackedByteArray, width: int, height: int) -> PackedByteArray:
	var mask := PackedByteArray()
	mask.resize(width * height)
	var queue := PackedInt32Array()
	for x in range(width):
		enqueue_background(rgb, mask, queue, width, height, x)
		enqueue_background(rgb, mask, queue, width, height, x + (height - 1) * width)
	for y in range(1, height - 1):
		enqueue_background(rgb, mask, queue, width, height, y * width)
		enqueue_background(rgb, mask, queue, width, height, y * width + width - 1)
	var cursor := 0
	while cursor < queue.size():
		var index := queue[cursor]
		cursor += 1
		var x := index % width
		if x > 0:
			enqueue_background(rgb, mask, queue, width, height, index - 1)
		if x < width - 1:
			enqueue_background(rgb, mask, queue, width, height, index + 1)
		if index >= width:
			enqueue_background(rgb, mask, queue, width, height, index - width)
		if index < width * (height - 1):
			enqueue_background(rgb, mask, queue, width, height, index + width)
	return mask


func enqueue_background(rgb: PackedByteArray, mask: PackedByteArray, queue: PackedInt32Array, width: int, height: int, index: int) -> void:
	if mask[index]:
		return
	var offset := index * 3
	var peak := maxi(rgb[offset], maxi(rgb[offset + 1], rgb[offset + 2]))
	if peak > 21:
		return
	# Guard the dark, low-contrast garment and hair interiors during the border flood.
	var uv := Vector2(float(index % width) / (width - 1), float(floori(float(index) / width)) / (height - 1))
	if Geometry2D.is_point_in_polygon(uv, garment_interior) or head_mask(uv) > 0.69:
		return
	mask[index] = 1
	queue.append(index)


var garment_interior := PackedVector2Array([
	Vector2(0.19, 0.59), Vector2(0.24, 0.46), Vector2(0.37, 0.44),
	Vector2(0.49, 0.42), Vector2(0.67, 0.44), Vector2(0.79, 0.55),
	Vector2(0.88, 0.67), Vector2(0.92, 0.78), Vector2(0.965, 0.96),
	Vector2(0.96, 1.0), Vector2(0.03, 1.0), Vector2(0.025, 0.79),
	Vector2(0.15, 0.70),
])


func ellipse(uv: Vector2, center: Vector2, radii: Vector2) -> float:
	return 1.0 - smoothstep(0.52, 1.12, ((uv - center) / radii).length())


func head_mask(uv: Vector2) -> float:
	return ellipse(uv, Vector2(0.554, 0.183), Vector2(0.207, 0.190))


func face_mask(uv: Vector2) -> float:
	return ellipse(uv, Vector2(0.523, 0.268), Vector2(0.134, 0.087))


func sleeve_mask(uv: Vector2, color: Color) -> float:
	var flow := Geometry2D.is_point_in_polygon(uv, sleeve_region)
	var chroma := maxf(color.r, maxf(color.g, color.b)) - minf(color.r, minf(color.g, color.b))
	return smoothstep(0.23, 0.56, color.get_luminance()) * (1.0 - smoothstep(0.08, 0.22, chroma)) if flow else 0.0


var sleeve_region := PackedVector2Array([
	Vector2(0.0, 0.72), Vector2(0.28, 0.66), Vector2(0.47, 0.37), Vector2(0.77, 0.28),
	Vector2(0.754, 0.42), Vector2(0.67, 0.64), Vector2(0.62, 0.79),
	Vector2(0.53, 0.86), Vector2(0.43, 1.0), Vector2(0.0, 1.0),
])


func is_edge(mask: PackedByteArray, width: int, height: int, index: int) -> bool:
	var x := index % width
	var y := floori(float(index) / width)
	if x <= 2 or x >= width - 3 or y <= 2 or y >= height - 3:
		return false
	return mask[index - 3] or mask[index + 3] or mask[index - width * 3] or mask[index + width * 3]
