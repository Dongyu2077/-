extends Node2D

signal chase_finished

enum {INTRO, RUN, PAUSE, HIT, LOCK, END, CLEARED}
const GATES = [300,245,330,370,270,225,325,300]
const BIRD_X = 205.0
const STEP = 500.0
const FIRST = 560.0
const LEAD = 270.0
const REACH = LEAD * 0.44
const BOOST = Rect2(891,515,170,65)
const STOP = Rect2(949,15,112,50)
var state = INTRO
var clock = 0.0
var distance = 0.0
var y = 300.0
var vy = 0.0
var runner = 300.0
var gain = 0.0
var escape = 0.0
var rest = 0.0
var age = 0.0
var closed = 0.0
var score = 0
var best = 0
var boost_id = -1
var fast = false
var sky = preload("res://moon_chase/art/sky.jpg")
var pillar: Texture2D
var portrait: Texture2D
var bird = []
var lady = []
var font = SystemFont.new()
var save = ConfigFile.new()
var finish_button := Button.new()

func keyed(tex: Texture2D) -> Texture2D:
	var im = tex.get_image()
	im.convert(Image.FORMAT_RGBA8)
	for j in im.get_height():
		for i in im.get_width():
			var color = im.get_pixel(i,j)
			color.a = clampf((0.976 - minf(color.r,minf(color.g,color.b))) * 9,0,1)
			im.set_pixel(i,j,color)
	return ImageTexture.create_from_image(im)

var music = AudioStreamPlayer.new()
var sounds = {}
var muted = false

func cue(id):
	if not muted:
		sounds[id].play()

func _ready():
	scale = Vector2(1280.0/1080.0,720.0/600.0)
	music.stream = preload("res://moon_chase/sounds/theme.res")
	music.volume_db = -6
	add_child(music)
	music.play()
	for id in ["wing","boost","alert","pass","hit","lock"]:
		var player = AudioStreamPlayer.new()
		player.stream = load("res://moon_chase/sounds/"+id+".res")
		add_child(player)
		sounds[id] = player
	font.font_names = ["Microsoft YaHei","Noto Sans CJK SC","SimHei"]
	font.font_weight = 700
	pillar = keyed(preload("res://moon_chase/art/pic1.png"))
	portrait = keyed(preload("res://moon_chase/art/pic2.png"))
	for i in 6:
		bird.append(load("res://moon_chase/art/anim3%d.png" % i))
	for i in 9:
		lady.append(load("res://moon_chase/art/anim4%d.png" % i))
	if save.load("user://moon_chase.cfg") == OK:
		best = save.get_value("play","best",0)
	finish_button.name = "FinishGame"
	finish_button.text = "结束游戏"
	finish_button.position = Vector2(428, 300)
	finish_button.size = Vector2(224, 54)
	finish_button.add_theme_font_override("font", font)
	finish_button.add_theme_font_size_override("font_size", 24)
	finish_button.add_theme_color_override("font_color", Color("#ffeab6"))
	var finish_style := StyleBoxFlat.new()
	finish_style.bg_color = Color("#c23561")
	finish_style.border_color = Color("#ffd080")
	finish_style.set_border_width_all(2)
	finish_button.add_theme_stylebox_override("normal", finish_style)
	var hover_style := finish_style.duplicate() as StyleBoxFlat
	hover_style.bg_color = Color("#da4973")
	finish_button.add_theme_stylebox_override("hover", hover_style)
	finish_button.pressed.connect(finish_chase)
	finish_button.hide()
	add_child(finish_button)

func flap():
	if state in [LOCK,HIT,CLEARED]: return
	if state in [INTRO,END]:
		distance = 0
		score = 0
		gain = 0
		escape = 0
		rest = 0
		age = 0
		closed = 0
		runner = 300
		y = 300
	state = RUN
	vy = -174
	cue("wing")

func _input(e):
	if state == CLEARED:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_M:
			muted = not muted
			for player in sounds.values(): player.stop()
		if e.keycode in [KEY_SPACE, KEY_UP]: flap()
		if e.keycode == KEY_ESCAPE:
			if state == RUN: state = PAUSE
			elif state == PAUSE: state = RUN
	if e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		var id = e.index if e is InputEventScreenTouch else 100
		if not e.pressed:
			if boost_id == id: boost_id = -1
		elif state == RUN and BOOST.has_point(to_local(e.position)): boost_id = id
		elif state == RUN and STOP.has_point(to_local(e.position)): state = PAUSE
		else: flap()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		boost_id = -1
		if state == RUN: state = PAUSE

func _process(dt):
	if state != PAUSE: clock += dt
	music.stream_paused = muted or state == PAUSE
	music.volume_db = -13 if state in [LOCK,HIT] else -6
	var previous = fast
	fast = state == RUN and (boost_id != -1 or Input.is_key_pressed(KEY_SHIFT))
	if fast and not previous: cue("boost")
	advance(minf(dt,0.035))
	queue_redraw()

