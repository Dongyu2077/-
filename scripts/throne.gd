extends "res://scripts/ink.gd"
const SCORE=preload("res://assets/act2/new/show.ogg")
const LEAD=3.35
var scene=JSON.parse_string(FileAccess.get_file_as_string("res://assets/act2/new/scene.json"))
var film=preload("res://scripts/show_reel.gd").new()
var screen=Sprite2D.new()
var prior=-1
var speech=0.
var ended=false
var choosing=false
var which=0
var age=0.
var pick=0
var wrong=-1.
var accepted=-1.
var over_time=0.
@onready var g=get_parent()

func setup_performance():
	screen.centered=false
	screen.z_index=-1
	screen.visible=false
	screen.material=ShaderMaterial.new()
	screen.material.shader=preload("res://scripts/new_stage.gdshader")
	add_child(screen)
	music.stream=SCORE
	music.finished.connect(finish_performance)

func finish_performance():
	screen.hide()
	speech=scene.end
	ended=true
	over_time=0.

func reset_performance():
	prior=-1
	screen.hide()
	which=0
	speech=0.
	choosing=false
	ended=false
	g.use_chart(scene)
	g.t=0.
	accepted=-1.
	music.stream_paused=false

func perform(delta):
	if ended:
		over_time+=delta
		return
	if choosing:
		age+=delta
		if accepted>=0. and age-accepted>.47:
			prior=which
			which+=1
			choosing=false
			accepted=-1.
			music.stream_paused=false
			if music.playing:music.seek(speech)
		return
	if music.playing:
		speech=maxf(speech,music.get_playback_position()+AudioServer.get_time_since_last_mix()-g.latency)
	if which<scene.questions.size() and speech>=scene.questions[which][0]:
		speech=scene.questions[which][0]
		music.stream_paused=true
		choosing=true
		age=0.
		pick=0
		wrong=-1.
		accepted=-1.
	g.t=speech
	g.sync_drums()

func beat():
	if music.playing:
		speech=maxf(speech,music.get_playback_position()+AudioServer.get_time_since_last_mix()-g.latency)
	perform(0.)
	if not choosing:g.strike(KEY_SPACE)

func answer(i):
	if age<.14 or accepted>=0. or i<0 or i>2:return
	pick=i
	if i==int(scene.questions[which][3]):
		g.drum("up",-7.)
		accepted=age
	else:
		g.drum("down",-13.)
		wrong=age

func act_click(pt):
	if choosing:
		if pt.x>56 and pt.x<510:answer(floori((pt.y-301)/62.))
	else:beat()

func act_key(k):
	if choosing:
		if k in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT] and accepted<0.:
			pick=posmod(pick+(-1 if k in [KEY_UP,KEY_LEFT] else 1),3)
			g.drum("left",-18.)
		elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:answer(pick)
		elif k in [KEY_1,KEY_2,KEY_3]:answer(k-KEY_1)
		elif k in [KEY_KP_1,KEY_KP_2,KEY_KP_3]:answer(k-KEY_KP_1)
	elif k==KEY_SPACE or k in g.ARROWS:beat()

func closeup():
	# Hold a clean reaction on the word boundary. Complete the gesture after answering.
	if prior>=0:
		var resumed=speech-scene.questions[prior][0]
		var tail=6.-scene.freeze[prior]
		if resumed>=0. and resumed<tail:
			var mix=1.-smoothstep(maxf(0.,tail-.28),tail,resumed)
			var index=prior*180+mini(179,floori((scene.freeze[prior]+resumed)*30.))
			draw_texture_rect(film.portrait(index),FULL,false,Color(1.,1.,1.,mix))
			return mix
	if which>=scene.questions.size():return 0.
	var row=scene.questions[which]
	var pos=clampf(speech-row[0]+LEAD,0.,LEAD)
	if pos<=0.:return 0.
	var alpha=smoothstep(0.,.16,pos)
	var index=which*180+floori(scene.freeze[which]*30.*pos/LEAD)
	draw_texture_rect(film.portrait(index),FULL,false,Color(1.,1.,1.,alpha))
	if choosing:
		var v=alpha*smoothstep(0.,.18,age)
		for j in 140:box(j*4,0,4,720,Color(.11,.026,.006,.47*v*(1.-smoothstep(.25,1.,j/140.))))
		txt("赵艳荣",90,202,23,Color(GOLD,v),0,0)
		line(90,226,180,226,Color(GOLD,v*.73))
		txt(row[1],91,266,31,Color(BLACK,v),0,0)
		txt(row[1],90,264,31,Color(PAPER,v),0,0)
		for i in 3:
			var y=332+i*62.
			var focus=i==pick
			var reject=focus and wrong>=0. and age-wrong<.47 and accepted<0.
			var tint=Color("fa7065") if reject else GOLD if focus else PAPER
			if focus:gem(95,y,5.,Color(tint,v))
			var dx=5.*sin(45.*(age-wrong)) if reject else 0.
			txt(row[2][i],120+dx,y+2,28,Color(BLACK,v),0,0)
			txt(row[2][i],119+dx,y,28,Color(tint,v),0,0)
	return alpha

# The score uses seconds. The placement of poses is in 30 fps source frames.
func tangent(keys,i):
	if i==0 or i==keys.size()-1:return 0.
	var prev=keys[i-1]
	var cur=keys[i]
	var following=keys[i+1]
	if cur[0]-prev[0]<.1 or following[0]-cur[0]<.1:return 0.
	var left=(cur[1]-prev[1])/(cur[0]-prev[0])
	var right=(following[1]-cur[1])/(following[0]-cur[0])
	return 2.*left*right/(left+right) if left*right>0. else 0.

func timeline(keys,s):
	for i in range(1,keys.size()):
		var a=keys[i-1]
		var b=keys[i]
		if s<=b[0]:
			var dt=b[0]-a[0]
			var u=clampf((s-a[0])/dt,0.,1.)
			if dt<.1:return a[1] if u<1. else b[1]
			var blend=lerpf(a[1],b[1],smoothstep(0.,1.,u))
			return blend+u*(1.-u)*dt*((1.-u)*tangent(keys,i-1)-u*tangent(keys,i))
	return keys[-1][1]

func draw_performance():
	var moment=g.video_clock()
	var impact=sin(PI*clampf((speech-g.recovery_at)/.18,0.,1.)) if g.echo_ok else 0.
	var zoom=1.+.012*impact
	screen.show()
	film.wide(timeline(scene.film,moment),screen)
	screen.position=g.swing*(1.-zoom)
	screen.scale=Vector2.ONE*zoom
	screen.material.set_shader_parameter("strength",g.slow_weight)
	screen.material.set_shader_parameter("release_wave",impact)
	screen.material.set_shader_parameter("center",g.last_focus if g.cue>=g.poses.size() or speech-g.recovery_at<.3 else g.cuff(g.cue)/FULL.size)
	if speech<.5:draw_texture_rect(preload("res://assets/act2/palace.jpg"),FULL,false,Color(1.,1.,1.,1.-smoothstep(0.,.5,speech)))
	g.close_weight=closeup()
	if not choosing:
		for i in 114:box(0,606+i,1280,1,Color(.015,.005,.005,.86*smoothstep(.0,.86,i/114.)))
		for row in scene.lines:
			if speech>=row[0] and speech<row[1]:
				txt(row[2],640,636,19,GOLD)
				txt(row[3],640,677,32,PAPER)
				break
	if speech>scene.end-4.:draw_rect(FULL,Color(.035,.01,.005,smoothstep(scene.end-4.,scene.end,speech)*.91))

