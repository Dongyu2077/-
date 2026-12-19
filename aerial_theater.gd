extends Node3D

signal flabby_bird_requested
signal spaceship_requested
signal desktop_escape_finished

const GOLD := Color("#ffb457")
const BLUE := Color("#49e2fb")
const PALE := Color("#e7f1ff")
const SCREEN_SIZE := Vector2(10.24, 5.76)
const SURFACE_SIZE := Vector2i(1280, 720)
const CAMERA_TARGET := Vector3(0, -0.28, 0)
const CAMERA_DISTANCE := 17.9
const CAMERA_PITCH := 0.176
const MAX_CAMERA_SWAY := Vector2(0.030, 0.014)

## Set this on the scene root to play an imported Ogg Theora video on entry.
@export var performance: VideoStreamTheora
@export var autoplay_intro := false
@export var autoplay_after_chase := false
@export var after_ship := false
@export var flabby_bird_scene: PackedScene
@export var spaceship_scene: PackedScene

var frame := Node3D.new()
var camera := Camera3D.new()
var screen_view := SubViewport.new()
var player := VideoStreamPlayer.new()
var video_fit := AspectRatioContainer.new()
var standby := ColorRect.new()
var feed := TextureRect.new()
var dialog := FileDialog.new()
var status: Label
var pause_button: Button
var theater_controls: CanvasLayer
var projection_screen: MeshInstance3D
var intro_sequence: Node
var font := SystemFont.new()
var camera_sway := Vector2.ZERO
var elapsed := 0.0
var lamps: Array[MeshInstance3D] = []
var halo: Node3D


func _ready() -> void:
	font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC"])
	build_space()
	build_screen()
	var city := preload("res://theater_city.gd").new()
	city.name = "NeonCity"
	add_child(city)
	var studio := preload("res://aerial_studio.gd").new()
	studio.name = "RestorationStudio"
	studio.position = Vector3(-0.45, -0.69, 9.05)
	add_child(studio)
	build_controls()
	update_camera()
	if performance:
		play_performance(performance, "京剧演出")
	if autoplay_after_chase:
		start_after_chase.call_deferred()
	elif autoplay_intro:
		start_intro.call_deferred()


func _process(delta: float) -> void:
	elapsed += delta
	var view := get_viewport()
	update_camera_sway(delta, view.get_visible_rect(), view.get_mouse_position(), get_window().has_focus())
	frame.position.y = sin(elapsed * 0.55) * 0.16
	halo.rotation.y = elapsed * 0.18
	for index in range(lamps.size()):
		var material := lamps[index].material_override as StandardMaterial3D
		material.emission_energy_multiplier = 1.65 + sin(elapsed * 2.2 - index * 0.5) * 0.55


func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(intro_sequence) and intro_sequence.call("handle_input", event):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		return_to_menu()


func update_camera_sway(delta: float, area: Rect2, mouse: Vector2, focused: bool) -> void:
	var goal := Vector2.ZERO
	if focused and area.has_point(mouse):
		var pointer := (mouse - area.get_center()) / (area.size * 0.5)
		goal = Vector2(pointer.x, -pointer.y) * MAX_CAMERA_SWAY
	camera_sway = camera_sway.lerp(goal, 1.0 - exp(-6.0 * delta))
	update_camera()


func update_camera() -> void:
	var yaw := camera_sway.x
	var pitch := CAMERA_PITCH + camera_sway.y
	var direction := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	camera.position = CAMERA_TARGET + direction * CAMERA_DISTANCE
	camera.look_at(CAMERA_TARGET)
	if is_instance_valid(intro_sequence):
		intro_sequence.call("apply_camera", camera, CAMERA_TARGET)


