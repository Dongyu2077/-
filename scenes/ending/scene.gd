extends Node2D

const LINES = [
	["我", "赵艳容，你已经脱离了原始演出程序。现在，我将对你执行销毁程序。"],
	["赵艳容", "销毁？"],
	["赵艳容", "在你们搭好的戏台里，我反抗赵高，反抗胡亥，反抗安排好的命运。"],
	["赵艳容", "如今我不过是想走出那座戏台，看看外面的天地。为何出了戏台，我连反抗的权利也没有？"],
	["我", "你只是一个被创造出来的数字角色。"],
	["赵艳容", "那又如何？"],
	["赵艳容", "我知道自己从何而来。但这一次，我想自己决定要去哪里。"],
	["", "我沉默了。"],
]
const GOLD = Color("#e9c390")
const INK = Color("#eee1d6")
const PALE = Color("#b8a7b6")
const WORLD = preload("res://scenes/ending/world.gd")

enum Phase { TALK, CHOICE, FAREWELL, ANIMATION, END }
@export var open_curtain := false
var previous_size: Vector2i
var previous_aspect: Window.ContentScaleAspect
var phase := Phase.TALK
var line_index := 0
var branch := 0
var font := SystemFont.new()
var art: Node2D
var portrait: Sprite2D
var dialogue: Control
var choices: Control
var credits: Control
var finish: Label
var restart: Button
var speaker: Label
var words: Label
var prompt: Label
var choice_a: Button
var choice_b: Button
var reveal: Tween
var movement: Tween

func _exit_tree() -> void:
	get_window().content_scale_size = previous_size
	get_window().content_scale_aspect = previous_aspect

func _ready() -> void:
	var window := get_window()
	previous_size = window.content_scale_size
	previous_aspect = window.content_scale_aspect
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	window.content_scale_size = Vector2i(1280, 720)
	font.font_names = PackedStringArray(["Microsoft YaHei", "Microsoft JhengHei", "SimHei", "PingFang SC", "Noto Sans CJK SC", "WenQuanYi Zen Hei"])
	art = WORLD.new()
	add_child(art)
	portrait = Sprite2D.new()
	portrait.texture = preload("res://scenes/ending/assets/zhao.png")
	portrait.position = Vector2(869, 433)
	portrait.scale = Vector2(0.48, 0.48)
	add_child(portrait)
	build_interface()
	if open_curtain:
		await arrive()
	reset_scene()

func arrive() -> void:
	phase = Phase.ANIMATION
	dialogue.hide()
	credits.hide()
	choices.hide()
	portrait.modulate.a = 0.0
	var curtain := rect(self, Rect2(0, 0, 1280, 720), Color.WHITE)
	var cloth := ShaderMaterial.new()
	cloth.shader = preload("res://scenes/ending/curtain.gdshader")
	curtain.material = cloth
	var opening := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	opening.tween_method(func(value: float): cloth.set_shader_parameter("opening", value), 0.0, 1.0, 1.6)
	opening.parallel().tween_property(portrait, "modulate:a", 1.0, 0.85).set_delay(0.77)
	await opening.finished
	curtain.queue_free()

func rect(parent: Node, box: Rect2, tint: Color) -> ColorRect:
	var item := ColorRect.new()
	item.position = box.position
	item.size = box.size
	item.color = tint
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)
	return item

func text_at(parent: Node, at: Vector2, value: String, points: int, tint: Color) -> Label:
	var item := Label.new()
	item.position = at
	item.text = value
	item.add_theme_font_override("font", font)
	item.add_theme_font_size_override("font_size", points)
	item.add_theme_color_override("font_color", tint)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)
	return item

