@tool
extends Control
## Emitted after the dissolve and fade, before the optional story scene is loaded.
signal curtain_finished

const DESIGN := Vector2(1920, 1080)
const WORLD_UNIT := 0.01
const RECORD_BYTES := 12
const PORTRAIT_HEIGHT := 1006.0
const POINT_SHADER := preload("shaders/portrait_points.gdshader")
const PORTRAIT := preload("cache/zhao_yanrong_samples.res")
const ACCENT := Color("#9ddae5")
const SILVER := Color("#dce4e9")
const INK := Color("#060910")
const WAKE_COUNT := 6
const RIPPLE_COUNT := 3
const PICK_GRID := Vector2i(80, 100)

@export_group("菜单")
@export var game_title := "复原室"
@export var next_scene: PackedScene
@export var editor_preview := true

@export_group("粒子")
@export_range(1000, 96000, 1000) var particle_count := 40000
@export_range(0.9, 7.0, 0.05) var particle_size := 4.12
@export_range(0.40, 2.4, 0.01) var particle_brightness := 1.21
@export_range(0.15, 1.0, 0.01) var particle_opacity := 0.93
@export_range(0.0, 1.2, 0.01) var particle_glow := 0.23
@export_range(0.0, 4.0, 0.01) var cloud_depth := 1.25

@export_group("鼠标")
@export_range(30.0, 350.0, 1.0) var mouse_radius := 146.0
@export_range(0.0, 180.0, 1.0) var mouse_repulsion := 63.0
@export_range(0.0, 110.0, 1.0) var mouse_swirl := 22.0
@export_range(1.0, 16.0, 0.1) var return_speed := 6.7
@export_range(0.45, 2.4, 0.01) var motion_damping := 1.03
@export_range(0.0, 1.0, 0.01) var parallax_strength := 0.47

@export_group("形态")
@export var portrait_position := Vector2(1396, 544)
@export_range(0.45, 1.30, 0.01) var portrait_scale := 1.0
@export_range(0.0, 15.0, 0.1) var idle_float := 2.1
@export_range(0.0, 25.0, 0.1) var sleeve_flow := 5.4
@export_range(0.0, 80.0, 0.25) var edge_drift := 20.0

@export_group("时序")
@export_range(0.25, 8.0, 0.05) var gather_duration := 2.65
@export_range(0.30, 8.0, 0.05) var dissolve_duration := 2.25

var stage: Control
var surface: TextureRect
var portrait_mesh: MultiMesh
var portrait_material: ShaderMaterial
var air_material: ShaderMaterial
var ui: Control
var settings: Control
var ending: Control
var fade: ColorRect
var title_label: Label
var start_button: Button
var settings_button: Button
var settings_close: Button
var ending_button: Button
var heading_font := SystemFont.new()
var body_font := SystemFont.new()

var clock := 0.0
var gather_age := 0.0
var exit_age := 0.0
var transition_active := false
var transition_delivered := false
var mask := PackedByteArray()
var pointer := Vector2.ZERO
var previous_goal := Vector2.ZERO
var pointer_velocity := Vector2.ZERO
var pointer_strength := 0.0
var have_pointer := false
var tilt := Vector2.ZERO
var wake_clock := 0.0
var wake_index := 0
var ripple_index := 0
var wake_points := PackedVector4Array()
var transmitted_wakes := PackedVector4Array()
var wave_points := PackedVector4Array()


func _ready() -> void:
	heading_font.font_names = PackedStringArray(["STSong", "SimSun", "Noto Serif CJK SC", "Microsoft YaHei"])
	body_font.font_names = PackedStringArray(["Microsoft YaHei UI", "Noto Sans CJK SC", "Microsoft YaHei"])
	wake_points.resize(WAKE_COUNT)
	transmitted_wakes.resize(WAKE_COUNT)
	wave_points.resize(RIPPLE_COUNT)
	for index in range(WAKE_COUNT):
		wake_points[index].z = -99.0
	build_stage()
	build_particles()
	build_menu()
	resized.connect(fit_stage)
	fit_stage()
	if not Engine.is_editor_hint():
		start_button.grab_focus()


