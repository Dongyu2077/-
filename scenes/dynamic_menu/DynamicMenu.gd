@tool
extends Control

const ART := Vector2(1672, 941)
const STEP := 1.0 / 120.0
const FOLDER := "res://scenes/dynamic_menu/assets/"
const WindChain := preload("WindChain.gd")
const SilkRibbon := preload("SilkRibbon.gd")
const STAGE_SHADER := preload("stage.gdshader")
const PORTRAIT_SHADER := preload("portrait.gdshader")
const SILK_SHADER := preload("silk.gdshader")
const SILVER := Color("#e3e4e4")
const ICE := Color("#8ee9ff")

@export_group("风场与水袖")
@export var wind_direction := Vector2(-0.84, -0.37)
@export_range(0.0, 400.0) var wind_strength := 109.0
@export_range(0.1, 3.0, 0.01) var wind_change_speed := 0.73
@export_range(0.0, 1.0, 0.01) var sleeve_softness := 0.61
@export_range(0.0, 140.0) var sleeve_gravity := 27.0
@export_range(0.1, 9.0, 0.01) var sleeve_damping := 3.3
@export_range(0.0, 145.0) var sleeve_tip_amplitude := 104.0
@export_range(0.0, 75.0) var lower_sleeve_amplitude := 49.0
@export_range(0.1, 1.0, 0.01) var constraint_strength := 0.82

@export_group("人物和眼神")
@export_range(0.0, 24.0) var tassel_amplitude := 8.0
@export_range(0.15, 2.5, 0.01) var pendant_inertia := 1.12
@export_range(0.2, 20.0, 0.1) var eye_speed := 5.8
@export var max_gaze := Vector2(5.1, 2.25)
@export var blink_interval := Vector2(3.2, 7.4)
@export_range(0.0, 6.0, 0.1) var breathing_amplitude := 1.23
@export_range(0.0, 14.0, 0.1) var portrait_parallax := 2.5

@export_group("光影")
@export_range(0.0, 1.5, 0.01) var key_strength := 0.34
@export var key_color := Color("#d9efff")
@export_range(0.0, 1.5, 0.01) var rim_strength := 0.36
@export_range(0.0, 1.5, 0.01) var metal_highlight := 0.58
@export_range(0.0, 1.3, 0.01) var silk_transmission := 0.52
@export_range(0.0, 2.0, 0.01) var background_band_speed := 0.27
@export_range(0.0, 1.0, 0.01) var background_particle_density := 0.14

@export_group("菜单")
@export var next_scene: PackedScene
@export var editor_preview := true
@export var show_menu := true
@export var stable_menu_pacing := true

var stage: Control
var artwork: Node2D
var menu: Control
var settings_panel: Panel
var selected: Control
var buttons: Array[Button] = []
var markers: Array[ColorRect] = []
var background: ShaderMaterial
var body_light: ShaderMaterial
var sleeve_light: ShaderMaterial
var ribbon: MeshInstance2D
var ribbon_light: ShaderMaterial
var chains: Array[RefCounted] = []
var chain_materials: Array[ShaderMaterial] = []
var reduced_motion := false
var clock := 0.0
var accumulator := 0.0
var gaze := Vector2.ZERO
var pointing := Vector2.ZERO
var previous_pointer := Vector2.ZERO
var last_pointer_move := -100.0
var blink_at := 4.1
var blink := 0.0
var rng := RandomNumberGenerator.new()
var face_font := SystemFont.new()
var transitioning := false
var camera_limit := Rect2(Vector2.ZERO, ART)
var saved_vsync := -1
var saved_frame_limit := 0


func _ready() -> void:
	if not Engine.is_editor_hint() and stable_menu_pacing:
		saved_vsync = DisplayServer.window_get_vsync_mode()
		saved_frame_limit = Engine.max_fps
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = mini(saved_frame_limit, 60) if saved_frame_limit > 0 else 60
	face_font.font_names = PackedStringArray(["SimSun", "STSong", "Noto Serif CJK SC", "Microsoft YaHei"])
	rng.seed = 95286
	var matte := ColorRect.new()
	matte.color = Color("#121b24")
	matte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(matte)
	matte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage = Control.new()
	stage.size = ART
	stage.clip_contents = true
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	build_art()
	build_ui()
	resized.connect(fit_stage)
	fit_stage()
	selected = buttons[0]


func _exit_tree() -> void:
	if saved_vsync >= 0:
		DisplayServer.window_set_vsync_mode(saved_vsync)
		Engine.max_fps = saved_frame_limit