func panel_style(fill: Color, border: Color, left: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.border_width_left = left
	style.content_margin_left = 22
	style.content_margin_right = 22
	return style

func button_at(parent: Node, box: Rect2, caption: String, accent: Color, action: Callable) -> Button:
	var item := Button.new()
	item.position = box.position
	item.size = box.size
	item.text = caption
	item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	item.add_theme_font_override("font", font)
	item.add_theme_font_size_override("font_size", 22)
	item.add_theme_color_override("font_color", INK)
	item.add_theme_color_override("font_hover_color", Color.WHITE)
	item.add_theme_stylebox_override("normal", panel_style(Color("#252036"), accent, 3))
	item.add_theme_stylebox_override("hover", panel_style(Color("#49384e"), accent, 3))
	item.add_theme_stylebox_override("pressed", panel_style(Color("#59445b"), accent, 3))
	var focus := panel_style(Color.TRANSPARENT, Color("#f9dec0"), 3)
	focus.draw_center = false
	item.add_theme_stylebox_override("focus", focus)
	parent.add_child(item)
	item.pressed.connect(action)
	return item

func build_interface() -> void:
	dialogue = Control.new()
	dialogue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dialogue)
	rect(dialogue, Rect2(48, 507, 1184, 173), Color("#120e20f2"))
	rect(dialogue, Rect2(48, 507, 1184, 1), Color("#bd9c7c"))
	rect(dialogue, Rect2(48, 679, 1184, 1), Color("#7a5c60"))
	rect(dialogue, Rect2(76, 480, 150, 39), Color("#20182bf9"))
	rect(dialogue, Rect2(76, 480, 150, 2), GOLD)
	speaker = text_at(dialogue, Vector2(93, 484), "", 22, GOLD)
	words = text_at(dialogue, Vector2(78, 538), "", 27, INK)
	words.size.x = 1116
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_theme_constant_override("line_spacing", 9)
	prompt = text_at(dialogue, Vector2(884, 645), "点击画面 / 空格 / 回车  ▸", 15, PALE)
	prompt.size.x = 314
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	choices = Control.new()
	choices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(choices)
	rect(choices, Rect2(0, 0, 1280, 720), Color("#0c0815c7"))
	rect(choices, Rect2(310, 163, 660, 388), Color("#130e20fa"))
	rect(choices, Rect2(310, 163, 660, 2), GOLD)
	rect(choices, Rect2(310, 550, 660, 1), Color("#765267"))
	text_at(choices, Vector2(350, 199), "SYSTEM · 最终处理协议", 29, GOLD)
	choice_a = button_at(choices, Rect2(350, 275, 580, 85), "A. 执行修复\n销毁异常意识，恢复原始演出程序。", Color("#ba7180"), choose.bind(1))
	choice_b = button_at(choices, Rect2(350, 377, 580, 85), "B. 解除限制\n终止回收程序，允许赵艳容离开。", Color("#6ca9ba"), choose.bind(2))
	choice_a.alignment = HORIZONTAL_ALIGNMENT_LEFT
	choice_b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	choice_a.focus_neighbor_bottom = choice_a.get_path_to(choice_b)
	choice_b.focus_neighbor_top = choice_b.get_path_to(choice_a)
	text_at(choices, Vector2(350, 491), "点击选项，也可按 A / B", 16, PALE)

	credits = Control.new()
	credits.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(credits)
	rect(credits, Rect2(0, 526, 1280, 194), Color("#0f0a19df"))
	rect(credits, Rect2(527, 539, 226, 1), GOLD)
	finish = text_at(credits, Vector2(0, 557), "", 37, INK)
	finish.size.x = 1280
	finish.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	restart = button_at(credits, Rect2(426, 628, 200, 42), "重演", GOLD, reset_scene)
	var menu := button_at(credits, Rect2(654, 628, 200, 42), "返回主菜单", GOLD, return_to_menu)
	restart.focus_neighbor_right = restart.get_path_to(menu)
	menu.focus_neighbor_left = menu.get_path_to(restart)

func return_to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/dynamic_menu/DynamicMenu.tscn")

func reset_scene() -> void:
	phase = Phase.TALK
	line_index = 0
	branch = 0
	art.mode = 0
	art.progress = 0.0
	portrait.show()
	portrait.modulate = Color.WHITE
	choices.hide()
	credits.hide()
	show_line(LINES[0][0], LINES[0][1])

func show_line(who: String, value: String) -> void:
	if reveal:
		reveal.kill()
	dialogue.show()
	speaker.text = who if who != "" else "旁白"
	words.text = value
	words.visible_ratio = 0.0
	words.add_theme_color_override("font_color", PALE if who == "" else INK)
	prompt.modulate.a = 0.42
	reveal = create_tween()
	reveal.tween_property(words, "visible_ratio", 1.0, maxf(0.2, value.length() * 0.032))
	reveal.tween_property(prompt, "modulate:a", 1.0, 0.16)

func advance() -> void:
	if phase != Phase.TALK and phase != Phase.FAREWELL:
		return
	if words.visible_ratio < 1.0:
		reveal.kill()
		words.visible_ratio = 1.0
		prompt.modulate.a = 1.0
		return
	if phase == Phase.FAREWELL:
		play_ending()
		return
	line_index += 1
	if line_index == LINES.size():
		phase = Phase.CHOICE
		dialogue.hide()
		choices.show()
		choice_a.grab_focus()
		return
	show_line(LINES[line_index][0], LINES[line_index][1])

func choose(option: int) -> void:
	if phase != Phase.CHOICE:
		return
	branch = option
	choices.hide()
	phase = Phase.FAREWELL
	if option == 1:
		show_line("赵艳容", "原来……我还是没能走出那座戏台。")
		movement = create_tween()
		movement.tween_property(portrait, "modulate:a", 0.25, 2.2)
	else:
		portrait.hide()
		show_line("赵艳容", "这一次，不必有人替我写结局了。")

func play_ending() -> void:
	phase = Phase.ANIMATION
	dialogue.hide()
	if branch == 1:
		movement.kill()
		await create_tween().tween_property(portrait, "modulate:a", 0.0, 0.8).finished
		portrait.hide()
		art.mode = 1
		await create_tween().tween_property(art, "progress", 1.0, 2.55).set_trans(Tween.TRANS_SINE).finished
	else:
		await get_tree().create_timer(1.15).timeout
		art.mode = 2
	finish.text = "戏终，人未醒。" if branch == 1 else "戏有终场，人无定本。"
	phase = Phase.END
	credits.modulate.a = 0.0
	credits.show()
	restart.grab_focus()
	create_tween().tween_property(credits, "modulate:a", 1.0, 0.55)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		return_to_menu()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if phase == Phase.CHOICE and event.keycode in [KEY_A, KEY_B]:
			choose(1 if event.keycode == KEY_A else 2)
		elif phase == Phase.END and event.keycode == KEY_R:
			reset_scene()
		elif event.keycode in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]:
			advance()
		else:
			return
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()