func _process(delta: float) -> void:
	if stage == null:
		return
	surface.visible = not Engine.is_editor_hint() or editor_preview
	if Engine.is_editor_hint() and not editor_preview:
		return
	clock += delta
	gather_age += delta
	if not Engine.is_editor_hint():
		update_pointer(delta)
	else:
		title_label.text = game_title
	var assembly := 1.0 if Engine.is_editor_hint() else clampf(gather_age / gather_duration, 0, 1)
	var release := 0.0
	if transition_active:
		exit_age += delta
		release = clampf(exit_age / dissolve_duration, 0.0, 1.0)
		ui.modulate.a = 1.0 - smoothstep(0.0, 0.43, release)
		fade.color.a = smoothstep(0.43, 1.0, release)
		if release >= 1.0 and not transition_delivered:
			finish_transition()
	update_particle_parameters(assembly, release)


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or transition_active:
		return
	if event.is_action_pressed("ui_cancel") and settings.visible:
		toggle_settings(false)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var at: Vector2 = stage.get_global_transform_with_canvas().affine_inverse() * event.position
		if is_portrait(at) and not settings.visible:
			emit_ripple(to_world(at))
			get_viewport().set_input_as_handled()


func build_stage() -> void:
	var background := ColorRect.new()
	background.color = INK
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage = Control.new()
	stage.size = DESIGN
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	surface = TextureRect.new()
	surface.size = DESIGN
	surface.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(surface)


func fit_stage() -> void:
	if stage == null:
		return
	var ratio := minf(size.x / DESIGN.x, size.y / DESIGN.y)
	stage.scale = Vector2.ONE * maxf(0.001, ratio)
	stage.position = (size - DESIGN * ratio) * 0.5


func build_particles() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(DESIGN)
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(viewport)
	surface.texture = viewport.get_texture()
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = INK
	viewport.add_child(environment)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = DESIGN.y * WORLD_UNIT
	camera.position = Vector3(0, 0, 30)
	viewport.add_child(camera)
	camera.make_current()
	portrait_material = ShaderMaterial.new()
	portrait_material.shader = POINT_SHADER
	portrait_mesh = make_multimesh(viewport, portrait_material, PORTRAIT.samples.size() / RECORD_BYTES)
	load_samples()
	air_material = ShaderMaterial.new()
	air_material.shader = POINT_SHADER
	air_material.set_shader_parameter("atmosphere", true)
	air_material.set_shader_parameter("point_size", 0.029)
	air_material.set_shader_parameter("opacity", 0.49)
	air_material.set_shader_parameter("glow", 0.32)
	var air := make_multimesh(viewport, air_material, 124)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21983
	for index in range(air.instance_count):
		var at := Vector3(rng.randf_range(-2.8, 9.6), rng.randf_range(-5.25, 5.25), rng.randf_range(-4.0, 3.8))
		air.set_instance_transform(index, Transform3D(Basis.IDENTITY, at))
		air.set_instance_color(index, Color(0.47, 0.67, 0.77))
		air.set_instance_custom_data(index, Color(0, 0, 0, rng.randf()))


func make_multimesh(parent: Node, material: ShaderMaterial, count: int) -> MultiMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var data := MultiMesh.new()
	data.transform_format = MultiMesh.TRANSFORM_3D
	data.use_colors = true
	data.use_custom_data = true
	data.mesh = quad
	data.instance_count = count
	data.custom_aabb = AABB(Vector3(-23, -12, -10), Vector3(54, 24, 20))
	var cloud := MultiMeshInstance3D.new()
	cloud.multimesh = data
	cloud.material_override = material
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(cloud)
	return data


