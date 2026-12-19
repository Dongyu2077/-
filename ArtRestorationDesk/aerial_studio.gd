extends Node3D

const ICE := Color("#5eeeff")
const AMBER := Color("#ffae69")

var casing := hardware(Color("#414a57"), 0.52, 0.35)
var titanium := hardware(Color("#9aabb6"), 0.65, 0.27)
var black := finish(Color("#222b42"), 0.27, 0.48)
var teal := hardware(Color("#49707e"), 0.48, 0.33)
var composite := hardware(Color("#343d49"), 0.30, 0.40, 1.0)
var indicator := finish(ICE, 0, 0.30, 1.2)
var warning := finish(AMBER, 0, 0.38, 1.0)
var seat_light: OmniLight3D
var fault_gain := 1.0
var console_lamp: OmniLight3D
var elapsed := 0.0


func _ready() -> void:
	build_platform()
	build_console()
	seat_light = lamp(Vector3(-2.5, 1.11, 0.65), ICE, 1.1, 5.0)
	console_lamp = lamp(Vector3(1.5, 1.5, -1.72), AMBER, 1.85, 7.2)
	lamp(Vector3(3.05, 0.42, 1.10), Color("#fa4da6"), 1.38, 3.65)
	var overhead := SpotLight3D.new()
	overhead.position = Vector3(0.3, 3.0, 0.52)
	overhead.light_color = Color("#d2ebff")
	overhead.light_energy = 2.05
	overhead.spot_range = 5.4
	overhead.spot_angle = 44
	overhead.spot_attenuation = 0.76
	overhead.shadow_enabled = true
	add_child(overhead)
	overhead.look_at(to_global(Vector3(0.5, -0.4, -0.24)))


func _process(delta: float) -> void:
	elapsed += delta
	seat_light.light_energy = (1.12 + 0.09 * sin(elapsed * 1.8)) * fault_gain
	console_lamp.light_energy = 1.85 * fault_gain
	indicator.emission_energy_multiplier = 1.2 * fault_gain
	warning.emission_energy_multiplier = 1.2 * fault_gain


func start_fault_loop() -> void:
	var flicker := create_tween().set_loops()
	flicker.tween_property(self, "fault_gain", 0.12, 0.12)
	flicker.tween_property(self, "fault_gain", 0.92, 0.17)
	flicker.tween_interval(0.18)
	flicker.tween_property(self, "fault_gain", 0.24, 0.09)
	flicker.tween_interval(0.22)
	flicker.tween_property(self, "fault_gain", 1.0, 0.39)
	flicker.tween_interval(0.55)


func build_platform() -> void:
	block(self, Vector3(13.5, 0.26, 6.3), Vector3(0, -1.93, -0.25), casing)
	block(self, Vector3(13.15, 0.12, 6.1), Vector3(0, -1.75, -0.25), black)
	for column in range(13):
		var x := -6.0 + column
		block(self, Vector3(0.78, 0.035, 5.75), Vector3(x, -1.67, -0.22), casing)
		if column % 3 == 0:
			block(self, Vector3(0.48, 0.044, 0.09), Vector3(x, -1.65, -3.0), indicator)
	for side in [-1.0, 1.0]:
		block(self, Vector3(0.28, 0.16, 5.9), Vector3(side * 6.45, -1.57, -0.25), titanium)
		block(self, Vector3(0.03, 0.035, 5.8), Vector3(side * 6.36, -1.48, -0.25), indicator)
		for z in [-2.9, -1.0, 0.9]:
			block(self, Vector3(0.13, 1.10, 0.17), Vector3(side * 6.48, -0.97, z), casing)
		block(self, Vector3(0.11, 0.10, 3.91), Vector3(side * 6.48, -0.40, -1.0), casing)


