extends Control

const SAVE_PATH := "user://shortcuts.cfg"
const INK := Color("#101d22")
const TEXT := Color("#e8efdf")
const MUTED := Color("#aab5cd")
const CYAN := Color("#5cebf3")
const PINK := Color("#f358b0")
const GAME_NAMES := ["flabby bird", "飞船"]
const GAME_COLORS := [Color("#e1ed9e"), Color("#b4d9ff")]

var typeface := SystemFont.new()
var config := ConfigFile.new()
var picker: FileDialog
var notification: Label
var clock: Label
var active_slot := 0
var elapsed := 0.0


func _ready() -> void:
	typeface.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC"])
	config.load(SAVE_PATH)
	add_label("复原室", Vector2(61, 702), 17, TEXT)
	notification = add_label("", Vector2(163, 703), 15, MUTED)
	clock = add_label("", Vector2(1119, 702), 16, TEXT)
	for slot in range(2):
		create_game_card(slot)
	create_archive()
	create_theater()
	picker = FileDialog.new()
	picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.use_native_dialog = true
	picker.filters = PackedStringArray(["*.exe ; Windows 游戏", "*.godot ; Godot 工程"])
	picker.file_selected.connect(bind_game)
	add_child(picker)
	update_clock()
	var timer := Timer.new()
	timer.wait_time = 1
	timer.autostart = true
	timer.timeout.connect(update_clock)
	add_child(timer)


func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()


func _draw() -> void:
	for row in range(75):
		var color := Color("#090c20").lerp(Color("#472858"), pow(float(row) / 74, 1.5))
		draw_rect(Rect2(0, row * 10, 1200, 10), color)
	draw_hologram()
	draw_city()
	draw_street()
	draw_rain()
	draw_rect(Rect2(0, 0, 154, 687), Color(0.025, 0.038, 0.10, 0.66))
	draw_line(Vector2(154, 0), Vector2(154, 687), Color(0.36, 0.92, 0.95, 0.17))
	draw_rect(Rect2(0, 687, 1200, 63), Color("#0c1023"))
	draw_line(Vector2(0, 687), Vector2(1200, 687), Color("#344462"))
	draw_line(Vector2(26, 687), Vector2(148, 687), CYAN, 1)
	for row in range(2):
		for column in range(2):
			draw_rect(Rect2(34 + column * 7, 710 + row * 7, 5, 5), CYAN)


func draw_hologram() -> void:
	var center := Vector2(760, 257)
	for ring in range(20, 0, -1):
		draw_circle(center, 124 + ring * 6, Color(0.98, 0.22, 0.61, 0.012), true, -1, true)
	for offset in range(-132, 133, 3):
		var span := sqrt(132.0 * 132.0 - float(offset * offset))
		var depth := (offset + 132.0) / 264.0
		var color := Color("#ffd195").lerp(PINK, depth)
		color.a = 0.44 + 0.48 * pow(0.5 + 0.5 * sin(offset * 0.17 - elapsed * 3.1), 3)
		draw_line(center + Vector2(-span, offset), center + Vector2(span, offset), color, 2)
	draw_arc(center, 154, elapsed * 0.2, elapsed * 0.2 + TAU * 0.72, 96, Color(0.44, 0.75, 1.0, 0.32), 1, true)
	draw_arc(center, 172, -elapsed * 0.15, -elapsed * 0.15 + TAU * 0.48, 96, Color(1.0, 0.42, 0.72, 0.42), 1, true)


func draw_city() -> void:
	for index in range(36):
		var x := index * 35 - 12
		var height := 43 + (index * 59 % 126)
		var top := 472 - height
		draw_rect(Rect2(x, top, 27, height), Color("#24203b"))
		draw_rect(Rect2(x + 7, top - 7, 14, 7), Color("#24203b"))
		for row in range(3, height - 4, 11):
			if (index * 7 + row) % 5 < 2:
				draw_rect(Rect2(x + 6, top + row, 3, 2), Color("#6f496b"))
	var towers := [
		Rect2(127, 229, 95, 296), Rect2(228, 158, 102, 365), Rect2(339, 279, 74, 238),
		Rect2(420, 311, 78, 200), Rect2(505, 375, 71, 134), Rect2(587, 406, 64, 95),
		Rect2(840, 399, 57, 104), Rect2(905, 333, 69, 178), Rect2(984, 246, 84, 279),
		Rect2(1079, 149, 94, 396), Rect2(1179, 290, 66, 254)
	]
	for index in range(towers.size()):
		draw_tower(towers[index], index)