func load_samples() -> void:
	var data: PackedByteArray = PORTRAIT.samples
	var source_size: Vector2i = PORTRAIT.image_size
	var point_buffer := PackedFloat32Array()
	point_buffer.resize(portrait_mesh.instance_count * 20)
	var width := PORTRAIT_HEIGHT * source_size.aspect()
	mask.resize(PICK_GRID.x * PICK_GRID.y)
	for index in range(portrait_mesh.instance_count):
		var sample := index * RECORD_BYTES
		var x := float(data.decode_u16(sample)) / 65535.0
		var y := float(data.decode_u16(sample + 2)) / 65535.0
		var offset := index * 20
		point_buffer[offset] = 1.0
		point_buffer[offset + 3] = (x - 0.5) * width * WORLD_UNIT
		point_buffer[offset + 5] = 1.0
		point_buffer[offset + 7] = (0.5 - y) * PORTRAIT_HEIGHT * WORLD_UNIT
		point_buffer[offset + 10] = 1.0
		point_buffer[offset + 11] = data.decode_s16(sample + 4) / 32767.0
		point_buffer[offset + 12] = data[sample + 6] / 255.0
		point_buffer[offset + 13] = data[sample + 7] / 255.0
		point_buffer[offset + 14] = data[sample + 8] / 255.0
		point_buffer[offset + 15] = 1.0
		point_buffer[offset + 16] = data[sample + 9] / 255.0
		point_buffer[offset + 17] = data[sample + 10] / 255.0
		var face_distance := (Vector2(x, y) - Vector2(0.52, 0.272)) / Vector2(0.147, 0.086)
		point_buffer[offset + 18] = 1.0 - smoothstep(0.48, 1.10, face_distance.length())
		point_buffer[offset + 19] = data[sample + 11] / 255.0
		var cell := Vector2i(Vector2(x, y) * Vector2(PICK_GRID - Vector2i.ONE))
		mask[cell.x + cell.y * PICK_GRID.x] = 1
	portrait_mesh.buffer = point_buffer
	portrait_mesh.visible_instance_count = mini(particle_count, portrait_mesh.instance_count)


func update_particle_parameters(assembly: float, release: float) -> void:
	var count := mini(particle_count, portrait_mesh.instance_count)
	if portrait_mesh.visible_instance_count != count:
		portrait_mesh.visible_instance_count = count
	portrait_material.set_shader_parameter("clock_time", clock)
	var density_compensation := clampf(pow(40000.0 / maxf(count, 1), 0.26), 0.86, 1.18)
	portrait_material.set_shader_parameter("point_size", particle_size * WORLD_UNIT * density_compensation)
	portrait_material.set_shader_parameter("brightness", particle_brightness)
	portrait_material.set_shader_parameter("opacity", particle_opacity)
	portrait_material.set_shader_parameter("glow", particle_glow)
	portrait_material.set_shader_parameter("depth_scale", cloud_depth)
	portrait_material.set_shader_parameter("radius", mouse_radius * WORLD_UNIT)
	portrait_material.set_shader_parameter("repulsion", mouse_repulsion * WORLD_UNIT)
	portrait_material.set_shader_parameter("swirl", mouse_swirl * WORLD_UNIT)
	portrait_material.set_shader_parameter("idle_amplitude", idle_float * WORLD_UNIT)
	portrait_material.set_shader_parameter("sleeve_amplitude", sleeve_flow * WORLD_UNIT)
	portrait_material.set_shader_parameter("edge_amplitude", edge_drift * WORLD_UNIT)
	portrait_material.set_shader_parameter("portrait_origin", to_world(portrait_position))
	portrait_material.set_shader_parameter("portrait_scale", portrait_scale)
	portrait_material.set_shader_parameter("tilt", tilt)
	portrait_material.set_shader_parameter("gather", assembly)
	portrait_material.set_shader_parameter("dissolve", release)
	portrait_material.set_shader_parameter("pointer", Vector4(pointer.x, pointer.y, pointer_strength, 0))
	for index in range(WAKE_COUNT):
		var wake := wake_points[index]
		var age := clock - wake.z
		var weight := exp(-age * return_speed * motion_damping) * smoothstep(0.0, 0.047, age) * (1.0 - smoothstep(0.12, 0.22, age))
		transmitted_wakes[index] = Vector4(wake.x, wake.y, weight, wake.w)
	portrait_material.set_shader_parameter("wakes", transmitted_wakes)
	portrait_material.set_shader_parameter("ripples", wave_points)
	air_material.set_shader_parameter("clock_time", clock)
	air_material.set_shader_parameter("tilt", tilt)