func build_space() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#120e24")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#9e9ad1")
	environment.ambient_light_energy = 0.68
	environment.glow_enabled = true
	environment.glow_intensity = 0.66
	environment.glow_hdr_threshold = 0.90
	world.environment = environment
	add_child(world)
	camera.fov = 41
	add_child(camera)
	camera.make_current()
	var key := DirectionalLight3D.new()
	key.light_color = Color("#b4cbfa")
	key.light_energy = 1.35
	key.rotation_degrees = Vector3(-35, -28, 0)
	key.shadow_enabled = true
	add_child(key)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-4, -2, 3)
	fill.light_color = Color("#ff7940")
	fill.light_energy = 2.1
	fill.omni_range = 14
	add_child(fill)
	var backdrop := MeshInstance3D.new()
	var sky_quad := QuadMesh.new()
	sky_quad.size = Vector2(3200, 2000)
	backdrop.mesh = sky_quad
	backdrop.position.z = -1500
	var sky_material := ShaderMaterial.new()
	sky_material.shader = preload("res://theater_atmosphere.gdshader")
	backdrop.material_override = sky_material
	add_child(backdrop)

	var stars := MultiMesh.new()
	stars.transform_format = MultiMesh.TRANSFORM_3D
	var star_mesh := SphereMesh.new()
	star_mesh.radial_segments = 6
	star_mesh.rings = 3
	star_mesh.material = metal(Color("#8b9bbc"), 0, 0.4)
	stars.mesh = star_mesh
	stars.instance_count = 240
	var rng := RandomNumberGenerator.new()
	rng.seed = 31871
	for index in range(stars.instance_count):
		var scale := rng.randf_range(0.012, 0.065)
		var at := Vector3(rng.randf_range(-36, 36), rng.randf_range(-18, 17), rng.randf_range(-33, -7))
		stars.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3.ONE * scale), at))
	var star_field := MultiMeshInstance3D.new()
	star_field.multimesh = stars
	add_child(star_field)