func build_console() -> void:
	var desk := Node3D.new()
	desk.name = "Console"
	desk.position = Vector3(0.45, -0.48, -0.12)
	add_child(desk)
	block(desk, Vector3(7.0, 0.19, 1.80), Vector3.ZERO, casing)
	block(desk, Vector3(6.76, 0.065, 1.66), Vector3(0, 0.115, 0), composite)
	block(desk, Vector3(6.95, 0.071, 0.18), Vector3(0, 0.019, 0.89), titanium)
	block(desk, Vector3(6.56, 0.024, 0.023), Vector3(0, 0.057, 0.985), indicator)
	block(desk, Vector3(6.89, 0.092, 0.11), Vector3(0, -0.13, 0.87), black)
	var magenta := finish(Color("#f355aa"), 0, 0.32, 1.0)
	for side in [-1.0, 1.0]:
		var end_panel := block(desk, Vector3(0.84, 0.085, 1.65), Vector3(side * 2.96, 0.145, 0.04), teal)
		end_panel.rotation.y = side * 0.047
		for index in range(4):
			var p: float = side * (2.70 + index * 0.145)
			block(desk, Vector3(0.085, 0.023, 0.118), Vector3(p, 0.206, 0.646), magenta if index == 2 else indicator)
		block(desk, Vector3(0.025, 0.03, 1.46), Vector3(side * 3.40, 0.182, 0.00), magenta)
		for fastener in [-0.72, 0.70]:
			cylinder(desk, Vector3(side * 3.25, 0.216, fastener), 0.040, 0.024, titanium)
		block(desk, Vector3(0.024, 0.012, 1.43), Vector3(side * 2.43, 0.151, 0.02), titanium)
		for vent in range(8):
			var notch_x: float = side * (0.92 + vent * 0.14)
			block(desk, Vector3(0.091, 0.013, 0.087), Vector3(notch_x, 0.151, -0.62), black)
		for joint in [0.57, 2.35]:
			cylinder(desk, Vector3(side * joint, 0.154, 0.72), 0.028, 0.016, titanium)
	for side in [-1.0, 1.0]:
		var x: float = side * 2.81
		block(desk, Vector3(0.52, 0.97, 1.27), Vector3(x, -0.59, -0.06), casing)
		block(desk, Vector3(0.36, 0.55, 0.067), Vector3(x, -0.47, 0.596), titanium)
		for row in range(5):
			block(desk, Vector3(0.26, 0.030, 0.074), Vector3(x, -0.27 - row * 0.071, 0.635), black)
		block(desk, Vector3(0.63, 0.09, 1.44), Vector3(x, -1.091, -0.06), black)

	monitor(desk, Vector3(-2.06, 0.49, -0.53), Vector2(1.37, 0.64), 0.27, "修复信号", ICE)
	monitor(desk, Vector3(2.08, 0.49, -0.56), Vector2(1.53, 0.63), -0.22, "剧院回传", AMBER)
	var keyboard := Node3D.new()
	keyboard.position = Vector3(0.71, 0.18, 0.38)
	keyboard.rotation.x = -0.07
	desk.add_child(keyboard)
	block(keyboard, Vector3(1.48, 0.06, 0.38), Vector3.ZERO, titanium)
	for row in range(4):
		for column in range(16):
			var key := indicator if row == 0 and column % 5 == 0 else black
			block(keyboard, Vector3(0.071, 0.028, 0.062), Vector3(-0.665 + column * 0.087, 0.048, -0.121 + row * 0.082), key)
	for index in range(3):
		var x := 2.49 + index * 0.25
		cylinder(desk, Vector3(x, 0.184, 0.45), 0.095, 0.059, titanium)
		cylinder(desk, Vector3(x, 0.222, 0.45), 0.070, 0.024, warning if index == 0 else black)
	var archive := block(desk, Vector3(0.62, 0.09, 0.55), Vector3(-0.47, 0.21, 0.13), teal)
	archive.rotation.y = -0.17
	block(archive, Vector3(0.48, 0.014, 0.36), Vector3(0, 0.051, 0), titanium)
	block(archive, Vector3(0.41, 0.015, 0.27), Vector3(0, 0.059, -0.01), black)
	block(archive, Vector3(0.28, 0.019, 0.025), Vector3(0, 0.069, 0.035), indicator)
	var readout := block(desk, Vector3(1.07, 0.043, 0.29), Vector3(-1.39, 0.165, 0.48), titanium)
	block(readout, Vector3(0.98, 0.014, 0.225), Vector3(0, 0.027, 0), black)
	for index in range(15):
		var length := 0.03 + float(index * 7 % 8) * 0.018
		block(readout, Vector3(0.028, 0.01, length),
			Vector3(-0.44 + index * 0.06, 0.039, 0.076 - length / 2.0), indicator if index % 4 != 0 else warning)


func monitor(parent: Node3D, at: Vector3, dimensions: Vector2, turn: float, caption: String, accent: Color) -> void:
	var display := Node3D.new()
	display.name = "RepairSignal" if accent == ICE else "TheaterRelay"
	display.position = at
	display.rotation = Vector3(-0.16, turn, 0)
	parent.add_child(display)
	block(display, Vector3(dimensions.x + 0.14, dimensions.y + 0.12, 0.12), Vector3.ZERO, titanium)
	block(display, Vector3(dimensions.x, dimensions.y, 0.027), Vector3(0, 0, 0.071), black)
	var glow := indicator if accent == ICE else warning
	block(display, Vector3(dimensions.x, 0.024, 0.025), Vector3(0, -dimensions.y * 0.5, 0.092), glow)
	block(display, Vector3(0.19, 0.26, 0.24), Vector3(0, -0.34, -0.06), casing)
	var label := Label3D.new()
	var face := SystemFont.new()
	face.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC"])
	label.font = face
	label.font_size = 38
	label.outline_size = 0
	label.pixel_size = 0.004
	label.modulate = accent
	label.text = caption
	label.position = Vector3(-dimensions.x * 0.5 + 0.42, 0.17, 0.099)
	display.add_child(label)
	for column in range(19):
		var height := 0.027 + (column * 13 % 11) * 0.015
		block(display, Vector3(0.033, height, 0.009), Vector3(-0.55 + column * 0.058, -0.19 + height / 2, 0.102), glow)
	for row in range(4):
		block(display, Vector3(dimensions.x - 0.12, 0.005, 0.008), Vector3(0, -0.21 + row * 0.075, 0.094), teal)


func lamp(at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	add_child(light)
	return light


func finish(color: Color, metallic: float, roughness: float, glow := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	if glow > 0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material


static func hardware(color: Color, metallic: float, roughness: float, weave := 0.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://theater_hardware.gdshader")
	material.set_shader_parameter("base_tint", color)
	material.set_shader_parameter("metalness", metallic)
	material.set_shader_parameter("finish_roughness", roughness)
	material.set_shader_parameter("weave", weave)
	return material


func place(parent: Node3D, mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	part.material_override = material
	parent.add_child(part)
	return part


func block(parent: Node3D, dimensions: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	return place(parent, mesh, at, material)


func cylinder(parent: Node3D, at: Vector3, radius: float, height: float, material: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 18
	place(parent, mesh, at, material)
