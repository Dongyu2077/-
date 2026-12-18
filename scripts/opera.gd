extends "res://scripts/cast.gd"

const MOVE=["扬袖","低首","","","指引","拂袖"]
const ARROWS=[KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]
const INPUTS=[KEY_UP,KEY_DOWN,KEY_DOWN,KEY_UP,KEY_RIGHT,KEY_LEFT]
const MARKS=["↑","↓","←","→"]
const HIT=.235
const SHUT=preload("res://assets/cast/shut.png")
var portrait=preload("res://scripts/portrait.gd").new()
var chart=JSON.parse_string(FileAccess.get_file_as_string("res://assets/act_one.json"))
var front=preload("res://scripts/stage_front.gd").new()
var cue=0
var combo=0
var good=0
var perfect=0
var offset=0.
var last_error=0.
var judged=-9.
var judgement=""
var feedback=PAPER
var action=-1
var action_at=-9.
var last_anchor=Vector2.ZERO
var echo_at=-9.
var echo_ok=false
var cue_anchor=Vector2.ZERO
var displayed_key=-1
var echo_pos=Vector2.ZERO
var entry_time=0.
var close_weight=0.
var line_id=0
var line_start=0.
var current_text=""
var line_end=0.
var last_gesture=-9.
var step_time=-1.
const DRUMS=["up","down","left","right"]
var drum_players=[]
var drum_index=0

func setup_drums():
	for key in DRUMS:
		sounds[key]=load("res://assets/drum_"+key+".wav")
		var player=AudioStreamPlayer.new()
		add_child(player)
		drum_players.append(player)

# Keep UI feedback available while the score and the stage effects are paused.
func drum(key,db=-12.):
	var player=drum_players[drum_index]
	drum_index=(drum_index+1)%drum_players.size()
	player.stream=sounds[key]
	player.volume_db=db
	player.play()


func reset_song():
	cue=0
	combo=0
	good=0
	perfect=0
	best=0
	points=0
	action=-1
	action_at=-9.
	judged=-9.
	echo_at=-9.
	displayed_key=-1
	step_time=-1.
	motion_phase=0.
	reset_cast()
	t=entry_time
	entry_time=0.
	while cue<chart.moves.size() and chart.moves[cue][0]<t:cue+=1
	play("act_one")
	if t>0.:music.seek(t)

func remaining():
	return chart.moves[cue][0]+offset-t if cue<chart.moves.size() else 99.
func current_move():
	return int(chart.moves[cue][1]) if cue<chart.moves.size() else -1
func needs():
	return INPUTS[current_move()]
func cue_span():return 1.5
func cue_progress():return clampf(1.-remaining()/cue_span(),0.,1.)
func view_origin(_foot,quadrant,_fight):
	return Vector2(130 if quadrant in [0,2] else 1150,380)
func advance(hit):
	echo_at=t
	echo_ok=hit
	last_anchor=echo_pos
	judged=t
	if hit:
		combo+=1
		best=maxi(best,combo)
		var exact=absf(last_error)<.11
		if exact:perfect+=1
		else:good+=1
		points+=(1000 if exact else 600)+min(12,combo)*35
		feedback=GOLD
		judgement="绝妙" if exact else "合拍"
	else:
		combo=0
		feedback=PAPER
		judgement="失拍"
	cue+=1

func update_song():
	while remaining() < -HIT:advance(false)

func strike(key):
	if key not in ARROWS:return
	drum(DRUMS[ARROWS.find(key)],-3.)
	if current_move()<0:return
	last_error=remaining()
	if absf(last_error)>HIT:return
	if key==needs():
		action=current_move()
		action_at=t
		advance(true)
	else:advance(false)

func draw_opera():
	var part=0
	for i in chart.parts.size():
		if t>=chart.parts[i]:part=i
	current_text=""
	line_id=0
	for line_data in chart.lines:
		if t>=line_data[0] and t<line_data[1]:
			current_text=line_data[2]
			line_id=int(line_data[3])
			line_start=line_data[0]
			line_end=line_data[1]
			break
	var dt=clampf(t-step_time,0.,.08)
	step_time=t
	var decide=chart.parts[2]
	var d=t-decide
	close_weight=accent(d,-3.,1.4,23.4,28.)
	var grief=accent(d,-5.,2.4,7.5,10.9)
	var resolve=accent(d,8.8,11.4,21.5,26.)
	var feign=accent(d,32.,44.,1165.,1190.)
	var exit=smoothstep(chart.parts[5]+8.,chart.parts[5]+24.,t)
	var errant=sin(t*.69)*feign
	var foot=Vector2(553.+65.*sin(t*.098)+errant*87.-exit*880.,606.)
	foot.x=lerpf(foot.x,640.,close_weight)
	var father_x=989.+24.*sin(t*.21)-exit*330.
	var maid_x=275.-exit*490.-110.*accent(d,7.,10.,19.,24.)
	var zoom=1.+close_weight*.42
	var age=t-action_at
	var prepare=1.-smoothstep(.04,.65,remaining())
	var walk=(.09+.26*absf(errant)+.53*sin(exit*PI))*(1.-close_weight)
	motion_phase+=dt*(3.4+walk*4.)
	braking=0.
	swish=1.
	flip=1.
	dodge_side=0.
	acting_sorrow=grief
	acting_decision=resolve
	acting_feint=feign
	acting_close=close_weight
	acting_line=line_id
	acting_phrase=t-line_start
	view=Transform2D.IDENTITY
	animate(foot,action,age*.62,walk,prepare,true)
	var face_point=root_pose*rig.model("Head")*Vector2(0,-55)
	var aim=Vector2(640.,320.+grief*54.-resolve*18.)
	var shift_screen=aim*close_weight*.23-face_point*(zoom-1.+close_weight*.23)
	view=Transform2D(0,shift_screen).scaled_local(Vector2.ONE*zoom)
	rig.transform=view*root_pose
	var blink=fposmod(t,5.71)<.12
	rig.face.texture=SHUT if blink else HEAD
	var idx=clampi(floori(t*25.),0,chart.level.size()-2)
	var amplitude=lerpf(chart.level[idx],chart.level[idx+1],fposmod(t*25.,1.))
	var singing=line_id>0 and line_id not in [895,897,898,899,900,903,915,920,927,944,945,950,951,953,955,956,959,964,982,993] and line_id<1001
	rig.face.material.set_shader_parameter("vowel",amplitude if singing else 0.)
	rig.face.material.set_shader_parameter("tear",smoothstep(3.,8.7,d))
	portrait.pose(d,close_weight,grief,resolve,amplitude if singing else 0.)
	rig.visible=exit<.995 and close_weight<.999
	place(Vector2.ZERO)
	draw_texture_rect(HALL,FULL,false)
	if close_weight<.96:
		guest(2,maid_x,592.,345.,.08*sin(t*.91),1.-close_weight)
		guest(1,father_x,601.,407.,.09*sin(t*.84),1.-close_weight)
		grounding(foot.x,foot.y,88.,1.-close_weight)
	place(Vector2.ZERO)
	if rig.visible:rig.refresh()
	front.foot=foot
	front.part=part