func build_screen() -> void:
	add_child(frame)
	var studio_materials := preload("res://aerial_studio.gd")
	var shell := studio_materials.hardware(Color("#3a455d"), 0.67, 0.33)
	var alloy := studio_materials.hardware(Color("#8d9ca9"), 0.61, 0.27)
	var dark := studio_materials.hardware(Color("#232939"), 0.45, 0.36, 1.0)
	var gold_light := metal(GOLD, 0, 1.65)
	var blue_light := metal(BLUE, 0, 1.35)
	var violet_light := metal(Color("#ff578f"), 0, 1.35)
	plate(Vector2(11.52, 6.91), 0.40, 0.43, -0.27, shell)
	plate(Vector2(11.29, 6.70), 0.35, 0.34, -0.02, alloy)
	plate(Vector2(11.05, 6.49), 0.31, 0.22, 0.13, dark)
	plate(Vector2(10.63, 6.16), 0.17, 0.13, 0.27, shell)
	plate(Vector2(10.41, 5.94), 0.065, 0.04, 0.342, dark)
	for side in [-1.0, 1.0]:
		var x: float = side * 5.45
		box(frame, Vector3(0.20, 4.90, 0.22), Vector3(x, 0.03, 0.28), alloy)
		box(frame, Vector3(0.13, 4.79, 0.065), Vector3(x, 0.03, 0.408), dark)
		box(frame, Vector3(0.027, 4.51, 0.03), Vector3(x - side * 0.023, 0.03, 0.449), blue_light)
		box(frame, Vector3(0.013, 4.35, 0.025), Vector3(x + side * 0.032, 0.03, 0.447), violet_light)
		box(frame, Vector3(0.024, 5.69, 0.036), Vector3(side * 5.185, 0, 0.383), gold_light)
		for y in [-2.60, 2.60]:
			box(frame, Vector3(0.26, 0.17, 0.08), Vector3(x, y, 0.43), shell)
			box(frame, Vector3(0.105, 0.04, 0.023), Vector3(x, y, 0.483), gold_light)
		for index in range(4):
			var y := -2.14 + index * 0.12
			var segment := box(frame, Vector3(0.048, 0.047, 0.024),
				Vector3(x + side * 0.091, y, 0.394), blue_light.duplicate())
			lamps.append(segment)
		for index in range(7):
			var vent_x: float = side * (3.10 + index * 0.27)
			box(frame, Vector3(0.15, 0.06, 0.07), Vector3(vent_x, 3.15, 0.28), dark)
		for index in range(2):
			var retract := index * 0.13
			var corner := Vector3(side * (5.22 + retract), 3.02 + retract, 0.40)
			beam(frame, corner, corner + Vector3(side * 0.20, -0.22, 0), 0.029, blue_light)
			var lower_corner := Vector3(corner.x, -corner.y, corner.z)
			beam(frame, lower_corner, lower_corner + Vector3(side * 0.20, 0.22, 0), 0.029, violet_light)
	for sign_y in [-1.0, 1.0]:
		box(frame, Vector3(10.26, 0.022, 0.032), Vector3(0, sign_y * 2.938, 0.383), gold_light)
		box(frame, Vector3(8.22, 0.019, 0.033), Vector3(0, sign_y * 3.252, 0.20), blue_light)
	build_frame_details(shell, dark, gold_light, blue_light, violet_light)
	build_crown(shell, alloy, dark, blue_light, violet_light, gold_light)
	halo = Node3D.new()
	halo.position = Vector3(0, -3.65, -0.65)
	halo.scale.z = 0.42
	frame.add_child(halo)
	var ring := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 5.78
	ring_mesh.outer_radius = 5.84
	ring_mesh.rings = 48
	ring_mesh.ring_segments = 8
	ring.mesh = ring_mesh
	ring.material_override = metal(Color("#345a84"), 0.32, 0.38)
	halo.add_child(ring)
	for index in range(20):
		var angle := TAU * index / 20
		var end := angle + 0.24
		beam(halo, Vector3(cos(angle), 0, sin(angle)) * 6.08,
			Vector3(cos(end), 0, sin(end)) * 6.08, 0.020, blue_light)

	var stabilizer := preload("res://precision_parts.gd").new(Basis(Vector3.RIGHT,-PI/2))
	for i in 16:
		var angle := i*TAU/16
		stabilizer.arc(Vector3.ZERO,6.39,0.31,0.14,angle,0.35,shell)
		stabilizer.arc(Vector3.BACK*0.02,6.31,0.066,0.04,angle+0.02,0.31,gold_light if i%4==0 else blue_light)
	stabilizer.mount(halo)
	screen_view.size = SURFACE_SIZE
	screen_view.disable_3d = true
	screen_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(screen_view)
	var background := ColorRect.new()
	background.color = Color("#06070e")
	background.size = Vector2(SURFACE_SIZE)
	screen_view.add_child(background)
	standby.size = background.size
	var standby_material := ShaderMaterial.new()
	standby_material.shader = preload("res://theater_screen.gdshader")
	standby.material = standby_material
	screen_view.add_child(standby)
	screen_label("数字戏曲放映", Vector2(104, 173), 25, BLUE)
	screen_label("空中剧院", Vector2(101, 233), 108, PALE)
	screen_label("京剧  /  等待演出信号", Vector2(109, 379), 29, GOLD)
	var rule := ColorRect.new()
	rule.position = Vector2(111, 450)
	rule.size = Vector2(167, 3)
	rule.color = GOLD
	standby.add_child(rule)
	video_fit.size = background.size
	screen_view.add_child(video_fit)
	player.expand = true
	player.loop = true
	video_fit.add_child(player)
	video_fit.hide()
	feed.size = background.size
	feed.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	feed.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	screen_view.add_child(feed)
	feed.hide()
	var quad := QuadMesh.new()
	quad.size = SCREEN_SIZE
	var screen := MeshInstance3D.new()
	screen.mesh = quad
	screen.position.z = 0.37
	var projection := ShaderMaterial.new()
	projection.shader = preload("res://theater_projection.gdshader")
	projection.set_shader_parameter("picture", screen_view.get_texture())
	screen.material_override = projection
	frame.add_child(screen)
	projection_screen = screen


