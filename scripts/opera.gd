extends "res://scripts/ink.gd"

const MOVE=["扬袖","低首","","","指引","拂袖"]
const ARROWS=[KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]
const INPUTS=[KEY_UP,KEY_DOWN,KEY_DOWN,KEY_UP,KEY_RIGHT,KEY_LEFT]
const MARKS=["↑","↓","←","→"]
const HIT=.37
var cut_file=FileAccess.open("res://assets/performers/looks.dat",FileAccess.READ)
var cut_table=JSON.parse_string(FileAccess.get_file_as_string("res://assets/performers/looks.json"))
var cut_texture:ImageTexture
var cut_index=-1
# Reactions are scheduled only by pending line choices.
var clip_frame=-1
var clip_row=-1
var clip_visible=false
var last_tap=-1.
const PAD=Vector2(1166,480)

var stage=preload("res://scripts/dialogue.gd").new()
var chart=JSON.parse_string(FileAccess.get_file_as_string("res://assets/dialogue.json"))
var choosing_index=0
var picking=false
var selection=0
var answered=0
var choice_time=0.
var solved_at=-1.
var wrong_at=-1.
var wrong_index=-1
var last_focus=Vector2(.62,.48)
var recovered_weight=0.
var recovery_at=-8.
var release_shift=0.
var swing=Vector2.ZERO
var sweep_sign=1.
var slow_weight=0.
# Source frame at contact, cuff x/y and outgoing silk direction per beat.
var poses=JSON.parse_string(FileAccess.get_file_as_string("res://assets/performers/poses.json"))
var sweep_y=-1.
func cuff(i):
	return Vector2(poses[i][1],poses[i][2])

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
var entry_time=0.
var close_weight=0.
var line_id=0
var line_start=0.
var current_text=""
var speaker_prefix := ""
var line_end=0.
var last_gesture=-9.
var step_time=-1.
const DRUMS=["up","down","left","right"]
var drum_players=[]
var drum_index=0

var emphasis=AudioStreamPlayer.new()
func setup_drums():
	add_child(strike_player)
	strike_player.stream=preload("res://assets/strike.wav")
	add_child(emphasis)
	emphasis.stream=preload("res://assets/accent.wav")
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


var first_chart=chart
var first_poses=poses
var court_mode=false
var pending=false
var strike_player=AudioStreamPlayer.new()
func use_chart(other=null):
	court_mode=other!=null
	chart=other if court_mode else first_chart
	poses=other.poses if court_mode else first_poses
	cue=0
	pending=false
	echo_ok=false
	echo_at=-9.
	recovery_at=-8.
	recovered_weight=0.
	slow_weight=0.
	close_weight=0.
	last_tap=-1.
	perfect=0
	good=0
	combo=0

func reset_song():
	choosing_index=0
	picking=false
	answered=0
	recovery_at=-8.
	release_shift=0.
	slow_weight=0.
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
	step_time=-1.
	clip_visible=false
	clip_frame=-1
	recovered_weight=0.
	last_tap=-1.
	close_weight=0.
	t=entry_time
	entry_time=0.
	while cue<chart.moves.size() and chart.moves[cue][0]<t:cue+=1
	while choosing_index<chart.choices.size() and chart.choices[choosing_index][0]<t:choosing_index+=1
	play("dialogue")
	if t>0.:music.seek(t)

func remaining():
	return chart.moves[cue][0]+offset-t if cue<chart.moves.size() else 99.
func current_move():
	return int(chart.moves[cue][1]) if cue<chart.moves.size() else -1
func needs():
	return INPUTS[current_move()]
func cue_span():return 2.25
func cue_progress():return clampf(1.-remaining()/cue_span(),0.,1.)
func options():
	return chart.choices[choosing_index][3]

const PICK_X=94.
const PICK_Y=320.
const PICK_STEP=53.
func choice_at(p):
	if p.x<PICK_X-14 or p.x>PICK_X+298:return -1
	for i in options().size():
		if absf(p.y-(PICK_Y+i*PICK_STEP))<=24:return i
	return -1

func answer_choice(idx):
	if not picking or idx<0 or idx>=options().size() or choice_time<.17 or solved_at>=0.:return
	selection=idx
	if idx!=int(chart.choices[choosing_index][4]):
		wrong_at=choice_time
		wrong_index=idx
		drum("down",-10.)
		return
	solved_at=choice_time
	answered+=1
	points+=500
	drum("up",-7.)

func advance_picker(delta):
	choice_time+=delta
	if solved_at>=0. and choice_time-solved_at>=.54:
		choosing_index+=1
		picking=false
		music.stream_paused=false
		if music.playing:music.seek(t)

# Ramp from normal to 1/8 speed over 0.36s, then sustain until hit/timeout.
const LEAD=1.28
const RAMP=.36
func slow_lag():
	var x=clampf(LEAD-remaining(),0.,LEAD+HIT)
	var ramp=minf(RAMP,x)
	return .875*(ramp*ramp/(2.*RAMP)+maxf(x-RAMP,0.))

func time_strength():
	return smoothstep(.0,.42,LEAD-remaining())

func take_time(at):
	if court_mode:return at
	var shot=chart.video[0]
	for track in chart.video:
		if at>=track[0]:shot=track
	return shot[2]+(at-shot[0])*(shot[3] if shot.size()>3 else 1.)

