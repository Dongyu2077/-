extends Node

signal advance_requested

const DESKTOP := preload("res://Desktop.tscn")
const Crawl := preload("PixelCrawl.gd")
const DESK_OFFSET := Vector2(64, 0)
const DESK_SCALE := 0.96
const DESK_SIZE := Vector2(1200, 750)
const DESK_UNIT := Vector2(1280, 720)
const SCREEN_SIZE := Vector2(10.24, 5.76)

const ICON_AUDIO := [
	preload("res://transitions/ride.wav"),
	preload("res://transitions/dash.wav"),
	preload("res://transitions/liftoff.wav"),
]
var action_audio := AudioStreamPlayer.new()
var theater: Node3D
var screen: MeshInstance3D
var desk: Control
var pixel_stage: Control
var blackout: ColorRect
var interface: CanvasLayer
var dialogue: Panel
var speaker: Label
var line: Label
var advance: Button
var bird_card: Button
var ship_card: Button
var focus_button: Button
var awaiting_line := false
var ready_to_enter := false
var entering_game := false
var after_chase := false
var camera_mix := 0.0
var establishing_distance := 0.0
var console_mix := 0.0
var screen_pan := 0.0
var escape_pan := 0.0
var gaze_clock := 0.0
var gaze_sway := 0.0
var font := SystemFont.new()


func start(scene: Node3D, projection: MeshInstance3D, surface: SubViewport, returning_from_chase: bool) -> void:
	add_child(action_audio)
	theater = scene
	screen = projection
	after_chase = returning_from_chase
	font.font_names = PackedStringArray(["Microsoft YaHei UI", "Noto Sans CJK SC", "Microsoft YaHei"])
	surface.gui_disable_input = true
	surface.size_2d_override = Vector2i(DESK_UNIT)
	surface.size_2d_override_stretch = true
	surface.size = Vector2i(DESK_UNIT * 1.5)
	build_desktop(surface)
	build_interface()
	if after_chase:
		run_after_chase()
	else:
		run_sequence()


func _process(delta: float) -> void:
	gaze_clock += delta
	if ready_to_enter and not entering_game:
		pixel_stage.hovered = target_hit(get_viewport().get_mouse_position()) or focus_button.has_focus()


func build_desktop(surface: SubViewport) -> void:
	blackout = ColorRect.new()
	blackout.color = Color("#020306")
	blackout.size = DESK_UNIT
	blackout.hide()
	surface.add_child(blackout)
	desk = DESKTOP.instantiate() as Control
	desk.name = "ComputerProjection"
	desk.position = DESK_OFFSET
	desk.size = DESK_SIZE
	desk.scale = Vector2.ONE * DESK_SCALE
	desk.hide()
	surface.add_child(desk)
	pixel_stage = Crawl.new()
	pixel_stage.size = DESK_SIZE
	pixel_stage.from_bird = after_chase
	desk.add_child(pixel_stage)
	for control in desk.get_children():
		if control is Button and control.tooltip_text == "打开 flabby bird":
			bird_card = control
			pixel_stage.bird = Rect2(control.position, control.size)
			control.get_node("ShortcutArtwork").z_index = 2
		elif control is Button and control.tooltip_text == "打开 飞船":
			ship_card = control
			pixel_stage.ship = Rect2(control.position, control.size)
			if after_chase:
				control.get_node("ShortcutArtwork").z_index = 2
		elif control is Button and control.tooltip_text == "查看工作台使用说明":
			pixel_stage.archive = Rect2(control.position, control.size)
			pixel_stage.folder_front = control.get_node("ShortcutArtwork/FolderLip")
			if theater.get("after_ship"):
				control.get_node("ShortcutArtwork").z_index = 3
			for child in control.get_children():
				if child is Label and child.text == "修复档案":
					child.text = "修复资料文件"
					child.add_theme_font_size_override("font_size", 15)