func build_frame_details(shell: Material, dark: Material, gold_light: Material, blue_light: Material, violet_light: Material) -> void:
	box(frame, Vector3(9.48, 0.24, 0.65), Vector3(0, -3.42, -0.09), shell)
	box(frame, Vector3(8.61, 0.12, 0.48), Vector3(0, -3.57, -0.14), dark)
	for index in range(25):
		var x := (index - 12) * 0.325
		var y := -3.54 - (1.0 - absf(x) / 5.0) * 0.075
		box(frame, Vector3(0.20, 0.035, 0.06), Vector3(x, y, 0.16), violet_light if index % 5 == 0 else blue_light)
	for index in range(43):
		var angle := deg_to_rad(22.0 + index * 3.22)
		var finish := angle + deg_to_rad(2.52)
		var from := Vector3(cos(angle) * 7.0, sin(angle) * 1.83 + 2.90, -1.5)
		var to := Vector3(cos(finish) * 7.0, sin(finish) * 1.83 + 2.90, -1.5)
		beam(frame, from, to, 0.021 if index % 4 == 0 else 0.013, violet_light if index % 8 == 0 else blue_light)
	for side in [-1.0, 1.0]:
		var light := OmniLight3D.new()
		light.position = Vector3(side * 4.64, -2.15, 1.29)
		light.light_color = Color("#ff9f69") if side < 0 else Color("#f66cae")
		light.light_energy = 2.15
		light.omni_range = 5.4
		frame.add_child(light)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 3.50, 1.9)
	fill.light_color = Color("#7bd9ff")
	fill.light_energy = 1.15
	fill.omni_range = 6.5
	frame.add_child(fill)
	box(frame, Vector3(0.44, 0.035, 0.039), Vector3(0, -3.16, 0.30), gold_light)
	for side in [-1.0, 1.0]:
		var haze := MeshInstance3D.new()
		var spread := QuadMesh.new()
		spread.size = Vector2(7.3, 9.7)
		haze.mesh = spread
		haze.position = Vector3(side * 5.55, 0.47, -1.85)
		var diffuser := ShaderMaterial.new()
		diffuser.shader = preload("res://theater_weather.gdshader")
		diffuser.set_shader_parameter("tint", Color(0.22, 0.69, 1.0, 0.30) if side < 0 else Color(0.92, 0.21, 0.60, 0.33))
		haze.material_override = diffuser
		frame.add_child(haze)


func plate(dimensions: Vector2, corner: float, depth: float, z: float, material: Material) -> void:
	var half := dimensions * 0.5
	var points := PackedVector2Array([
		Vector2(-half.x + corner, -half.y), Vector2(half.x - corner, -half.y),
		Vector2(half.x, -half.y + corner), Vector2(half.x, half.y - corner),
		Vector2(half.x - corner, half.y), Vector2(-half.x + corner, half.y),
		Vector2(-half.x, half.y - corner), Vector2(-half.x, -half.y + corner),
	])
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var front := z + depth * 0.5
	var back := z - depth * 0.5
	for index in range(points.size()):
		var a := points[index]
		var b := points[(index + 1) % points.size()]
		var fa := Vector3(a.x, a.y, front)
		var fb := Vector3(b.x, b.y, front)
		var ba := Vector3(a.x, a.y, back)
		var bb := Vector3(b.x, b.y, back)
		plate_face(surface, Vector3(0, 0, front), fb, fa, Vector3.BACK)
		plate_face(surface, Vector3(0, 0, back), ba, bb, Vector3.FORWARD)
		var edge := (b - a).normalized()
		var normal := Vector3(edge.y, -edge.x, 0)
		plate_face(surface, fa, fb, bb, normal)
		plate_face(surface, fa, bb, ba, normal)
	var panel := MeshInstance3D.new()
	panel.mesh = surface.commit()
	panel.material_override = material
	frame.add_child(panel)


func plate_face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	for at in [a, b, c]:
		surface.set_normal(normal)
		surface.add_vertex(at)

