extends "res://scripts/opera.gd"

enum { MENU, FILM, OPERA, WON, ENCORE, PALACE }
var palace=preload("res://scripts/palace.gd").new()
var state = MENU
var film = VideoStreamPlayer.new()
const PROLOGUE = preload("res://scenes/dynamic_menu/prologue.ogv")
const OPENING_FILM = preload("res://assets/film.ogv")
var volume = .75
var skipped=false
var drag = -1
const ROWS=[234,302,389,451,513]
var saved_cursor = 0
var latency = 0.
var pref = ConfigFile.new()
var settings_changed=false


var previous_size: Vector2i
var previous_aspect: Window.ContentScaleAspect
var previous_volume: float
var previous_mute: bool
var previous_auto_quit: bool
var leaving_stage := false

func _ready():
	var window := get_window()
	previous_size = window.content_scale_size
	previous_aspect = window.content_scale_aspect
	previous_auto_quit = get_tree().auto_accept_quit
	previous_volume = AudioServer.get_bus_volume_db(0)
	previous_mute = AudioServer.is_bus_mute(0)
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	window.content_scale_size = Vector2i(FULL.size)
	setup()
	setup_drums()
	add_child(palace)
	palace.hide()
	front.z_index=8
	front.halo=halo
	front.brush=brush
	front.sans=sans
	front.digits=digits
	add_child(front)

	film.z_index = -1
	film.expand = true
	film.size = FULL.size
	film.finished.connect(finished)
	add_child(film)
	pref.load("user://settings.cfg")
	volume = pref.get_value("mix","volume",.75)
	offset = pref.get_value("mix","offset",0.)
	mix_volume()
	get_tree().auto_accept_quit=false
	var args=OS.get_cmdline_user_args()
	if "--choice" in args:entry_time=chart.choices[0][0]-1.8
	if "--decision" in args:entry_time=chart.parts[3]-4.0
	change(PALACE if "--act2" in args else OPERA if "--stage" in args or entry_time>0. else FILM)

func _exit_tree():
	get_window().content_scale_size = previous_size
	get_window().content_scale_aspect = previous_aspect
	get_tree().auto_accept_quit = previous_auto_quit
	AudioServer.set_bus_volume_db(0, previous_volume)
	AudioServer.set_bus_mute(0, previous_mute)

func enter_workbench():
	if leaving_stage:
		return
	leaving_stage = true
	set_process_input(false)
	set_process(false)
	palace.music.stop()
	emphasis.stop()
	front.hide()
	palace.ended = true
	palace.choosing = false
	palace.prior = -1
	palace.which = palace.scene.questions.size()
	palace.speaking = true
	palace.reveal = 2.0
	palace.speech = palace.scene.end
	t = palace.speech
	palace.queue_redraw()
	var fade := ColorRect.new()
	fade.size = FULL.size
	fade.z_index = 100
	fade.material = ShaderMaterial.new()
	fade.material.shader = preload("res://scripts/curtain.gdshader")
	add_child(fade)
	var exit := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	exit.tween_method(func(v: float): fade.material.set_shader_parameter("mono", v), 0.0, 1.0, 1.15)
	exit.tween_interval(0.32)
	exit.tween_method(func(v: float): fade.material.set_shader_parameter("dark", v), 0.0, 1.0, 0.95)
	await exit.finished
	get_tree().change_scene_to_file("res://scenes/theater_intro/AerialTheaterStory.tscn")

func close_game():
	set_process(false)
	set_process_input(false)
	music.stop()
	palace.music.stop()
	film.stop()
	for player in drum_players: player.stop()
	await get_tree().create_timer(.12).timeout
	get_tree().quit()

func finished():
	if state==FILM and film.stream == PROLOGUE:
		film.stop()
		film.stream = OPENING_FILM
		film.play()
		queue_redraw()
	elif state==FILM: change(OPERA)
	elif state==ENCORE:change(WON)

func mix_volume():
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.00001,volume)))
	AudioServer.set_bus_mute(0,volume<=0)