func update_pointer(delta: float) -> void:
	var screen := stage.get_global_transform_with_canvas().affine_inverse() * get_viewport().get_mouse_position()
	var active := Rect2(Vector2.ZERO, DESIGN).has_point(screen) and get_window().has_focus() and not transition_active
	var goal := to_world(screen)
	if active and not have_pointer:
		if pointer_strength < 0.03:
			pointer = goal
		previous_goal = goal
		pointer_velocity = Vector2.ZERO
	if active:
		var raw_velocity := (goal - previous_goal) / maxf(delta, 0.001)
		pointer_velocity = pointer_velocity.lerp(raw_velocity.limit_length(26.0), 1.0 - exp(-12.0 * delta))
		var response := return_speed * 1.9 / motion_damping
		pointer = pointer.lerp(goal + pointer_velocity * 0.019, 1.0 - exp(-response * delta))
		previous_goal = goal
		wake_clock += delta
		if wake_clock >= 0.037 and pointer_velocity.length() > 4.1:
			wake_points[wake_index] = Vector4(pointer.x, pointer.y, clock, pointer_velocity.angle())
			wake_index = (wake_index + 1) % WAKE_COUNT
			wake_clock = 0
	var normalized := ((screen - DESIGN * 0.5) / (DESIGN * 0.5)).clamp(-Vector2.ONE, Vector2.ONE)
	var target_tilt := normalized * Vector2(0.21, 0.095) * parallax_strength if active else Vector2.ZERO
	tilt = tilt.lerp(target_tilt, 1.0 - exp(-5.9 * delta / motion_damping))
	pointer_strength = lerpf(pointer_strength, float(active), 1.0 - exp(-return_speed * delta / motion_damping))
	have_pointer = active


func to_world(screen: Vector2) -> Vector2:
	return (screen - DESIGN * 0.5) * Vector2(WORLD_UNIT, -WORLD_UNIT)


func is_portrait(at: Vector2) -> bool:
	var image_size: Vector2i = PORTRAIT.image_size
	var dimensions := Vector2(image_size.aspect(), 1.0) * PORTRAIT_HEIGHT * portrait_scale
	var uv := (at - portrait_position) / dimensions + Vector2(0.5, 0.5)
	if not Rect2(Vector2.ZERO, Vector2.ONE).has_point(uv):
		return false
	var cell := Vector2i(uv * Vector2(PICK_GRID - Vector2i.ONE))
	return mask[cell.x + cell.y * PICK_GRID.x] > 0


func emit_ripple(at: Vector2) -> void:
	wave_points[ripple_index] = Vector4(at.x, at.y, clock, 1.0)
	ripple_index = (ripple_index + 1) % RIPPLE_COUNT


func build_menu() -> void:
	ui = Control.new()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(ui)
	title_label = text(ui, game_title, Vector2(169, 285), 104, SILVER, heading_font)
	text(ui, "未来都市  /  环岛竞速", Vector2(176, 427), 28, Color("#9aafba"), body_font)
	var marker := ColorRect.new()
	marker.position = Vector2(177, 528)
	marker.size = Vector2(42, 2)
	marker.color = Color("#6f9ca8")
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(marker)
	start_button = menu_button(ui, "启幕", Vector2(171, 572), begin_transition)
	settings_button = menu_button(ui, "设置", Vector2(171, 648), func(): toggle_settings(true))
	menu_button(ui, "退出", Vector2(171, 724), quit_game)
	build_settings()
	fade = ColorRect.new()
	fade.color = Color(INK, 0)
	fade.size = DESIGN
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(fade)
	ending = Control.new()
	ending.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(ending)
	text(ending, "剧情等待接入", Vector2(170, 465), 34, SILVER, heading_font)
	ending_button = menu_button(ending, "返回主菜单", Vector2(168, 549), restart_menu)
	ending.hide()