func animate_desktop_bow() -> void:
	var art := ship_card.get_node("ShortcutArtwork") as Control
	art.remove_meta("empty")
	art.queue_redraw()
	screen_pan = 0.0
	gaze_sway = 1.0
	await get_tree().create_timer(0.85).timeout
	var camera_move := create_tween()
	camera_move.tween_property(self, "console_mix", 1.0, 0.85).set_trans(Tween.TRANS_SINE)
	await camera_move.finished
	var studio := theater.get_node("RestorationStudio") as Node3D
	var actor := preload("res://scenes/theater_intro/ScreenRunner.gd").new()
	studio.add_child(actor)
	var glance := create_tween()
	glance.tween_interval(2.62)
	glance.tween_property(self, "screen_pan", 1.0, 0.96).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	glance.tween_interval(1.5)
	glance.tween_property(self, "screen_pan", 1.17, 0.86).set_trans(Tween.TRANS_SINE)
	glance.tween_interval(0.32)
	glance.tween_property(self, "escape_pan", 1.0, 1.94).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await actor.perform(studio)
	actor.queue_free()
	var pull_back := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	pull_back.tween_property(self, "console_mix", 0.0, 1.05)
	pull_back.tween_property(self, "camera_mix", 0.0, 1.05)
	await pull_back.finished
	gaze_sway = 0.0
	var flicker: Tween = studio.start_fault_loop()
	await flicker.loop_finished
	desk.hide()
	theater.desktop_escape_finished.emit()


func build_interface() -> void:
	interface = CanvasLayer.new()
	interface.layer = 5
	add_child(interface)
	dialogue = Panel.new()
	interface.add_child(dialogue)
	dialogue.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	dialogue.offset_left = 36
	dialogue.offset_right = -36
	dialogue.offset_top = -132
	dialogue.offset_bottom = -24
	dialogue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.024, 0.045, 0.078, 0.96)
	panel.border_color = Color("#67a9c0")
	panel.border_width_left = 2
	panel.border_width_top = 1
	dialogue.add_theme_stylebox_override("panel", panel)
	speaker = dialogue_label("我", 16, Color("#97ddeb"))
	speaker.position = Vector2(22, 13)
	line = dialogue_label("", 23, Color("#edf2fc"))
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 22
	line.offset_top = 39
	line.offset_right = -148
	line.offset_bottom = -8
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	advance = Button.new()
	dialogue.add_child(advance)
	advance.text = "继续"
	advance.add_theme_font_override("font", font)
	advance.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	advance.offset_left = -119
	advance.offset_top = -45
	advance.offset_right = -19
	advance.offset_bottom = -14
	advance.pressed.connect(next_line)
	dialogue.hide()
	focus_button = Button.new()
	interface.add_child(focus_button)
	focus_button.text = "进入飞船" if after_chase else "进入 flabby bird"
	focus_button.add_theme_font_override("font", font)
	focus_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	focus_button.offset_left = 37
	focus_button.offset_right = 233
	focus_button.offset_top = -59
	focus_button.offset_bottom = -18
	focus_button.pressed.connect(enter_game)
	focus_button.hide()


func dialogue_label(value: String, font_size: int, tint: Color, parent: Control = dialogue) -> Label:
	var label := Label.new()
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)
	return label


func play_stage_exit() -> void:
	var reel := preload("res://scripts/show_reel.gd").new()
	var stage := Sprite2D.new()
	stage.centered = false
	stage.material = ShaderMaterial.new()
	stage.material.shader = preload("res://scripts/new_stage.gdshader")
	blackout.show()
	blackout.add_child(stage)
	theater.get("player").paused = true
	var projection := screen.material_override as ShaderMaterial
	var last_frame: int = reel.tables[1].size() - 2
	# Use the final wide shot even when the player skips from the puzzle.
	var first_frame := last_frame - 58
	reel.wide(first_frame, stage)
	stage.scale = DESK_UNIT / stage.texture.get_size()
	projection.set_shader_parameter("court_feed", true)
	establishing_distance = 17.0
	theater.update_camera()
	var veil := ColorRect.new()
	veil.color = Color.BLACK
	interface.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var reveal := veil.create_tween()
	reveal.tween_property(veil, "modulate:a", 0.0, 0.48)
	reveal.tween_callback(veil.queue_free)
	const WIDE_HOLD := 1.1
	const PUSH_IN := 3.0
	const SIGNAL_DELAY := WIDE_HOLD + PUSH_IN + 0.65
	const STATIC_DURATION := 1.15
	var motion := create_tween().set_parallel()
	motion.tween_method(func(frame: float): reel.wide(frame, stage),
		float(first_frame), float(last_frame), SIGNAL_DELAY + STATIC_DURATION)
	motion.tween_property(self, "establishing_distance", 0.0, PUSH_IN).set_delay(WIDE_HOLD).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	motion.tween_method(func(amount: float): projection.set_shader_parameter("interference", amount),
		0.0, 1.0, STATIC_DURATION).set_delay(SIGNAL_DELAY)
	await motion.finished
	stage.queue_free()
	projection.set_shader_parameter("court_feed", false)
	projection.set_shader_parameter("interference", 0.0)
	blackout.color = Color.BLACK
	await get_tree().create_timer(0.65).timeout
	await show_escape_warning()


