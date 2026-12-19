extends "res://scripts/opera.gd"

enum { MENU, FILM, OPERA, WON, ENCORE }
var state = MENU
var film = VideoStreamPlayer.new()
var volume = .75
var skipped=false
var drag = -1
const ROWS=[234,302,389,451,513]
var saved_cursor = 0
var latency = 0.
var pref = ConfigFile.new()
var settings_changed=false


func _ready():
	setup()
	setup_drums()
	front.z_index=8
	front.halo=halo
	front.brush=brush
	front.sans=sans
	front.digits=digits
	add_child(front)

	film.z_index = -1
	film.expand = true
	film.size = FULL.size
	film.stream = preload("res://assets/film.ogv")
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
	change(OPERA if "--stage" in args or entry_time>0. else MENU)

func close_game():
	set_process(false)
	set_process_input(false)
	music.stop()
	film.stop()
	for player in drum_players: player.stop()
	await get_tree().create_timer(.12).timeout
	get_tree().quit()

func finished():
	if state==FILM: change(OPERA)
	elif state==ENCORE:change(WON)

func mix_volume():
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.00001,volume)))
	AudioServer.set_bus_mute(0,volume<=0)

func change(next):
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
	state=next
	cursor=0
	t=0
	latency=AudioServer.get_output_latency()
	music.stop()
	match next:
		MENU: play("menu")
		FILM,ENCORE:
			film.stream=preload("res://assets/film.ogv") if next==FILM else preload("res://assets/curtain.ogv")
			film.size=FULL.size if next==FILM else Vector2(960,720)
			film.position=Vector2.ZERO if next==FILM else Vector2(160,0)
			film.show()
			film.play()
		OPERA: reset_song()
		WON: play("menu")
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
	if state in [FILM,ENCORE]: film.paused=paused
	queue_redraw()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:close_game()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not paused and state in [FILM,OPERA,ENCORE]:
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
		OPERA:
			update_song()
			if t>=chart.end:change(WON)
	queue_redraw()

func active_menu():
	return paused or state in [MENU,WON]

func can_skip():
	return state in [MENU,FILM,OPERA]

func skip_act():
	if not can_skip():return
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
	return 3

func hit_option(p):
	for i in count_options():
		var x=640
		var y=450+64*i
		var w=154
		if paused:
			y=ROWS[i]
			if i<2:w=236
		elif state==MENU:
			x=313
			y=388+66*i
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
			1:toggle()
			2:close_game()
	elif state==WON:
		if cursor==2:change(ENCORE)
		elif cursor==1:
			change(MENU)
		else:change(OPERA)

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
			for j in 3:option(["登台演唱","设   置","退出游戏"][j],313,388+66*j,cursor==j)
			txt("第一幕    赵府内堂     ·     选词版",313,595,18,GOLD,1)
		FILM,ENCORE:
			box(1055,643,178,45,Color(BLACK,.67))
			txt("空格   跳过片头" if state==FILM else "空格   返回",1144,665,17,PAPER,1)
		OPERA:draw_opera()
		WON:
			draw_texture_rect(HALL,FULL,false)
			draw_rect(FULL,Color(BLACK,.8))
			dust(0,720,55,GOLD)
			txt("第一幕  ·  已跳过" if skipped else "第一幕  ·  落幕",640,169,57,PAPER)
			txt("已保留本次演出得分" if skipped else "赵艳荣佯疯拒婚，赵高命她回房。",640,246,23,GOLD)
			txt("得分  %06d     绝妙  %d     合拍  %d     最高连击  %d"%[points,perfect,good,best],640,329,20,PAPER,1)
			txt("台词  %d / %d"%[answered,chart.choices.size()],640,375,21,GOLD)
			option("重演第一幕",640,450,cursor==0)
			option("返回主菜单",640,514,cursor==1)
			option("原戏选段",640,578,cursor==2)
	front.queue_redraw()
