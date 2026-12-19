@tool
extends MeshInstance2D

const ART := Vector2(1672, 941)
const BOUNDS := Rect2(250, 35, 801, 679)
const GRID := Vector2i(60, 44)

var rest := PackedVector2Array([
	Vector2(1041, 537), Vector2(984, 524), Vector2(926, 499), Vector2(864, 475),
	Vector2(799, 467), Vector2(735, 491), Vector2(670, 537), Vector2(607, 589),
	Vector2(546, 615), Vector2(489, 608), Vector2(429, 576), Vector2(377, 530),
	Vector2(345, 470), Vector2(334, 411), Vector2(364, 350), Vector2(413, 295),
	Vector2(470, 251), Vector2(526, 211), Vector2(570, 165), Vector2(564, 108),
	Vector2(611, 97), Vector2(672, 131), Vector2(725, 161), Vector2(783, 196),
])
var points := PackedVector2Array()
var previous := PackedVector2Array()
var last_step := PackedVector2Array()
var rest_length := PackedFloat32Array()
var home_vertices := PackedVector2Array()
var vertices := PackedVector2Array()
var sections := PackedFloat32Array()
var blend_indices := PackedInt32Array()
var blend_weights := PackedFloat32Array()
var weights := PackedFloat32Array()
var interpolated := PackedVector2Array()
var noise := FastNoiseLite.new()


func build() -> void:
	points = rest.duplicate()
	previous = rest.duplicate()
	last_step = rest.duplicate()
	interpolated = rest.duplicate()
	noise.seed = 44893
	noise.frequency = 0.87
	for index in range(rest.size() - 1):
		rest_length.append(rest[index].distance_to(rest[index + 1]))
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for y in range(GRID.y + 1):
		for x in range(GRID.x + 1):
			var at := BOUNDS.position + BOUNDS.size * Vector2(x, y) / Vector2(GRID)
			home_vertices.append(at)
			uvs.append(at / ART)
			sections.append(section_at(at))
			cache_blend(at)
			weights.append(1.0 - smoothstep(815.0, 961.0, at.x))
	for y in range(GRID.y):
		for x in range(GRID.x):
			var a := x + y * (GRID.x + 1)
			var b := a + GRID.x + 1
			indices.append_array(PackedInt32Array([a, a + 1, b + 1, a, b + 1, b]))
	vertices = home_vertices.duplicate()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = home_vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var dynamic_mesh := ArrayMesh.new()
	dynamic_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
	mesh = dynamic_mesh


func section_at(at: Vector2) -> float:
	var best := INF
	var section := 0.0
	for i in range(rest.size() - 1):
		var segment := rest[i + 1] - rest[i]
		var t := clampf((at - rest[i]).dot(segment) / segment.length_squared(), 0.0, 1.0)
		var distance := at.distance_squared_to(rest[i] + segment * t)
		if distance < best:
			best = distance
			section = i + t
	return minf(section, rest.size() - 1.001)


func cache_blend(at: Vector2) -> void:
	var scores := PackedFloat32Array()
	var total := 0.0
	for i in range(rest.size()):
		var score := exp(-at.distance_squared_to(rest[i]) / 6900.0)
		scores.append(score)
		total += score
	for i in range(rest.size()):
		blend_indices.append(i)
		blend_weights.append(scores[i] / maxf(total, 0.00000001))


func step(dt: float, clock: float, wind: Vector2, speed: float, softness: float, gravity: float, damping: float, amplitude: float, constraint: float) -> void:
	last_step = points.duplicate()
	for i in range(1, points.size()):
		var s := float(i) / (points.size() - 1)
		var time := clock * speed
		var local_time := time - s * 1.83
		var tangent := (rest[mini(i + 1, rest.size() - 1)] - rest[i - 1]).normalized()
		var normal := tangent.orthogonal()
		var gust := noise.get_noise_2d(local_time * 0.41, 8.0)
		var phase := local_time * 2.02 + 0.52 * sin(local_time * 0.68)
		# Travel from the wrist to the hem. The phase eases through the
		# lifted pose and passes more quickly through the start of the lift.
		var lift := sin(phase + 0.29 * cos(phase))
		var curl := sin(phase * 1.64 - s * 0.89 + 1.8) * smoothstep(0.32, 0.97, s)
		var bias := pow(s, 0.93) * amplitude
		var wind_scale := clampf(wind.length() / 92.0, 0.0, 1.65)
		var envelope := 0.80 + 0.25 * gust
		var goal := rest[i] + normal * bias * (0.36 * sin(phase - 0.81) + 0.24 * curl) * wind_scale
		goal += wind.normalized() * bias * (0.12 + gust * 0.17) * wind_scale
		goal.y -= bias * (0.21 + 0.51 * lift * envelope) * wind_scale
		var inertia := (points[i] - previous[i]) * exp(-damping * dt)
		var spring := lerpf(49.0, 19.0, softness)
		var force := (goal - points[i]) * spring + Vector2(0.0, gravity * s)
		previous[i] = points[i]
		points[i] += inertia + force * dt * dt
	points[0] = rest[0]
	for iteration in range(6):
		for i in range(points.size() - 1):
			var delta := points[i + 1] - points[i]
			var error := delta * (1.0 - rest_length[i] / maxf(0.01, delta.length())) * constraint
			points[i + 1] -= error if i == 0 else error * 0.5
			if i > 0:
				points[i] += error * 0.5
		for i in range(1, points.size()):
			points[i] = rest[i] + (points[i] - rest[i]).limit_length(amplitude * float(i) / (points.size() - 1) * 1.24)


func render_pose(alpha: float, clock: float, amount: float) -> void:
	for i in range(points.size()):
		interpolated[i] = last_step[i].lerp(points[i], alpha)
	for index in range(vertices.size()):
		var home := home_vertices[index]
		var section := sections[index]
		var delta := Vector2.ZERO
		var offset := index * rest.size()
		for j in range(rest.size()):
			var i := blend_indices[offset + j]
			delta += (interpolated[i] - rest[i]) * blend_weights[offset + j]
		var flutter := sin(clock * 3.9 - section * 0.9 + home.y * 0.047)
		delta += Vector2(0.36, 1.0) * flutter * 2.3 * amount * section / (rest.size() - 1)
		var at := home + delta * weights[index]
		# Ease rising fabric into the clear space at the top without pinning
		# multiple vertices to a horizontal line.
		var room := home.y - 12.0
		var lift := home.y - at.y
		if lift > room * 0.45:
			var remaining := room * 0.55
			at.y = 12.0 + remaining * exp(-(lift - room * 0.45) / remaining)
		vertices[index] = Vector2(maxf(at.x, 218.0), at.y)
	(mesh as ArrayMesh).surface_update_vertex_region(0, 0, vertices.to_byte_array())