func show_escape_warning() -> void:
	var alert := Panel.new()
	alert.size = Vector2(960, 288)
	alert.position = (DESK_UNIT - alert.size) * 0.5
	alert.pivot_offset = alert.size * 0.5
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#18090f")
	style.border_color = Color("#ed544c")
	style.set_border_width_all(3)
	style.border_width_top = 9
	alert.add_theme_stylebox_override("panel", style)
	blackout.add_child(alert)
	var heading := dialogue_label("警告", 64, Color("#ff6255"), alert)
	var message := dialogue_label("赵艳容逃脱到电脑屏幕中！", 58, Color("#fff2e5"), alert)
	for label in [heading, message]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size.x = alert.size.x
	heading.position.y = 35
	message.position.y = 156
	var popup := alert.create_tween()
	popup.tween_property(alert, "scale", Vector2.ONE, 0.24).from(Vector2(0.87, 0.87)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	popup.tween_interval(2.45)
	popup.tween_property(alert, "modulate:a", 0.0, 0.28)
	await popup.finished
	alert.queue_free()


func run_sequence() -> void:
	await play_stage_exit()
	await get_tree().create_timer(0.25).timeout
	desk.show()
	await get_tree().create_timer(0.32).timeout
	await show_line("这是...我的电脑界面 为什么会跳出来？")
	await change_zoom(1.0, 1.21)
	await animate_character(4.86)
	pixel_stage.progress = 1.0
	await icon_clip(0, bird_card)
	await get_tree().create_timer(0.20).timeout
	await show_line("她...她爬进去了！")
	await show_line("得追上她")
	await unlock_target()


func run_after_chase() -> void:
	blackout.show()
	desk.show()
	if not theater.get("after_ship"):
		var art := bird_card.get_node("ShortcutArtwork") as Control
		art.set_meta("empty", true)
		art.queue_redraw()
	await get_tree().create_timer(0.48).timeout
	await change_zoom(1.0, 1.11)
	if theater.get("after_ship"):
		await icon_clip(2, ship_card)
		await animate_desktop_bow()
		return
	await icon_clip(1, bird_card)
	play_action(preload("res://transitions/hop.wav"))
	var transfer := create_tween()
	transfer.tween_property(pixel_stage, "progress", 1.0, 1.89).from(0.38)
	await transfer.finished
	await get_tree().create_timer(0.18).timeout
	await show_line("又跑了？！")
	await show_line("得追上她")
	await unlock_target()


func play_action(clip: AudioStream) -> void:
	action_audio.stream = clip
	action_audio.play()


func animate_character(duration: float) -> void:
	play_action(preload("res://transitions/peek.wav"))
	var crawl := create_tween()
	crawl.tween_property(pixel_stage, "progress", 0.92, duration).from(0.0)
	await crawl.finished


func unlock_target() -> void:
	await change_zoom(0.0, 1.09)
	ready_to_enter = true
	pixel_stage.unlocked = true
	focus_button.show()


func show_line(value: String) -> void:
	line.text = value
	awaiting_line = true
	dialogue.show()
	advance.grab_focus()
	await advance_requested
	dialogue.hide()


func next_line() -> void:
	if not awaiting_line:
		return
	awaiting_line = false
	advance_requested.emit()


func change_zoom(value: float, duration: float) -> void:
	var motion := create_tween()
	motion.tween_property(self, "camera_mix", value, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await motion.finished


func apply_camera(camera: Camera3D, rest_target: Vector3) -> void:
	if establishing_distance > 0.0:
		camera.position += (camera.position - rest_target).normalized() * establishing_distance
		return
	if camera_mix < 0.001:
		return
	var focus := screen.to_global(Vector3(-3.6, 1.81 if after_chase else 1.25, 0))
	var close := focus + screen.global_basis.z.normalized() * 5.15 + Vector3(0.06, 0.08, 0)
	camera.position = camera.position.lerp(close, camera_mix)
	var look := rest_target.lerp(focus, camera_mix)
	if console_mix > 0.0:
		var studio := theater.get_node("RestorationStudio") as Node3D
		var pulse := sin(PI * minf(screen_pan, 1.0))
		var drift := sin(screen_pan * TAU * 1.4) * pulse
		var x := lerpf(-1.61, 2.53, screen_pan)
		var shift := Vector3(0.085 * drift, 0.055 * pulse - 0.026 * drift, 0.0)
		var eye := Vector3(x, 1.17, 3.57) + shift
		eye = eye.lerp(Vector3(5.72, 1.75, 2.36), escape_pan)
		camera.position = camera.position.lerp(studio.to_global(eye), console_mix)
		var gaze := Vector3(x, 0.04, -0.64) + shift * 0.43
		gaze = gaze.lerp(Vector3(8.35, -2.3, -6.25), escape_pan)
		gaze.y += 0.78 * sin(escape_pan * PI)
		look = look.lerp(studio.to_global(gaze), console_mix)
	if gaze_sway > 0.0:
		var subtle := Vector3(sin(gaze_clock * 5.7), sin(gaze_clock * 7.4 + 0.6), 0.0)
		var envelope := gaze_sway * maxf(camera_mix, console_mix)
		look += subtle * 0.024 * envelope
	camera.look_at(look)


func handle_input(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_accept") and awaiting_line:
		next_line()
		return true
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if awaiting_line:
			next_line()
			return true
		if ready_to_enter and target_hit(event.position):
			enter_game()
			return true
	return false


func target_hit(window_point: Vector2) -> bool:
	var target := ship_card if after_chase else bird_card
	if not is_instance_valid(target):
		return false
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var inverse := screen.global_transform.affine_inverse()
	var origin := inverse * camera.project_ray_origin(window_point)
	var direction := inverse.basis * camera.project_ray_normal(window_point)
	if absf(direction.z) < 0.0001:
		return false
	var distance := -origin.z / direction.z
	if distance < 0.0:
		return false
	var hit := origin + direction * distance
	var uv := Vector2(hit.x / SCREEN_SIZE.x + 0.5, 0.5 - hit.y / SCREEN_SIZE.y)
	return Rect2(target.position, target.size).has_point((uv * DESK_UNIT - DESK_OFFSET) / DESK_SCALE)


func enter_game() -> void:
	if not ready_to_enter or entering_game:
		return
	entering_game = true
	focus_button.hide()
	theater.call("enter_spaceship" if after_chase else "enter_flabby_bird")


func icon_clip(index: int, card: Button) -> void:
	var art := card.get_node("ShortcutArtwork") as Control
	var projection := screen.material_override as ShaderMaterial
	var center := DESK_OFFSET + (card.position + art.position + Vector2(36, 36)) * DESK_SCALE
	var atlas := load("res://transitions/atlas%d.png" % index) as Texture2D
	if atlas == null:
		return
	projection.set_shader_parameter("icon_center", center / DESK_UNIT)
	projection.set_shader_parameter("icon_movie", atlas)
	projection.set_shader_parameter("icon_frame", 0)
	art.hide()
	projection.set_shader_parameter("show_icon", true)
	play_action(ICON_AUDIO[index])
	var motion := create_tween()
	motion.tween_method(func(frame: float):
		projection.set_shader_parameter("icon_frame", mini(int(frame), 224))
	, 0.0, 225.0, 7.5)
	await motion.finished
	projection.set_shader_parameter("show_icon", false)
	projection.set_shader_parameter("icon_movie", null)
	if index == 1:
		art.remove_meta("empty")
	else:
		art.set_meta("empty", true)
	art.queue_redraw()
	art.show()