func fit_stage() -> void:
	if not is_instance_valid(stage):
		return
	var ratio := maxf(.001, minf(size.y / ART.y, size.x / 1450.0))
	stage.scale = Vector2.ONE * ratio
	var space := size - ART * ratio
	stage.position = Vector2(maxf(space.x, 0.0), space.y) * 0.5


func build_art() -> void:
	background = ShaderMaterial.new()
	background.shader = STAGE_SHADER
	add_image(stage, "stage_sleeve_repair.png", background)
	artwork = Node2D.new()
	stage.add_child(artwork)
	body_light = portrait_material(false)
	sleeve_light = portrait_material(true)
	add_mesh("portrait_eyes_clean.png", body_light)
	ribbon_light = ShaderMaterial.new()
	ribbon_light.shader = SILK_SHADER
	ribbon_light.set_shader_parameter("fabric", false)
	ribbon = SilkRibbon.new()
	ribbon.texture = load(FOLDER + "sleeve_air_repaired.png")
	ribbon.material = ribbon_light
	ribbon.call("build")
	artwork.add_child(ribbon)
	add_mesh("sleeve_face.png", sleeve_light)
	add_chain("ornament_0.png", [Vector2(927,346),Vector2(900,357),Vector2(875,371),Vector2(849,380),Vector2(812,384)], 1.1, 1.3, false, 32.0)
	add_chain("ornament_1.png", [Vector2(1066,414),Vector2(1058,438),Vector2(1043,463),Vector2(1026,483),Vector2(1010,497)], 2.1, 1.12, false, 26.0)
	add_chain("ornament_2.png", [Vector2(1430,283),Vector2(1431,302),Vector2(1430,323),Vector2(1428,346)], 3.7, 1.65, false, 21.0)
	add_chain("ornament_3.png", [Vector2(1526,510),Vector2(1540,531),Vector2(1552,557),Vector2(1569,587),Vector2(1585,603)], 4.7, 1.8, false, 32.0)
	add_chain("ornament_4.png", [Vector2(1003,226),Vector2(985,254),Vector2(966,276),Vector2(947,286),Vector2(909,276)], 5.2, 2.1, false, 25.0)


