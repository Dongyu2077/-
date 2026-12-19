extends Node3D

const FACADE_SHADER := preload("res://theater_city.gdshader")
const WEATHER_SHADER := preload("res://theater_weather.gdshader")
const CYBER_KIT := preload("res://city_assets/cybercity_kit.glb")
const CCTV_LANDMARK := preload("res://CctvLandmark.tscn")
const SKYLINE_MODELS: Array[PackedScene] = [
	preload("res://city_assets/b_large.glb"),
	preload("res://city_assets/b_medium.glb"),
	preload("res://city_assets/b_small.glb"),
]
const STREET_TOWERS := [
	"T19_Tyrell", "T04_Spine", "T22_Halo", "T13_Kowloon", "T08_Diagrid",
	"T24_Sail", "T21_Exo", "T18_Pagoda", "T16_Deco", "T25_Portal",
]
const PALETTE := [Color("#42d4ef"), Color("#d55aab"), Color("#7b89ff")]
const CITY_GRADE := -15.7
var beacons: Array[StandardMaterial3D] = []
var traffic: Array[Node3D] = []
var elapsed := 0.0


func _ready() -> void:
	var skyline: Array[Vector4] = [
		Vector4(-18.0, -34, 5.0, 26), Vector4(-12.6, -34, 4.8, 33),
		Vector4(-6.2, -34, 5.6, 27), Vector4(0.0, -35, 5.1, 23),
		Vector4(5.9, -34, 5.0, 29), Vector4(11.1, -34, 4.1, 24),
		Vector4(16.3, -34, 4.9, 34), Vector4(27.0, -34, 5.8, 28),
	]
	var street: Array[Vector4] = [
		Vector4(-21.3, -24, 6.3, 29.8), Vector4(-17.8, -29, 4.9, 23.5),
		Vector4(-9.3, -24, 4.5, 26.8), Vector4(9.9, -25, 4.1, 24.2),
		Vector4(14.0, -29, 5.1, 31.4), Vector4(25.8, -27, 4.1, 29.3),
		Vector4(-17.0, -14, 5.1, 24.7), Vector4(-13.9, -28, 2.9, 21.2),
		Vector4(17.9, -31, 3.2, 23.0), Vector4(23.8, -15, 4.9, 25.7),
	]
	var far_meshes: Array[Mesh] = []
	for asset in SKYLINE_MODELS:
		var source := asset.instantiate()
		var model := source.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		far_meshes.append(model.mesh)
		source.free()
	for index in range(skyline.size()):
		build_tower(skyline[index], index, far_meshes[index % far_meshes.size()], true)
	var kit := CYBER_KIT.instantiate()
	for index in range(street.size()):
		var model := kit.get_node(STREET_TOWERS[index]) as MeshInstance3D
		build_tower(street[index], index, model.mesh, false)
	kit.free()
	var landmark := CCTV_LANDMARK.instantiate() as Node3D
	landmark.position = Vector3(20.4, CITY_GRADE, -28.2)
	landmark.scale = Vector3(0.35, 0.52, 0.35)
	landmark.rotation_degrees.y = -10.0
	add_child(landmark)
	build_landmark_block(landmark.position)
	var mist := optical_layer(Vector2(62, 34), Color(0.49, 0.58, 0.97, 0.85), true)
	mist.position = Vector3(0, 2, -4)
	add_child(mist)
	for index in range(8):
		build_vehicle(index)


func _process(delta: float) -> void:
	elapsed += delta
	for index in range(beacons.size()):
		beacons[index].emission_energy_multiplier = 0.45 + 0.95 * pow(0.5 + 0.5 * sin(elapsed * 2.0 + index * 1.83), 3)
	for index in range(traffic.size()):
		var direction := 1.0 if index % 2 == 0 else -1.0
		traffic[index].position.x = (fposmod(elapsed * (2.3 + index * 0.22) + index * 11.4, 62.0) - 31.0) * direction


