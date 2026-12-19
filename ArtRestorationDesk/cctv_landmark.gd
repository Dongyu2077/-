@tool
extends Node3D

const FACADE := preload("res://cctv_landmark.gdshader")


func _ready() -> void:
	var glass := ShaderMaterial.new()
	glass.shader = FACADE
	var cyan := trim(Color("#52a9d4"), 0.52)
	var rose := trim(Color("#de668e"), 0.50)
	var alloy := trim(Color("#27354d"), 0.0)

	var west_base := floor_loop(Vector3(-15.7, 0, -0.9), Vector2(5.2, 4.7))
	var west_top := floor_loop(Vector3(-11.1, 20.30, 1.1), Vector2(5.0, 4.7))
	var east_base := floor_loop(Vector3(13.1, 0, 1.0), Vector2(5.4, 5.0))
	var east_top := floor_loop(Vector3(10.8, 19.65, -0.9), Vector2(5.1, 4.7))
	make_volume("西塔", west_base, west_top, glass)
	make_volume("东塔", east_base, east_top, glass)
	make_volume("裙楼", floor_loop(Vector3(0, 0.03, -0.5), Vector2(26.0, 4.2)),
		floor_loop(Vector3(0, 2.3, -0.5), Vector2(26.0, 4.2)), glass)

	# The overhang bends in depth at the crown, so the two halves catch the light differently.
	var left_end := cross_section(-13.66, 18.75, 23.40, 0.96, 5.15)
	var fold := cross_section(-1.65, 20.65, 25.40, 2.05, 5.65)
	var right_end := cross_section(13.4, 18.45, 22.9, -0.91, 5.1)
	make_volume("西侧悬挑", left_end, fold, glass, true, false)
	make_volume("东侧悬挑", fold, right_end, glass, false, true)
	for index in [1, 2]:
		bar(west_base[index], west_top[index], 0.055, cyan)
		bar(east_base[index], east_top[index], 0.055, rose if index == 1 else cyan)
	for index in [2, 3]:
		bar(left_end[index], fold[index], 0.061, cyan)
		bar(fold[index], right_end[index], 0.061, cyan)
	bar(left_end[2], left_end[3], 0.055, cyan)
	bar(right_end[2], right_end[3], 0.055, rose)
	bar(fold[2], fold[3], 0.041, alloy)
	bar(left_end[1], fold[1], 0.041, rose)
	bar(fold[1], right_end[1], 0.041, rose)


func floor_loop(center: Vector3, dimensions: Vector2) -> PackedVector3Array:
	var half := dimensions * 0.5
	return PackedVector3Array([
		center + Vector3(-half.x, 0, -half.y), center + Vector3(-half.x, 0, half.y),
		center + Vector3(half.x, 0, half.y), center + Vector3(half.x, 0, -half.y),
	])


func cross_section(x: float, low: float, high: float, z: float, span: float) -> PackedVector3Array:
	return PackedVector3Array([
		Vector3(x, low, z - span / 2), Vector3(x, low, z + span / 2),
		Vector3(x, high, z + span / 2), Vector3(x, high, z - span / 2),
	])


func make_volume(label: String, first: PackedVector3Array, last: PackedVector3Array, material: Material, start_cap := true, end_cap := true) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in range(4):
		var next := (index + 1) % 4
		face(surface, first[index], first[next], last[next], last[index])
	if start_cap:
		face(surface, first[3], first[2], first[1], first[0])
	if end_cap:
		face(surface, last[0], last[1], last[2], last[3])
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = surface.commit()
	part.material_override = material
	add_child(part)


func face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var horizontal := (b - a).normalized()
	var normal := horizontal.cross(d - a).normalized()
	var vertical := normal.cross(horizontal)
	for at: Vector3 in [a, c, b, a, d, c]:
		var offset := at - a
		surface.set_normal(normal)
		surface.set_uv(Vector2(offset.dot(horizontal), offset.dot(vertical)))
		surface.add_vertex(at)


func bar(start: Vector3, end: Vector3, width: float, material: Material) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, width, start.distance_to(end))
	part.mesh = mesh
	part.position = (start + end) * 0.5
	part.material_override = material
	part.quaternion = Quaternion(Vector3.FORWARD, (end - start).normalized())
	add_child(part)


func trim(color: Color, emission: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.38
	material.emission_enabled = emission > 0
	material.emission = color
	material.emission_energy_multiplier = emission
	return material