func advance(dt):
	if state == LOCK:
		age += dt
		closed = minf(1,age/0.12)
		distance = minf(FIRST+7*STEP-60,distance+dt*210)
		y += (300-y)*dt*8
		if age > 1.65:
			state = CLEARED
			score = GATES.size()
			record_best()
			finish_button.show()
			finish_button.grab_focus()
	elif state == HIT:
		age += dt
		if age > 0.55: state = END
	elif state == RUN:
		distance += dt*STEP/2.9*(1.7 if fast else 1.0)
		vy = minf(198,vy+420*dt)
		y = clampf(y+vy*dt,32,568)
		if y == 32 or y == 568: vy = 0
		rest = maxf(0,rest-dt)
		if escape > 0:
			escape = maxf(0,escape-dt)
			gain = REACH*smoothstep(0,0.88,escape)
			if escape == 0: rest = 0.55
		elif fast and rest == 0:
			gain = minf(REACH,gain+dt*STEP*0.7/2.9)
			if gain >= REACH:
				escape = 0.88
				cue("alert")
		else: gain = maxf(0,gain-dt*REACH*1.45)
		gain = minf(gain,maxf(0,(FIRST+7*STEP-distance-90)*0.5))
		var u = clampf((distance+LEAD-gain-FIRST)/STEP,0,7)
		var k = int(u)
		runner = lerpf(GATES[k],GATES[mini(7,k+1)],smoothstep(0,1,u-k))
		for i in 8:
			var dx = FIRST+i*STEP-distance
			if i == 7 and dx <= LEAD-gain-81:
				state = LOCK
				cue("lock")
				return
			if absf(dx)<51 and absf(y-GATES[i])>127:
				state = HIT
				cue("hit")
				return
			if score == i and dx < -57:
				score += 1
				cue("pass")
				record_best()


func record_best() -> void:
	if score > best:
		best = score
		save.set_value("play", "best", best)
		save.save("user://moon_chase.cfg")


func finish_chase() -> void:
	if state != CLEARED or finish_button.disabled:
		return
	finish_button.disabled = true
	chase_finished.emit()

func label(s:String,x:float,base:float,size:int):
	var pos = Vector2(x-font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2,base)
	draw_string_outline(font,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,6,Color("231039"))
	draw_string(font,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("ffeab6"))

func button(rect:Rect2,s:String,lit=false):
	draw_rect(rect,Color("c23561" if lit else "241337e8"))
	draw_rect(rect,Color("ffd080"),false,2)
	label(s,rect.get_center().x,rect.get_center().y+8,21)

func gate(x,z,gap):
	draw_texture_rect(pillar,Rect2(x-39,z+gap,78,420),false)
	draw_texture_rect(pillar,Rect2(x-39,z-gap-420,78,420),false)

func _draw():
	var offset = fmod(234+distance*0.18,1300)
	for i in 2: draw_texture_rect(sky,Rect2(1300*i-offset,0,1301,600),false)
	draw_rect(Rect2(0,0,1080,600),Color("130d3940"))
	for i in 65:
		draw_rect(Rect2(fposmod(i*511-clock*15,1080),i*137%600+6*sin(clock+i),3,3),Color(1,0.86,0.53,0.5+0.4*sin(i+clock*2)))
	var intro = state == INTRO
	if intro: gate(950,300,142)
	else:
		for i in 8:
			gate(BIRD_X+FIRST+i*STEP-distance,GATES[i],142*(1-closed) if i==7 else 142)
	if state in [INTRO,END,PAUSE,CLEARED]: draw_rect(Rect2(0,0,1080,600),Color("10062877"))
	var z = 300+8*sin(clock*3) if intro else y
	draw_set_transform(Vector2(120 if intro else BIRD_X,z),0 if intro else vy*0.00065)
	if fast:
		for i in range(-1,2): draw_rect(Rect2(-78+sin(clock*34+i)*9,i*10,45,3),Color("ffdf87"))
	draw_texture_rect(bird[int(clock*10)%6],Rect2(-51,-57,102,102),false)
	draw_set_transform(Vector2.ZERO)
	if intro: draw_texture_rect(portrait,Rect2(222,z-43,86,86),false)
	else:
		var x = BIRD_X+LEAD-gain+(maxf(0,age-0.12)*670 if closed>0 else 0.0)
		draw_texture_rect(lady[int(clock*10)%9],Rect2(x-99,runner-34,198,68),false)
		if escape>0.49 and state==RUN: label("!",x+22,runner-38,34)
	label("M · 开启声音" if muted else "M · 静音",840,48,17)
	button(Rect2(18,15,245,50),"穿柱 %d / 8    最佳 %d" % [score,best])
	if state == RUN:
		button(STOP,"暂停")
		button(BOOST,"长按加速",fast)
	if state == CLEARED:
		label("追逐完成",540,260,68)
	if state in [INTRO,PAUSE,END]:
		label("小鸟 · 逐月追踪",540,166,23)
		label("霓月追影" if intro else ("稍作歇息" if state==PAUSE else ("一步之遥" if closed>0 else "撞柱啦")),540,260,72)
		button(Rect2(428,300,224,54),"开始追逐" if intro else ("继续追逐" if state==PAUSE else "重新追逐"),true)
		label("点击或空格控制小鸟上升",540,405,21)
		label("按住 Shift 或加速键追赶赵艳容",540,443,21)