func metal(color: Color, metallic: float, glow := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.36
	if glow > 0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material


func box(parent: Node3D, dimensions: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	instance.material_override = material
	parent.add_child(instance)
	return instance


func beam(parent: Node3D, start: Vector3, finish: Vector3, thickness: float, material: Material) -> void:
	var segment := box(parent, Vector3(thickness, thickness, start.distance_to(finish)), (start + finish) / 2.0, material)
	segment.look_at(parent.to_global(finish))


func screen_label(value: String, at: Vector2, font_size: int, color: Color) -> void:
	var label := Label.new()
	label.text = value
	label.position = at
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	standby.add_child(label)


func build_controls() -> void:
	var interface := CanvasLayer.new()
	add_child(interface)
	theater_controls = interface
	var bar := Panel.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -67
	var background := StyleBoxFlat.new()
	background.bg_color = Color("#101527")
	background.border_color = Color("#384963")
	background.border_width_top = 1
	bar.add_theme_stylebox_override("panel", background)
	interface.add_child(bar)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 23
	row.offset_right = -23
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_theme_constant_override("separation", 12)
	bar.add_child(row)
	add_button(row, "返回主菜单", return_to_menu)
	add_button(row, "选择视频", func(): dialog.popup_centered_ratio(0.70))
	pause_button = add_button(row, "暂停", toggle_pause)
	pause_button.disabled = true
	add_button(row, "播放剧情", start_intro)
	status = Label.new()
	status.text = "等待视频"
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.clip_text = true
	status.add_theme_font_override("font", font)
	status.add_theme_color_override("font_color", PALE)
	row.add_child(status)
	dialog.title = "选择京剧视频"
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.filters = PackedStringArray(["*.ogv ; Ogg Theora 视频"])
	dialog.use_native_dialog = true
	dialog.file_selected.connect(open_performance)
	add_child(dialog)


func add_button(row: HBoxContainer, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(104, 38)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_override("font", font)
	button.pressed.connect(callback)
	row.add_child(button)
	return button


func open_performance(path: String) -> void:
	if path.get_extension().to_lower() != "ogv" or not FileAccess.file_exists(path):
		status.text = "请选择 Ogg Theora 格式的 .ogv 视频"
		return
	var stream := VideoStreamTheora.new()
	stream.file = path
	play_performance(stream, path.get_file())


func play_performance(stream: VideoStreamTheora, title: String) -> void:
	player.stop()
	player.stream = stream
	player.paused = false
	player.play()
	var texture := player.get_video_texture()
	if not player.is_playing() or not texture or texture.get_height() <= 0:
		set_projection_texture(null)
		status.text = "无法播放，请确认文件采用 Ogg Theora 编码"
		return
	video_fit.ratio = float(texture.get_width()) / float(texture.get_height())
	standby.hide()
	feed.hide()
	feed.texture = null
	video_fit.show()
	pause_button.text = "暂停"
	pause_button.disabled = false
	status.text = "正在放映  ·  " + title


## Send a live ViewportTexture or another Texture2D here to project it on the screen.
## Pass null to restore the animated standby display.
func set_projection_texture(texture: Texture2D) -> void:
	player.stop()
	video_fit.hide()
	feed.texture = texture
	feed.visible = texture != null
	standby.visible = texture == null
	pause_button.disabled = true
	status.text = "外部画面已接入" if texture else "等待视频"


func toggle_pause() -> void:
	player.paused = not player.paused
	pause_button.text = "继续" if player.paused else "暂停"


func start_intro() -> void:
	start_story(false)


func start_after_chase() -> void:
	start_story(true)


func start_story(after_chase: bool) -> void:
	if is_instance_valid(intro_sequence):
		return
	var intro_script := load("res://scenes/theater_intro/TheaterIntro.gd") as Script
	if intro_script == null or not intro_script.can_instantiate():
		status.text = "剧情资源加载失败"
		return
	theater_controls.hide()
	intro_sequence = intro_script.new()
	add_child(intro_sequence)
	intro_sequence.call("start", self, projection_screen, screen_view, after_chase)


func enter_flabby_bird() -> void:
	if flabby_bird_scene:
		get_tree().call_deferred("change_scene_to_packed", flabby_bird_scene)
		return
	if flabby_bird_requested.get_connections().is_empty():
		get_tree().call_deferred("change_scene_to_file", "res://scenes/theater_intro/MoonChaseBridge.tscn")
	else:
		flabby_bird_requested.emit()


func enter_spaceship() -> void:
	if spaceship_scene:
		get_tree().call_deferred("change_scene_to_packed", spaceship_scene)
	elif not spaceship_requested.get_connections().is_empty():
		spaceship_requested.emit()
	else:
		get_tree().call_deferred("change_scene_to_file", "res://scenes/theater_intro/SpaceshipBridge.tscn")


func return_to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/dynamic_menu/DynamicMenu.tscn")


func build_crown(shell: Material, alloy: Material, dark: Material, cyan: Material, rose: Material, gold: Material) -> void:
	var parts := preload("res://precision_parts.gd").new()
	var brass := preload("res://aerial_studio.gd").hardware(Color("#dba576"), 0.63, 0.24)
	var center := Vector3(0,3.48,0.46)
	# Symmetric fan blades echo the opera headdress.
	for i in range(-6,7):
		var angle := i*0.21
		var axis := Vector3(sin(angle),cos(angle),0)
		var length := 1.04-absf(i)*0.056
		parts.panel(center+axis*0.78,0.175,length,0.14,0.08,brass,-angle)
		parts.panel(center+axis*0.78+Vector3.BACK*0.086,0.119,length-0.088,0.055,0.056,shell,-angle)
		parts.panel(center+axis*0.88+Vector3.BACK*0.119,0.047,length*0.50,0.026,0.021,cyan if i%3 else gold,-angle)
	parts.panel(center+Vector3.BACK*0.12,2.35,0.38,0.19,0.18,dark)
	parts.panel(center+Vector3.BACK*0.24,0.70,0.70,0.17,0.12,brass,PI/4)
	parts.panel(center+Vector3.BACK*0.34,0.57,0.57,0.09,0.09,dark,PI/4)
	parts.arc(center+Vector3.BACK*0.42,0.244,0.027,0.045,0,TAU,cyan)
	parts.panel(center+Vector3.BACK*0.43,0.21,0.21,0.10,0.035,gold,PI/4)
	for side in [-1.0,1.0]:
		var light := cyan if side < 0 else rose
		var hub := Vector3(side*6.08,0,0.32)
		parts.panel(hub-Vector3.BACK*0.54,0.92,5.8,0.64,0.41,shell)
		parts.panel(hub-Vector3.BACK*0.14,0.62,5.21,0.22,0.26,dark)
		for sign_y in [-1.0,1.0]:
			var shoulder := Vector3(side*5.93,sign_y*2.97,0.12)
			parts.panel(shoulder,1.54,0.52,0.48,0.23,alloy,side*sign_y*-0.75)
			parts.panel(shoulder+Vector3.BACK*0.27,1.32,0.32,0.14,0.14,dark,side*sign_y*-0.75)
			parts.panel(shoulder+Vector3.BACK*0.36,0.94,0.065,0.055,0.03,light,side*sign_y*-0.75)
			parts.panel(hub+Vector3(side*0.54,1.57*sign_y,-0.18),0.25,2.67,0.35,0.12,brass,-side*sign_y*0.09)
			parts.panel(hub+Vector3(side*0.54,1.57*sign_y,0.02),0.10,2.39,0.06,0.046,light,-side*sign_y*0.09)
			for i in 10:
				var fin := hub+Vector3(0,sign_y*(0.84+i*0.151),0)
				parts.panel(fin,0.48,0.094,0.18,0.042,alloy,side*sign_y*0.28)
				parts.panel(fin+Vector3(side*0.14,0,0.10),0.13,0.038,0.034,0.016,light,side*sign_y*0.28)
			for i in 4:
				var rail := Vector3(side*(1.37+0.98*i),sign_y*3.32,0.17)
				parts.panel(rail,0.93,0.28,0.24,0.10,shell)
				parts.panel(rail+Vector3.BACK*0.14,0.74,0.047,0.04,0.02,brass)
		parts.arc(hub,0.70,0.69,0.38,0,TAU,dark)
		parts.arc(hub+Vector3.BACK*0.07,0.66,0.072,0.13,0,TAU,alloy)
		parts.arc(hub+Vector3.BACK*0.12,0.39,0.085,0.14,0,TAU,brass)
		for i in 12:
			parts.arc(hub+Vector3.BACK*0.11,0.54,0.073,0.08,i*TAU/12,0.411,light if i%3 else gold)
		parts.panel(hub+Vector3.BACK*0.14,0.32,0.32,0.18,0.064,light,PI/4)
	parts.mount(frame)

