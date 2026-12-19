extends SceneTree
var g
var path="res://.build/check/"
func _initialize():run.call_deferred()
func key(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	g._input(e)
func click(x,y):
	var e=InputEventMouseButton.new()
	e.position=Vector2(x,y)
	e.pressed=true
	e.button_index=MOUSE_BUTTON_LEFT
	g._input(e)
func snap(label):
	g.queue_redraw()
	await RenderingServer.frame_post_draw
	if label!="":root.get_texture().get_image().save_jpg(path+label+".jpg",.96)
func begin(at=0.):
	g.entry_time=at
	g.change(g.OPERA)
	g.music.stop()
func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.offset=0.
	g.pref=ConfigFile.new()
	key(KEY_DOWN)
	key(KEY_ENTER)
	await snap("menu_settings")
	key(KEY_DOWN)
	key(KEY_ENTER)
	assert(g.state==g.WON and g.skipped)
	g.change(g.MENU)
	key(KEY_ENTER)
	assert(g.state==g.FILM)
	key(KEY_ESCAPE)
	click(640,451)
	assert(g.state==g.WON and g.skipped)
	print("PASS menu and intro skip")
	begin()
	for calibration in [-.2,0.,.2]:
		for error in [-.35,0.,.35,.371]:
			begin()
			g.offset=calibration
			g.choosing_index=g.chart.choices.size()
			for i in g.chart.moves.size():
				var beat=g.chart.moves[i][0]+calibration
				g.t=beat
				assert(absf(g.video_clock()*24.-g.poses[i][0])<.001)
				g.t=beat+error
				var last=g.video_clock()
				if error>.37:g.advance(false)
				else:key(KEY_SPACE)
				assert(absf(g.video_clock()-last)<.001)
				for step in 245:
					g.t+=1./60.
					var now=g.video_clock()
					assert(now>=last-.00001)
					last=now
	print("PASS 132 calibrated stroke timelines including misses")
	g.offset=0.
	begin()
	var events=[]
	for e in g.chart.moves:events.append([e[0],0])
	for row in g.chart.choices:events.append([row[0],1])
	events.sort_custom(func(a,b):return a[0]<b[0])
	for evt in events:
		var at=evt[0]
		if evt[1]==0:
			g.t=at-.28
			g.update_song()
			assert(not g.picking)
			assert(g.slow_lag()>.3)
			var before=g.video_clock()
			await snap("slow%d"%g.cue)
			assert(g.slow_weight>.99 and not g.clip_visible and g.stage.buffered==g.stage.frame)
			var n=g.cue
			g.t=at
			var during=g.video_clock()
			assert(absf(during*24.-g.poses[n][0])<.001)
			assert(during-before>.018 and during-before<.036)
			if n%2:key(KEY_SPACE)
			else:click(1000,400)
			assert(g.cue==n+1 and g.perfect==n+1)
			assert(absf(g.video_clock()-during)<.001 and during-before<.15)
			g.t+=.27
			await snap("silk%d"%n)
			assert(g.video_clock()-during>.25)
			assert(not g.clip_visible and g.close_weight==0.)
			g.t=at+4.06
			assert(absf(g.take_time(g.t)+g.approach_shift()-g.video_clock())<.001)
		else:
			var n=g.choosing_index
			g.t=at-1.98
			await snap("")
			assert(not g.clip_visible and not g.picking)
			var last=-1
			for j in 45:
				g.t=at-1.875+(j+.1)/24.
				g.update_song()
				await snap(("clip%d-%d"%[n,j]) if j in [3,22,44] else "")
				assert(g.clip_visible and not g.picking and g.clip_frame==j and g.cut_index>last)
				last=g.cut_index
			g.music.play(at)
			g.t=at+.02
			g.update_song()
			g._process(.65)
			print("choice ",n," time ",g.t," paused ",g.music.stream_paused)
			assert(g.picking and g.t==at and g.music.stream_paused)
			await snap("choice%d"%n)
			assert(g.clip_frame==44 and last==g.cut_index)
			g._process(2.)
			await snap("")
			assert(g.t==at and g.cut_index==last)
			var correct=int(g.chart.choices[n][4])
			assert(g.options().size()==3)
			for j in 3:
				assert(g.options().count(g.options()[j])==1)
				assert(g.choice_at(Vector2(200,g.PICK_Y+g.PICK_STEP*j))==j)
			key(KEY_1+(correct+1)%g.options().size())
			g._process(.2)
			assert(g.solved_at<0. and g.picking)
			if n==0:
				await snap("retry")
				key(KEY_ESCAPE)
				await snap("settings")
				key(KEY_ESCAPE)
				assert(g.picking and not g.paused and g.music.stream_paused)
			if n%2:key(KEY_1+correct)
			else:click(213,g.PICK_Y+correct*g.PICK_STEP)
			assert(g.solved_at>=0. and g.answered==n+1)
			g._process(.12)
			await snap("solved%d"%n)
			g._process(.5)
			assert(not g.picking and not g.music.stream_paused and g.choosing_index==n+1)
			g.music.stop()
	print("PASS ",g.perfect," beats, slow/restore, zero beat closeups and ",g.answered," choices, wrong and correct")
	g.t=g.chart.end+.1
	g._process(.01)
	assert(g.state==g.WON and not g.skipped)
	await snap("final")
	begin(g.chart.choices[1][0]-.1)
	g.t+=.11
	g.update_song()
	assert(g.picking)
	g.points=1234
	key(KEY_ESCAPE)
	click(640,451)
	assert(g.state==g.WON and g.points==1234 and g.skipped and not g.picking)
	await snap("skipped")
	key(KEY_ENTER)
	assert(g.state==g.OPERA and not g.skipped and g.points==0)
	g.music.stop()
	key(KEY_ESCAPE)
	key(KEY_DOWN)
	key(KEY_ENTER)
	assert(g.state==g.WON and g.skipped)
	print("PASS choice skip, stage skip, scoring and restart")
	g.music.stop()
	g.queue_free()
	await create_timer(.25).timeout
	quit()