func change(next):
	if next == MENU:
		get_tree().call_deferred("change_scene_to_file", "res://scenes/dynamic_menu/DynamicMenu.tscn")
		return
	material=null
	picking=false
	if next in [OPERA,FILM,MENU]:skipped=false
	paused=false
	music.stream_paused=false
	emphasis.stop()
	emphasis.stream_paused=false
	film.paused=false
	film.stop()
	film.hide()
	palace.music.stop()
	palace.music.stream_paused=false
	palace.visible=next==PALACE
	state=next
	use_chart(palace.scene if next==PALACE else null)
	cursor=0
	t=0
	latency=AudioServer.get_output_latency()
	music.stop()
	match next:
		MENU: play("menu")
		FILM,ENCORE:
			film.stream=PROLOGUE if next==FILM else preload("res://assets/curtain.ogv")
			film.size=FULL.size if next==FILM else Vector2(960,720)
			film.position=Vector2.ZERO if next==FILM else Vector2(160,0)
			film.show()
			film.play()
		OPERA: reset_song()
		WON: play("menu")
		PALACE:palace.start_round()
	queue_redraw()

func toggle():
	paused=not paused
	if paused:
		saved_cursor=cursor
		cursor=2
	else:
		drag=-1
		cursor=saved_cursor
		if settings_changed:
			pref.set_value("mix","volume",volume)
			pref.set_value("mix","offset",offset)
			pref.save("user://settings.cfg")
			settings_changed=false
	music.stream_paused=paused or picking
	emphasis.stream_paused=paused
	if state==PALACE:
		palace.music.stream_paused=paused or palace.choosing
		palace.dragging=false
	if state in [FILM,ENCORE]: film.paused=paused
	queue_redraw()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:close_game()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and not palace.ended and is_node_ready() and not paused and state in [FILM,OPERA,ENCORE,PALACE]:
		toggle()

func _process(delta):
	if paused:return
	if state==OPERA and picking:
		advance_picker(delta)
		queue_redraw()
		return
	if state==OPERA and music.playing:
		t=maxf(t,music.get_playback_position()+AudioServer.get_time_since_last_mix()-latency)
	else:
		t+=delta
	match state:
		PALACE:
			palace.tick(delta)
		OPERA:
			update_song()
			if t>=chart.end:change(WON)
	queue_redraw()

func active_menu():
	return paused or state in [MENU,WON]

func can_skip():
	return state in [MENU,FILM,OPERA,PALACE]

func skip_act():
	if not can_skip():return
	if state == PALACE:
		if paused:
			toggle()
		enter_workbench()
		return
	if state!=OPERA:
		points=0
		perfect=0
		good=0
		best=0
		answered=0
	if paused:toggle()
	skipped=true
	change(WON)

func count_options():
	if paused:return 4 if state==MENU or not can_skip() else 5
	return 4

func hit_option(p):
	for i in count_options():
		var x=640
		var y=365+64*i
		var w=154
		if paused:
			y=ROWS[i]
			if i<2:w=236
		elif state==MENU:
			x=313
			y=384+58*i
		if absf(p.x-x)<w and absf(p.y-y)<27:return i
	return -1

func activate():
	drum("down",-8.)
	if paused:
		if cursor==2:toggle()
		elif cursor==3 and can_skip():skip_act()
		else:
			toggle()
			change(MENU)
	elif state==MENU:
		match cursor:
			0:change(FILM)
			1:change(PALACE)
			2:toggle()
			3:close_game()
	elif state==WON:
		match cursor:
			0:change(PALACE)
			1:change(OPERA)
			2:change(MENU)
			3:change(ENCORE)

func slider(p):
	settings_changed=true
	var f=clampf((p.x-548)/240.,0.,1.)
	if drag==0:
		volume=f
		mix_volume()
	else:offset=snappedf(f*.4-.2,.005)