func text(parent: Control, caption: String, at: Vector2, font_size: int, color: Color, font: Font) -> Label:
	var label := Label.new()
	label.position = at
	label.text = caption
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func menu_button(parent: Control, caption: String, at: Vector2, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.position = at
	button.size = Vector2(290, 64)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", body_font)
	button.add_theme_font_size_override("font_size", 30)
	button.add_theme_color_override("font_color", SILVER)
	button.add_theme_color_override("font_hover_color", ACCENT)
	button.add_theme_color_override("font_focus_color", ACCENT)
	button.add_theme_stylebox_override("normal", button_style(Color.TRANSPARENT, Color.TRANSPARENT))
	button.add_theme_stylebox_override("hover", button_style(Color("#121e28"), ACCENT))
	button.add_theme_stylebox_override("pressed", button_style(Color("#182934"), ACCENT))
	button.add_theme_stylebox_override("focus", button_style(Color.TRANSPARENT, Color("#61848e")))
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func button_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.border_width_left = 2
	style.content_margin_left = 12
	style.content_margin_right = 12
	return style


func build_settings() -> void:
	settings = Panel.new()
	settings.position = Vector2(164, 514)
	settings.size = Vector2(459, 374)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#0c131b")
	style.border_width_top = 1
	style.border_color = Color("#49606d")
	settings.add_theme_stylebox_override("panel", style)
	stage.add_child(settings)
	text(settings, "设置", Vector2(27, 23), 30, SILVER, body_font)
	setting_slider("粒子数量", Vector2(29, 87), 12000, 96000, 1000, particle_count,
		func(value: float): particle_count = int(value))
	setting_slider("辉光强度", Vector2(29, 158), 0, 1.2, 0.01, particle_glow,
		func(value: float): particle_glow = value)
	setting_slider("鼠标扰动", Vector2(29, 229), 0, 180, 1, mouse_repulsion,
		func(value: float): mouse_repulsion = value)
	settings_close = menu_button(settings, "返回", Vector2(20, 300), func(): toggle_settings(false))
	settings.hide()


func setting_slider(caption: String, at: Vector2, low: float, high: float, step_size: float, value: float, changed: Callable) -> void:
	text(settings, caption, at, 20, SILVER, body_font)
	var readout := text(settings, str(value), at + Vector2(315, 0), 19, ACCENT, body_font)
	var slider := HSlider.new()
	slider.position = at + Vector2(0, 35)
	slider.size = Vector2(386, 17)
	slider.min_value = low
	slider.max_value = high
	slider.step = step_size
	slider.value = value
	slider.value_changed.connect(changed)
	slider.value_changed.connect(func(amount: float): readout.text = str(amount))
	settings.add_child(slider)


func toggle_settings(show_settings: bool) -> void:
	if Engine.is_editor_hint() or transition_active:
		return
	settings.visible = show_settings
	for control in ui.get_children():
		if control is Button:
			control.visible = not show_settings
	if show_settings:
		settings_close.grab_focus()
	else:
		settings_button.grab_focus()


func begin_transition() -> void:
	if Engine.is_editor_hint() or transition_active:
		return
	transition_active = true
	exit_age = 0
	for control in ui.get_children():
		if control is Button:
			control.disabled = true


func finish_transition() -> void:
	transition_delivered = true
	curtain_finished.emit()
	if next_scene:
		get_tree().call_deferred("change_scene_to_packed", next_scene)
	elif is_inside_tree() and not is_queued_for_deletion():
		ending.show()
		ending_button.grab_focus()


func restart_menu() -> void:
	transition_active = false
	transition_delivered = false
	gather_age = 0
	ui.modulate.a = 1
	fade.color.a = 0
	ending.hide()
	for control in ui.get_children():
		if control is Button:
			control.disabled = false
	start_button.grab_focus()


func quit_game() -> void:
	if not Engine.is_editor_hint():
		get_tree().quit()