func build_tower(spec: Vector4, index: int, mesh: Mesh, far: bool) -> void:
	var tower := Node3D.new()
	tower.name = ("Quaternius_" if far else "CyberCity_") + str(index)
	tower.position = Vector3(spec.x, CITY_GRADE, spec.y)
	tower.rotation.y = deg_to_rad(float((index * 13 % 24) - 12))
	add_child(tower)
	var width := spec.z
	var height := spec.w
	var depth := width * (0.64 + (index % 4) * 0.10)
	var accent: Color = PALETTE[(index + int(far)) % PALETTE.size()]
	var intensity := 0.34 if far else 0.70
	var bounds := mesh.get_aabb()
	var model := MeshInstance3D.new()
	model.mesh = mesh
	model.scale = Vector3(width, height, depth) / bounds.size
	model.position = -Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * model.scale
	tower.add_child(model)
	var facade := ShaderMaterial.new()
	facade.shader = FACADE_SHADER
	facade.set_shader_parameter("accent", accent)
	facade.set_shader_parameter("intensity", intensity)
	facade.set_shader_parameter("model_scale", model.scale)
	facade.set_shader_parameter("tower_seed", float(index) * 2.17 + spec.y)
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color("#2b2a42")
	trim.roughness = 0.38
	trim.metallic = 0.46
	var pulse := neon_material(accent, intensity)
	if not far:
		beacons.append(pulse)
	for slot in range(mesh.get_surface_count()):
		var original := mesh.surface_get_material(slot) as StandardMaterial3D
		var material_name := original.resource_name
		if material_name in ["CC_Glass", "MI_Glass"]:
			model.set_surface_override_material(slot, facade)
		elif material_name in ["CC_Neon", "CC_Light"]:
			model.set_surface_override_material(slot, pulse)
		elif far:
			var night := original.duplicate() as StandardMaterial3D
			night.albedo_color = original.albedo_color * Color("#656a99")
			night.emission_enabled = false
			model.set_surface_override_material(slot, night)
		else:
			model.set_surface_override_material(slot, trim)
	if not far and index in [1, 4]:
		var signs := {1: "夜航", 4: "数据港"}
		var sign_at := Vector3(-width * 0.22, height * 0.72, depth * 0.60)
		var sign_color := Color("#57e8ff")
		make_sign(tower, sign_at, signs[index], sign_color, neon_material(sign_color, 1.55), trim)


func make_sign(tower: Node3D, at: Vector3, caption: String, accent: Color, light: Material, trim: Material) -> void:
	var dimensions := Vector2(2.24, 0.94)
	block(tower, Vector3(dimensions.x + 0.10, dimensions.y + 0.10, 0.18), at, trim)
	for side in [-1.0, 1.0]:
		block(tower, Vector3(dimensions.x, 0.036, 0.036), at + Vector3(0, side * dimensions.y * 0.5, 0.103), light)
		block(tower, Vector3(0.03, dimensions.y, 0.035), at + Vector3(side * dimensions.x * 0.5, 0, 0.103), light)
	var bloom := optical_layer(dimensions * 2.7, Color(accent, 0.72))
	bloom.position = at + Vector3(0, 0, 0.13)
	tower.add_child(bloom)
	var text := Label3D.new()
	var face := SystemFont.new()
	face.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC"])
	text.font = face
	text.font_size = 64
	text.outline_size = 0
	text.pixel_size = 0.0087
	text.modulate = Color(0.72, 0.86, 1.0).lerp(accent, 0.48)
	text.text = caption
	text.position = at + Vector3(0, 0, 0.118)
	tower.add_child(text)


func build_landmark_block(at: Vector3) -> void:
	var pavement := StandardMaterial3D.new()
	pavement.albedo_color = Color("#323950")
	pavement.roughness = 0.78
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color("#171e30")
	asphalt.roughness = 0.95
	var lane := neon_material(Color("#d69364"), 0.27)
	var curb := neon_material(Color("#5e9db4"), 0.21)
	var ground := Node3D.new()
	ground.name = "CctvStreetBlock"
	ground.position = at
	add_child(ground)
	block(ground, Vector3(22.0, 0.5, 20.0), Vector3(0, -0.29, 0), asphalt)
	block(ground, Vector3(10.8, 0.21, 5.9), Vector3(0, -0.115, 0.1), pavement)
	block(ground, Vector3(10.7, 0.035, 0.043), Vector3(0, 0.0, 3.04), curb)
	block(ground, Vector3(20.0, 0.027, 0.065), Vector3(0, -0.022, 5.75), curb)
	for index in range(18):
		var x := -10.2 + index * 1.18
		block(ground, Vector3(0.6, 0.027, 0.049), Vector3(x, -0.023, 4.75), lane)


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