func portrait_material(silk: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = PORTRAIT_SHADER
	material.set_shader_parameter("surface_mask", load(FOLDER + "surface_mask.png"))
	material.set_shader_parameter("is_silk", silk)
	if not silk:
		material.set_shader_parameter("portrait_source", load(FOLDER + "portrait_eyes_clean.png"))
		material.set_shader_parameter("eye_apertures", load(FOLDER + "eye_apertures.png"))
		material.set_shader_parameter("iris_left", load(FOLDER + "iris_left.png"))
		material.set_shader_parameter("iris_right", load(FOLDER + "iris_right.png"))
	return material


func add_image(parent: Node, file_name: String, material: Material = null) -> TextureRect:
	var layer := TextureRect.new()
	layer.texture = load(FOLDER + file_name)
	layer.size = ART
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.material = material
	parent.add_child(layer)
	return layer


func make_grid(bounds: Rect2, columns: int, rows: int) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in range(rows + 1):
		for x in range(columns + 1):
			var at := bounds.position + bounds.size * Vector2(x, y) / Vector2(columns, rows)
			surface.set_uv(at / ART)
			surface.add_vertex(Vector3(at.x, at.y, 0))
	for y in range(rows):
		for x in range(columns):
			var top := x + y * (columns + 1)
			var bottom := top + columns + 1
			for index: int in [top, top + 1, bottom + 1, top, bottom + 1, bottom]:
				surface.add_index(index)
	return surface.commit()


func add_chain(file_name: String, points: Array, variation: float, weight: float, silk: bool, reach: float) -> void:
	var chain := WindChain.new(PackedVector2Array(points), variation, weight)
	var material := ShaderMaterial.new()
	material.shader = SILK_SHADER
	material.set_shader_parameter("anchors", chain.shader_anchors())
	material.set_shader_parameter("point_count", points.size())
	material.set_shader_parameter("influence", reach)
	material.set_shader_parameter("fabric", silk)
	add_mesh(file_name, material)
	chains.append(chain)
	chain_materials.append(material)


func add_mesh(file_name: String, material: ShaderMaterial) -> void:
	var layer := MeshInstance2D.new()
	var texture := load(FOLDER + file_name) as Texture2D
	var used := Rect2(texture.get_image().get_used_rect()).grow(2)
	var detail := 24.0
	if material.shader == PORTRAIT_SHADER:
		used.end.y = ART.y + 24.0
		detail = 15.0
	layer.mesh = make_grid(used, maxi(6, ceili(used.size.x / detail)), maxi(6, ceili(used.size.y / detail)))
	layer.texture = texture
	layer.material = material
	artwork.add_child(layer)


func _process(delta: float) -> void:
	if not is_instance_valid(stage):
		return
	menu.visible = show_menu
	if Engine.is_editor_hint() and not editor_preview:
		return
	clock += delta
	var strength := 0.22 if reduced_motion else 1.0
	aim_eyes(delta, strength)
	advance_cloth(delta, strength)
	var breathe := (sin(clock * 1.43) * .72 + sin(clock * .61) * .28) * breathing_amplitude * strength
	artwork.position = pointing * portrait_parallax * strength + Vector2(sin(clock * .83) * .47, -breathe)
	background.set_shader_parameter("phase", clock)
	background.set_shader_parameter("parallax", -pointing * strength)
	background.set_shader_parameter("band_speed", background_band_speed * strength)
	background.set_shader_parameter("density", background_particle_density)
	for material in [body_light, sleeve_light]:
		material.set_shader_parameter("phase", clock)
		material.set_shader_parameter("lower_sleeve_strength", lower_sleeve_amplitude * strength * clampf(wind_strength / 109.0, 0.0, 1.5))
		material.set_shader_parameter("lower_sleeve_speed", wind_change_speed)
		material.set_shader_parameter("gaze", gaze)
		material.set_shader_parameter("blink", blink)
		material.set_shader_parameter("breath", breathe)
		material.set_shader_parameter("key_tint", key_color)
		material.set_shader_parameter("key_power", key_strength)
		material.set_shader_parameter("rim_power", rim_strength)
		material.set_shader_parameter("metallic", metal_highlight)
		material.set_shader_parameter("silk_transmission", silk_transmission)
	for index in range(buttons.size()):
		var hot := buttons[index] == selected
		var desired := 1.0 if hot else .63
		buttons[index].modulate.a = lerpf(buttons[index].modulate.a, desired, 1.0 - exp(-delta * 11.0))
		markers[index].modulate.a = lerpf(markers[index].modulate.a, 1.0 if hot else 0.0, 1.0 - exp(-delta * 13.0))


func aim_eyes(delta: float, strength: float) -> void:
	var pointer := stage.get_global_transform_with_canvas().affine_inverse() * get_viewport().get_mouse_position()
	var interactive := not Engine.is_editor_hint() and get_window().has_focus() and camera_limit.has_point(pointer)
	apply_gaze(delta, pointer, interactive, strength)
	update_blink()


func apply_gaze(delta: float, pointer: Vector2, interactive: bool, strength: float) -> void:
	var pointer_speed := (pointer - previous_pointer).length() / maxf(delta, 0.001)
	if interactive and pointer.distance_to(previous_pointer) > 0.7:
		last_pointer_move = clock
	previous_pointer = pointer
	var active := interactive and clock - last_pointer_move < 4.0
	var desired := ((pointer - Vector2(1180, 346)) / Vector2(554, 434)).limit_length() if active else Vector2.ZERO
	var speed := eye_speed * (1.45 if pointer_speed > 1550 and active else 1.0)
	var bounds := max_gaze.clamp(Vector2.ZERO, Vector2(7.4, 3.25))
	gaze = gaze.lerp(desired * bounds * strength, 1.0 - exp(-delta * speed))
	var view := ((pointer - ART * .5) / (ART * .5)).clamp(-Vector2.ONE, Vector2.ONE) if interactive else Vector2.ZERO
	pointing = pointing.lerp(view, 1.0 - exp(-delta * 4.9))


func update_blink() -> void:
	var age := clock - blink_at
	blink = smoothstep(0, .065, age) * (1.0 - smoothstep(.080, .185, age))
	if age > .21:
		blink_at = clock + rng.randf_range(minf(blink_interval.x, blink_interval.y), maxf(blink_interval.x, blink_interval.y))


func advance_cloth(delta: float, strength: float) -> void:
	accumulator = minf(accumulator + delta, STEP * 7.0)
	while accumulator >= STEP:
		var sim_time := clock - accumulator
		var variation := (sin(sim_time * wind_change_speed * 1.41) + .52 * sin(sim_time * wind_change_speed * 2.73 + 1.2)) * .24
		var air := wind_direction.normalized().rotated(variation * .41) * wind_strength * (0.77 + variation) * strength
		ribbon.call("step", STEP, sim_time, air, wind_change_speed, sleeve_softness, sleeve_gravity,
			sleeve_damping, sleeve_tip_amplitude * strength, constraint_strength)
		for index in range(chains.size()):
			var chain = chains[index]
			var inertia := maxf(pendant_inertia, .15)
			chain.step(STEP, air * .41 / inertia, sim_time,
				.30, sleeve_gravity, sleeve_damping / inertia,
				tassel_amplitude * strength, constraint_strength,
				wind_change_speed)
		accumulator -= STEP
	var alpha := accumulator / STEP
	ribbon.call("render_pose", alpha, clock, strength)
	ribbon_light.set_shader_parameter("phase", clock)
	ribbon_light.set_shader_parameter("transmission", silk_transmission)
	ribbon_light.set_shader_parameter("shine", rim_strength)
	for index in range(chains.size()):
		var material := chain_materials[index]
		material.set_shader_parameter("movement", chains[index].shader_movement(alpha))
		material.set_shader_parameter("phase", clock)
		material.set_shader_parameter("transmission", .14)
		material.set_shader_parameter("shine", metal_highlight)


func build_ui() -> void:
	menu = Control.new()
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(menu)
	add_image(menu, "title.png")
	var callbacks: Array[Callable] = [begin, show_settings, quit_game]
	var labels := ["启 幕", "设 置", "退 出"]
	for index in range(labels.size()):
		var y: float = [539.0, 605.0, 665.0][index]
		var button := add_button(menu, labels[index], Vector2(108, y), Vector2(108, 53), callbacks[index])
		button.mouse_entered.connect(select_button.bind(button))
		button.focus_entered.connect(select_button.bind(button))
		button.modulate.a = 1.0 if index == 0 else .63
		buttons.append(button)
		var marker := ColorRect.new()
		marker.position = Vector2(94, y + 11)
		marker.size = Vector2(2, 29)
		marker.color = ICE
		marker.modulate.a = 1.0 if index == 0 else 0.0
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		menu.add_child(marker)
		markers.append(marker)
	build_settings()


func add_button(parent: Control, caption: String, at: Vector2, dimensions: Vector2, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.position = at
	button.size = dimensions
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.flat = true
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", face_font)
	button.add_theme_font_size_override("font_size", 31)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, SILVER)
	var clear := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, clear)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func select_button(button: Button) -> void:
	selected = button