func _input(e):
	queue_redraw()
	if e is InputEventMouse:
		mouse=e.position
		if state==PALACE:palace.queue_redraw()
		if e is InputEventMouseMotion:
			if drag>=0:
				slider(mouse)
			elif picking and not paused:
				var hovered=choice_at(mouse)
				if hovered>=0:selection=hovered
			elif active_menu():
				var index=hit_option(mouse)
				if index>=0:cursor=index
		elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
			if not e.pressed:
				drag=-1
				if state==PALACE and not paused:palace.release(mouse)
				return
			if active_menu():
				var i=hit_option(mouse)
				if i<0:return
				cursor=i
				if paused and i<2:
					drum("left")
					if mouse.x>525:
						drag=i
						slider(mouse)
				else:activate()
			elif mouse.distance_to(Vector2(1232,37))<32:
				drum("right")
				toggle()
			elif state in [FILM,ENCORE] and mouse.x>1020 and mouse.y>625:
				drum("down",-8.)
				finished()
			elif state==PALACE:palace.click(mouse)
			elif state==OPERA:
				if picking:answer_choice(choice_at(mouse))
				else:beat_input()
		return
	if not e is InputEventKey or not e.pressed or e.echo:return
	var k=e.keycode
	if k in [KEY_F11,KEY_ESCAPE]:drum("right")
	if k==KEY_F11:
		var w=get_window()
		w.mode=Window.MODE_WINDOWED if w.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		return
	if k==KEY_ESCAPE:
		toggle()
		return
	if active_menu():
		if k in [KEY_UP,KEY_W,KEY_DOWN,KEY_S]:
			cursor=posmod(cursor+(1 if k in [KEY_DOWN,KEY_S] else -1),count_options())
			drum("up" if k in [KEY_UP,KEY_W] else "left")
		elif paused and k in [KEY_LEFT,KEY_RIGHT]:
			if cursor<2:settings_changed=true
			var direction=1 if k==KEY_RIGHT else -1
			if cursor==0:
				volume=clampf(volume+direction*.05,0.,1.)
				mix_volume()
			elif cursor==1:offset=clampf(offset+.005*direction,-.2,.2)
			drum("left" if k==KEY_LEFT else "right")
		elif k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:activate()
		return
	if state==PALACE:
		palace.press(k)
		return
	if state in [FILM,ENCORE] and k in [KEY_SPACE,KEY_ENTER]:
		drum("down",-8.)
		finished()
		return
	if state==OPERA and picking:
		if k in [KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT]:
			selection=posmod(selection+(-1 if k in [KEY_UP,KEY_LEFT] else 1),options().size())
			drum("left",-18.)
		elif k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:answer_choice(selection)
		elif k in [KEY_1,KEY_2,KEY_3]:answer_choice(k-KEY_1)
		elif k in [KEY_KP_1,KEY_KP_2,KEY_KP_3]:answer_choice(k-KEY_KP_1)
		return
	if state==OPERA and k in [KEY_PAGEUP,KEY_PAGEDOWN]:
		var part=0
		for j in chart.parts.size():
			if t>=chart.parts[j]:part=j
		part=clampi(part+(1 if k==KEY_PAGEDOWN else -1),0,chart.parts.size()-1)
		entry_time=chart.parts[part]
		drum("right")
		change(OPERA)
		return
	if state==OPERA and (k==KEY_SPACE or k in ARROWS):
		beat_input()

func beat_input():
	if music.playing:
		t=maxf(t,music.get_playback_position()+AudioServer.get_time_since_last_mix()-latency)
	update_song()
	if not picking:strike(KEY_SPACE)

func _draw():
	match state:
		MENU:
			var d=6+5*sin(t*.32)
			draw_texture_rect(TITLE,Rect2(-d,-d*.56,1280+d*2,720+d*1.12),false)
			dust(0,720,90,GOLD)
			for j in 4:option(["第一幕","第二幕","设   置","退出游戏"][j],313,384+58*j,cursor==j)
			if cursor<2:txt(["赵府内堂","金殿  ·  拼图"][cursor],313,615,18,GOLD,1)
		FILM,ENCORE:
			box(1055,643,178,45,Color(BLACK,.67))
			var hint = "空格   跳过介绍" if film.stream == PROLOGUE else "空格   跳过片头"
			txt(hint if state==FILM else "空格   返回",1144,665,17,PAPER,1)
		OPERA:draw_opera()
		WON:
			draw_texture_rect(HALL,FULL,false)
			draw_rect(FULL,Color(BLACK,.8))
			dust(0,720,55,GOLD)
			txt("第一幕  ·  已跳过" if skipped else "第一幕  ·  落幕",640,225 if skipped else 195,57,PAPER)
			if not skipped:txt("赵艳容佯疯拒婚，赵高命她回房。",640,275,23,GOLD)
			for i in 4:option(["进入第二幕","重演第一幕","返回主菜单","原戏选段"][i],640,365+64*i,cursor==i)
	front.queue_redraw()