func approach_shift():
	if remaining()>4.3:return 0.
	var beat=t+remaining()
	var rate=(take_time(beat+.05)-take_time(beat-.05))*10.
	# Compensate the full ramp integral up front, so contact lands on the
	# marked performance frame even with user timing calibration enabled.
	var align=poses[cue][0]/24.-take_time(beat)+rate*.875*(LEAD-RAMP*.5)
	var drift=take_time(beat)+(t-beat)*rate-take_time(t)
	return (align+drift)*(1.-smoothstep(LEAD,4.3,remaining()))-rate*slow_lag()

func video_clock():
	var age=t-recovery_at
	slow_weight=maxf(time_strength(),recovered_weight*(1.-smoothstep(0.,.135,age)))
	var shift=approach_shift()
	if age<4.05:
		# Release several frames of motion on the strike, then ease back to the wide take.
		var flick=.12*smoothstep(.045,.18,age)-(take_time(recovery_at+minf(.042,age))-take_time(recovery_at))*(1.-smoothstep(.045,.15,age)) if echo_ok else 0.
		var u=clampf((age-.21)/3.84,0.,1.)
		var ease=.85*u+.15*smoothstep(0.,1.,u)
		shift+=(release_shift+flick)*(1.-ease)
	return maxf(0.,take_time(t)+shift)

func advance(hit):
	pending=false
	recovered_weight=time_strength()
	last_focus=cuff(cue)/Vector2(1280.,720.)
	release_shift=approach_shift()
	recovery_at=t
	swing=cuff(cue)
	sweep_sign=poses[cue][3]
	sweep_y=poses[cue][4]
	echo_at=t
	echo_ok=hit
	last_anchor=PAD
	judged=t
	if hit:
		combo+=1
		best=maxi(best,combo)
		var exact=absf(last_error)<.16
		var accent=cue in [0,2,4,6,8,10]
		strike_player.volume_db=-3. if exact else -5.
		strike_player.pitch_scale=.92 if accent else 1.07
		strike_player.play()
		drum(DRUMS[ARROWS.find(needs())],-7.)
		emphasis.volume_db=-8. if accent else -12.
		emphasis.pitch_scale=1. if accent else 1.23
		emphasis.play()
		if exact:perfect+=1
		else:good+=1
		points+=(1000 if exact else 600)+min(12,combo)*35
		feedback=GOLD
		judgement="绝妙" if exact else "合拍"
	else:
		combo=0
		feedback=PAPER
		judgement=""
	cue+=1

func update_song():
	if picking:return
	if choosing_index<chart.choices.size() and t>=chart.choices[choosing_index][0]:
		t=chart.choices[choosing_index][0]
		picking=true
		selection=0
		wrong_at=-1.
		wrong_index=-1
		solved_at=-1.
		choice_time=0.
		music.stream_paused=true
	sync_drums()

func sync_drums():
	if pending and remaining()<=.018:advance(true)
	while remaining() < -HIT:advance(false)

func strike(key):
	if key!=KEY_SPACE and key not in ARROWS:return
	if pending or t-last_tap<.11:return
	last_tap=t
	if current_move()<0 or absf(remaining())>HIT:return
	last_error=remaining()
	action=current_move()
	action_at=t
	# Early taps arm the accent. Late taps always sound immediately.
	if remaining()>.018:
		pending=true
		if remaining()>.13:drum("left",-18.)
	else:advance(true)

func draw_opera():
	var part=0
	for i in chart.parts.size():
		if t>=chart.parts[i]:part=i
	current_text=""
	line_id=0
	for line_data in chart.lines:
		if t>=line_data[0] and t<line_data[1]:
			speaker_prefix = line_data[4] + "："
			current_text = speaker_prefix + line_data[2]
			line_id=int(line_data[3])
			line_start=line_data[0]
			line_end=line_data[1]
			break
	close_weight=0.
	var video_time=video_clock()
	var focus=last_focus if cue>=poses.size() or t-recovery_at<.3 else cuff(cue)/Vector2(1280.,720.)
	var impact=sin(PI*clampf((t-recovery_at)/.18,0.,1.)) if echo_ok else 0.
	var effect=stage.sample(video_time,slow_weight,focus,impact)
	material=stage.mat if effect else null
	if stage.texture:
		var z=impact*.013
		draw_texture_rect(stage.texture,Rect2(-focus*FULL.size*z,FULL.size*(1.+z)),false)
	else:draw_texture_rect(HALL,FULL,false)
	clip_visible=false
	if choosing_index<chart.choices.size():
		var until=chart.choices[choosing_index][0]-t
		var offsets=cut_table[choosing_index]
		var length=(offsets.size()-1)/24.
		if picking or until<=length:
			material=null
			var pos=clampi(floori((length-until)*24.+.00001),0,offsets.size()-2)
			var a=int(offsets[pos])
			if a!=cut_index:
				cut_file.seek(a)
				var image=Image.new()
				if image.load_jpg_from_buffer(cut_file.get_buffer(int(offsets[pos+1])-a))==OK:
					if cut_texture==null:cut_texture=ImageTexture.create_from_image(image)
					else:cut_texture.update(image)
					cut_index=a
			if cut_texture!=null:
				clip_visible=true
				clip_frame=pos
				clip_row=choosing_index
				close_weight=smoothstep(0.,.14,length-until)
				if solved_at>=0. and picking:close_weight*=1.-smoothstep(.3,.53,choice_time-solved_at)
				draw_texture_rect(cut_texture,FULL,false,Color(1.,1.,1.,close_weight))
	front.part=part