func build_settings() -> void:
	settings_panel = Panel.new()
	settings_panel.position = Vector2(81, 533)
	settings_panel.size = Vector2(268, 172)
	var look := StyleBoxFlat.new()
	look.bg_color = Color("#111d26")
	look.border_color = Color("#49727d")
	look.border_width_left = 2
	settings_panel.add_theme_stylebox_override("panel", look)
	menu.add_child(settings_panel)
	var switch := CheckButton.new()
	switch.text = "减弱动态效果"
	switch.position = Vector2(17, 23)
	switch.add_theme_font_override("font", face_font)
	switch.add_theme_font_size_override("font_size", 23)
	switch.toggled.connect(func(enabled: bool): reduced_motion = enabled)
	settings_panel.add_child(switch)
	add_button(settings_panel, "返回", Vector2(20, 95), Vector2(105, 47), close_settings)
	settings_panel.hide()


func show_settings() -> void:
	if Engine.is_editor_hint():
		return
	for button in buttons:
		button.hide()
	for marker in markers:
		marker.hide()
	settings_panel.show()


func close_settings() -> void:
	settings_panel.hide()
	for button in buttons:
		button.show()
	for marker in markers:
		marker.show()
	buttons[1].grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not Engine.is_editor_hint() and settings_panel.visible and event.is_action_pressed("ui_cancel"):
		close_settings()
		get_viewport().set_input_as_handled()


func begin() -> void:
	if Engine.is_editor_hint() or transitioning:
		return
	transitioning = true
	var fade := ColorRect.new()
	fade.size = ART
	fade.color = Color(0, 0, 0, 0)
	stage.add_child(fade)
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, .55)
	await tween.finished
	if next_scene:
		get_tree().change_scene_to_packed(next_scene)
	else:
		fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var restore := create_tween()
		restore.tween_property(fade, "color:a", 0.0, .5)
		await restore.finished
		fade.queue_free()
		transitioning = false


func quit_game() -> void:
	if not Engine.is_editor_hint():
		get_tree().quit()
