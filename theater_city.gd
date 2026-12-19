extends Node3D

const WEATHER_SHADER := preload("res://theater_weather.gdshader")

var traffic: Array[Node3D] = []
var elapsed := 0.0

func _ready() -> void:
	var walls := SurfaceTool.new()
	walls.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string("res://skyline.json"))
	for row in rows:
		var outline: Array = row[1]
		var height: float = row[0]
		var seed_value := fposmod(float(outline[0]) * 0.618034, 1.0)
		var roof := PackedVector2Array()
		for i in range(0, outline.size(), 2):
			var j := (i + 2) % outline.size()
			var a := Vector3(outline[i], height - 105.0, outline[i+1])
			var b := Vector3(outline[j], height - 105.0, outline[j+1])
			var width := a.distance_to(b)
			roof.append(Vector2(a.x, a.z))
			for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				walls.set_uv(uv * Vector2(width, height))
				walls.set_uv2(Vector2(seed_value, width))
				walls.add_vertex(a.lerp(b, uv.x) + Vector3.DOWN * uv.y * height)
		for index in Geometry2D.triangulate_polygon(roof):
			walls.set_uv(Vector2.ZERO)
			walls.set_uv2(Vector2(seed_value, -1))
			walls.add_vertex(Vector3(roof[index].x, height - 105.0, roof[index].y))
	var city := MeshInstance3D.new()
	city.position.z = -85
	city.mesh = walls.commit()
	var facade := ShaderMaterial.new()
	facade.shader = preload("res://theater_city.gdshader")
	city.material_override = facade
	add_child(city)
	var road := StandardMaterial3D.new()
	road.albedo_color = Color("#28233f")
	block(self, Vector3(1600, 0.2, 1300), Vector3(0,-105.1,-550), road)
	var mist := optical_layer(Vector2(62, 34), Color(0.49, 0.58, 0.97, 0.85), true)
	mist.position = Vector3(0, 2, -4)
	add_child(mist)
	for index in range(8):
		build_vehicle(index)


func _process(delta: float) -> void:
	elapsed += delta
	for index in range(traffic.size()):
		var direction := 1.0 if index % 2 == 0 else -1.0
		traffic[index].position.x = (fposmod(elapsed * (2.3 + index * 0.22) + index * 11.4, 62.0) - 31.0) * direction


func build_vehicle(index: int) -> void:
	var vehicle := Node3D.new()
	vehicle.position = Vector3(index * 8.0 - 32.0, 3.6 + (index % 4) * 1.21, -8.5 - (index % 3) * 4.2)
	if index % 2 == 1:
		vehicle.rotation.y = PI
	add_child(vehicle)
	traffic.append(vehicle)
	var accent := Color("#52deff") if index % 2 == 0 else Color("#ff537d")
	var exterior := StandardMaterial3D.new()
	exterior.albedo_color = Color("#44455b")
	exterior.metallic = 0.72
	var light := neon_material(accent, 1.35)
	block(vehicle, Vector3(1.0, 0.19, 0.33), Vector3.ZERO, exterior)
	block(vehicle, Vector3(0.50, 0.13, 0.26), Vector3(0.11, 0.13, 0), exterior)
	block(vehicle, Vector3(0.13, 0.065, 0.055), Vector3(0.43, 0.02, 0.174), light)
	for trail in range(6):
		var fade := 1.0 - float(trail) / 6.0
		block(vehicle, Vector3(0.29, 0.022 * fade, 0.035), Vector3(-0.56 - trail * 0.28, 0.01, 0.15), neon_material(accent, fade * 0.93))


func optical_layer(dimensions: Vector2, tint: Color, rain := false) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = dimensions
	part.mesh = mesh
	var material := ShaderMaterial.new()
	material.shader = WEATHER_SHADER
	material.set_shader_parameter("tint", tint)
	material.set_shader_parameter("rain", rain)
	part.material_override = material
	return part


func neon_material(color: Color, intensity: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color.darkened(0.58)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = intensity
	return material


func block(parent: Node3D, dimensions: Vector3, at: Vector3, material: Material) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	part.mesh = mesh
	part.position = at
	part.material_override = material
	parent.add_child(part)
