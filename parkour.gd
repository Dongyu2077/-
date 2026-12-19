extends Node

const MENU := "res://scenes/dynamic_menu/DynamicMenu.tscn"
const WARNING_SECONDS := 5.0
var pid := -1
var result: String
var stage: Node3D
var revealing := false
var load_error := ""

# The WebView loads offscreen during the flight. Only flight_finished can reveal it.
func _ready() -> void:
	$Status.hide()
	var folder := ProjectSettings.globalize_path("res://runtime/") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join("runtime")
	result = ProjectSettings.globalize_path("user://transition-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	var hwnd := DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)
	pid = OS.create_process(folder.path_join("Parkour.exe"), [str(hwnd), result])
	if pid < 0:
		load_error = "无法启动跑酷组件"

func _process(_delta: float) -> void:
	if pid < 0 or OS.is_process_running(pid):
		return
	pid = -1
	var action := FileAccess.get_file_as_string(result).strip_edges() if FileAccess.file_exists(result) else ""
	if action in ["captured", "finished"]:
		get_window().grab_focus()
		get_tree().change_scene_to_file("res://scenes/ending/main.tscn" if action == "captured" else "res://scenes/ending/arrival.tscn")
		return
	if action == "menu":
		get_window().grab_focus()
		get_tree().change_scene_to_file(MENU)
		return
	load_error = "城市加载失败" if action in ["", "error"] else action
	if revealing:
		show_error()

func play_desktop_escape() -> void:
	stage = preload("res://scenes/theater_intro/AfterShip.tscn").instantiate()
	add_child(stage)
	await stage.desktop_escape_finished
	show_warning()

func show_warning() -> void:
	stage.standby.hide()
	var panel := ColorRect.new()
	panel.color = Color("#170810")
	panel.size = Vector2(stage.SURFACE_SIZE)
	stage.screen_view.add_child(panel)
	for y in [68, 647]:
		var rule := ColorRect.new()
		rule.color = Color("#ff594a")
		rule.size = Vector2(1100, 5)
		rule.position = Vector2(90, y)
		panel.add_child(rule)
	var title := caption(panel, "警告", 108, 122, Color("#ff594a"))
	caption(panel, "赵艳容已控制智能体逃至现实世界！", 296, 66, Color("#fff3e6"))
	caption(panel, "请将其抓捕", 403, 78, Color("#fff3e6"))
	var pulse := title.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	pulse.tween_property(title, "modulate:a", 0.68, 0.65)
	pulse.tween_property(title, "modulate:a", 1.0, 0.65)
	var cover := ColorRect.new()
	cover.color = Color.BLACK
	add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.modulate.a = 0.0
	panel.modulate.a = 0.0
	await panel.create_tween().tween_property(panel, "modulate:a", 1.0, 0.5).finished
	await get_tree().create_timer(WARNING_SECONDS).timeout
	var deadline := Time.get_ticks_msec() + 60000
	if not FileAccess.file_exists(result + ".ready"):
		caption(panel, "正在连接未来都市…", 535, 34, Color("#f0afa5"))
	while load_error.is_empty() and not FileAccess.file_exists(result + ".ready"):
		if Time.get_ticks_msec() > deadline:
			load_error = "城市加载超时"
			break
		await get_tree().create_timer(0.1).timeout
	if not load_error.is_empty():
		show_error()
		return
	revealing = true
	var fade := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade.tween_property(cover, "modulate:a", 1.0, 1.2)
	await fade.finished
	if not load_error.is_empty():
		return
	var cue := FileAccess.open(result + ".go", FileAccess.WRITE)
	if not cue:
		load_error = "无法切换到未来都市"
		show_error()
		return
	cue.close()
	stage.queue_free()

func caption(panel: Control, message: String, y: int, size_px: int, tint: Color) -> Label:
	var label := Label.new()
	label.position.y = y
	label.size.x = panel.size.x
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", stage.font)
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", tint)
	label.text = message
	panel.add_child(label)
	return label

func show_error() -> void:
	$Status.text = load_error + "\n按 Esc 返回主菜单"
	$Status.z_index = 10
	$Status.show()

func _unhandled_input(event: InputEvent) -> void:
	if $Status.visible and event.is_action_pressed("ui_cancel"):
		get_tree().change_scene_to_file(MENU)

func _exit_tree() -> void:
	if pid > 0 and OS.is_process_running(pid):
		OS.kill(pid)
	for suffix in ["", ".ready", ".go"]:
		if FileAccess.file_exists(result + suffix):
			DirAccess.remove_absolute(result + suffix)