func draw_tower(tower: Rect2, index: int) -> void:
	var top := tower.position
	var width := tower.size.x
	var height := tower.size.y
	var accent := CYAN if index % 3 == 1 else PINK
	draw_rect(Rect2(top + Vector2(width * 0.18, -15), Vector2(width * 0.66, 15)), Color("#14172c"))
	draw_line(top + Vector2(width * 0.63, -34), top + Vector2(width * 0.63, -15), Color("#414965"), 2)
	var pulse := 0.61 + 0.3 * sin(elapsed * 1.9 + index * 2.1)
	draw_circle(top + Vector2(width * 0.63, -34), 2, Color(accent, pulse))
	draw_rect(tower, Color("#111426"))
	draw_rect(Rect2(top + Vector2(width * 0.73, 0), Vector2(width * 0.27, height)), Color("#1d1b34"))
	draw_line(top, top + Vector2(width, 0), Color(accent, 0.58), 2)
	draw_line(top + Vector2(width - 2, 2), top + Vector2(width - 2, height), Color(accent, 0.24), 2)
	for row in range(10, int(height) - 6, 15):
		for column in range(8, int(width) - 8, 11):
			var pattern := (row * 7 + column * 13 + index * 29) % 17
			if pattern < 10:
				var glow := 0.11 + 0.045 * pattern + 0.06 * sin(elapsed * 1.6 + row + column)
				draw_rect(Rect2(top + Vector2(column, row), Vector2(5, 6)), Color(accent, glow))
	if index % 3 == 1:
		var sign := top + Vector2(width - 15, 29)
		draw_rect(Rect2(sign - Vector2(5, 4), Vector2(15, 75)), Color(accent, 0.12))
		draw_rect(Rect2(sign, Vector2(4, 64)), Color(accent, pulse))
		draw_rect(Rect2(sign + Vector2(7, 8), Vector2(2, 48)), Color(accent, 0.31))


func draw_street() -> void:
	var horizon := Vector2(746, 492)
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, 558), horizon - Vector2(70, 0), horizon + Vector2(65, 0),
		Vector2(1200, 560), Vector2(1200, 687), Vector2(0, 687)
	]), Color("#111225"))
	for column in range(12):
		var end := Vector2(column * 151 - 260, 687)
		var origin := horizon + Vector2((column - 6) * 7, 0)
		draw_line(origin, end, Color(0.56, 0.37, 0.73, 0.28), 1, true)
		for trail in range(3):
			var distance := fposmod(elapsed * (0.52 + column * 0.027) + trail / 3.0 + column * 0.19, 1)
			var start := origin.lerp(end, distance * distance)
			var finish := origin.lerp(end, minf(1, distance * distance + 0.095))
			var color := CYAN if column % 2 == 0 else PINK
			draw_line(start, finish, Color(color, 0.12), 8 * distance + 1, true)
			draw_line(start, finish, Color(color, 0.24 + distance * 0.48), 2, true)
	for row in range(1, 18):
		var depth := pow(row / 18.0, 2.2)
		var y := lerpf(horizon.y, 687, depth)
		var span := lerpf(42, 985, depth)
		draw_line(Vector2(horizon.x - span, y), Vector2(horizon.x + span, y), Color(0.55, 0.37, 0.75, 0.23), 1)


func draw_rain() -> void:
	for index in range(145):
		var speed := 143.0 + (index * 39 % 244)
		var x := fposmod(index * 347.0 - elapsed * speed * 0.17, 1230)
		var y := fposmod(index * 211.0 + elapsed * speed, 724)
		var length := 5.0 + (index * 7 % 24)
		var opacity := 0.08 + (index % 7) * 0.018
		draw_line(Vector2(x, y), Vector2(x - length * 0.17, y + length), Color(0.63, 0.82, 1.0, opacity), 1, true)


func add_label(value: String, at: Vector2, font_size: int, color: Color, parent: Control = self) -> Label:
	var label := Label.new()
	label.position = at
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", typeface)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func create_game_card(slot: int) -> void:
	var card := create_icon_button(slot, GAME_NAMES[slot])
	card.tooltip_text = "打开 " + GAME_NAMES[slot]
	card.pressed.connect(open_game.bind(slot))
	if slot != 0:
		card.gui_input.connect(game_icon_input.bind(slot))
	var icon := Control.new()
	icon.name = "ShortcutArtwork"
	icon.position = Vector2(21, 8)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(icon)
	icon.draw.connect(draw_game_icon.bind(icon, slot))


func create_icon_button(slot: int, caption: String) -> Button:
	var button := Button.new()
	button.position = Vector2(24, 27 + 117 * slot)
	button.size = Vector2(115, 108)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal", card_style(Color.TRANSPARENT, Color.TRANSPARENT))
	button.add_theme_stylebox_override("hover", card_style(Color("#202842"), Color(CYAN, 0.56)))
	button.add_theme_stylebox_override("pressed", card_style(Color("#272441"), PINK))
	button.add_theme_stylebox_override("focus", card_style(Color.TRANSPARENT, CYAN))
	add_child(button)
	var caption_label := add_label(caption, Vector2(0, 84), 16, TEXT, button)
	caption_label.size.x = button.size.x
	caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption_label.add_theme_color_override("font_shadow_color", Color("#10152d"))
	caption_label.add_theme_constant_override("shadow_offset_y", 2)
	return button


func create_archive() -> void:
	var folder := create_icon_button(2, "修复档案")
	folder.tooltip_text = "查看工作台使用说明"
	var icon := Control.new()
	icon.name = "ShortcutArtwork"
	icon.position = Vector2(24, 18)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	folder.add_child(icon)
	icon.draw.connect(draw_folder.bind(icon))
	var lip := Control.new()
	lip.name = "FolderLip"
	lip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.add_child(lip)
	lip.draw.connect(draw_folder_lip.bind(lip))
	var archive := AcceptDialog.new()
	archive.title = "修复档案"
	archive.dialog_text = "单击 flabby bird 进入《霓月追影》，单击「飞船」进入《宇宙锋 · 追光》。\n\n右键单击「飞船」可以绑定另一个游戏。"
	archive.add_theme_font_override("font", typeface)
	add_child(archive)
	folder.pressed.connect(archive.popup_centered.bind(Vector2i(420, 160)))


func draw_folder(icon: Control) -> void:
	icon.draw_rect(Rect2(1, 2, 27, 13), Color("#d9aa67"))
	icon.draw_rect(Rect2(1, 11, 65, 44), Color("#d9aa67"))
	icon.draw_rect(Rect2(8, 15, 51, 30), Color("#f6ebc4"))


func draw_folder_lip(icon: Control) -> void:
	icon.draw_colored_polygon(PackedVector2Array([
		Vector2(1, 27), Vector2(67, 27), Vector2(62, 58), Vector2(5, 58)
	]), Color("#f0cb84"))


func create_theater() -> void:
	var entry := create_icon_button(3, "空中剧院")
	entry.tooltip_text = "打开空中剧院"
	entry.pressed.connect(func(): get_tree().change_scene_to_file("res://AerialTheater.tscn"))
	var icon := Control.new()
	icon.position = Vector2(20, 9)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	entry.add_child(icon)
	icon.draw.connect(draw_theater_icon.bind(icon))


func draw_theater_icon(icon: Control) -> void:
	icon.draw_rect(Rect2(2, 8, 70, 48), Color("#21233b"))
	icon.draw_rect(Rect2(5, 11, 64, 42), Color("#ffb457"), false, 2)
	icon.draw_rect(Rect2(10, 17, 54, 30), Color("#57354e"))
	icon.draw_colored_polygon(PackedVector2Array([
		Vector2(31, 23), Vector2(31, 41), Vector2(46, 32)
	]), CYAN)
	icon.draw_line(Vector2(19, 62), Vector2(55, 62), CYAN, 2)


func game_icon_input(event: InputEvent, slot: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		choose_game(slot)


func card_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	return style


const ICON_IDLE := [preload("res://transitions/bird_idle.png"), preload("res://transitions/ship_idle.png")]
const ICON_EMPTY := [preload("res://transitions/bird_empty.png"), preload("res://transitions/ship_empty.png")]

func draw_game_icon(icon: Control, slot: int) -> void:
	var artwork: Texture2D = ICON_EMPTY[slot] if icon.has_meta("empty") else ICON_IDLE[slot]
	icon.draw_texture_rect(artwork, Rect2(-1, -1, 74, 74), false)


func choose_game(slot: int) -> void:
	active_slot = slot
	picker.title = "绑定 " + GAME_NAMES[slot]
	picker.popup_centered_ratio(0.7)


func bind_game(path: String) -> void:
	var extension := path.get_extension().to_lower()
	if extension != "exe" and path.get_file() != "project.godot":
		notification.text = "请选择游戏的 .exe 或 project.godot"
		return
	config.set_value("games", str(active_slot), path)
	if config.save(SAVE_PATH) != OK:
		notification.text = "已绑定，本次可用。绑定设置未能保存。"
	else:
		notification.text = "已绑定  ·  " + path.get_file()


func game_path(slot: int) -> String:
	return str(config.get_value("games", str(slot), ""))


func open_game(slot: int) -> void:
	if slot == 0:
		get_tree().change_scene_to_file("res://scenes/theater_intro/MoonChaseBridge.tscn")
		return
	var path := game_path(slot)
	if path.is_empty():
		get_tree().change_scene_to_file("res://scenes/theater_intro/SpaceshipBridge.tscn")
		return
	if not FileAccess.file_exists(path):
		notification.text = "游戏文件已移动，请重新绑定。"
		choose_game(slot)
		return
	if path.get_file() == "project.godot" and not OS.has_feature("editor"):
		notification.text = "导出版工作台请绑定游戏的 .exe 文件。"
		choose_game(slot)
		return
	var result: int
	if path.get_file() == "project.godot":
		result = OS.create_process(OS.get_executable_path(), PackedStringArray(["--path", path.get_base_dir()]))
	else:
		result = OS.create_process(path, PackedStringArray())
	notification.text = "已启动  ·  " + GAME_NAMES[slot] if result > 0 else "启动失败，请检查游戏文件能否直接运行。"


func update_clock() -> void:
	clock.text = Time.get_time_string_from_system().left(5)
