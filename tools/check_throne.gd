extends SceneTree
var g
var b
var folder="res://.build/newshow/play/"
var counter=0
func _initialize():run.call_deferred()
func key(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	g._input(e)
func click(x,y):
	var e=InputEventMouseButton.new()
	e.position=Vector2(x,y)
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	g._input(e)
func snap(label):
	g.queue_redraw()
	b.queue_redraw()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(folder+label+".jpg",.95)
func at(sec):
	b.speech=sec
	b.perform(.01)
func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	b=g.palace
	g.change(g.PALACE)
	for i in 6:
		key(KEY_RIGHT)
		key(KEY_SPACE)
	g._process(1.7)
	b.music.stop()
	if "--record" in OS.get_cmdline_user_args():
		await preview()
	else:await test()
	g.music.stop()
	g.emphasis.stop()
	for pl in g.drum_players:pl.stop()
	b.music.stop()
	await create_timer(.32).timeout
	g.queue_free()
	await create_timer(.2).timeout
	quit()
func test():
	at(2.)
	await snap("wide")
	g.offset=0.
	for i in b.scene.moves.size():
		var target_time=b.scene.moves[i][0]
		b.which=0
		while b.which<5 and b.scene.questions[b.which][0]<target_time:b.which+=1
		at(target_time-.33)
		await snap("wind%d"%i)
		assert(g.slow_weight>.97 and not b.choosing and g.close_weight==0.)
		if i%2:
			click(1000,412)
			assert(g.pending)
			at(target_time)
		else:
			at(target_time)
			key(KEY_SPACE)
		assert(g.cue==i+1 and g.echo_ok and absf(g.echo_at-target_time)<.01)
		at(target_time+.085)
		await snap("hit%d"%i)
		assert(absf(b.timeline(b.scene.film,target_time)-b.scene.film.filter(func(v):return v[0]==target_time)[0][1])<.02)
		at(target_time+1.3)
		g.video_clock()
		assert(g.slow_weight==0.)
	print("PASS 11 court drums, early taps, click, keyboard")
	for i in 5:
		b.which=i
		var row=b.scene.questions[i]
		at(row[0]-1.4)
		await snap("look%d"%i)
		b.music.play(row[0]-.1)
		at(row[0]+.03)
		assert(b.choosing and b.music.stream_paused)
		g._process(.32)
		await snap("choose%d"%i)
		var still=b.film.look_index
		assert(still/180==i and b.music.stream_paused)
		g._process(.12)
		await snap("hold%d"%i)
		assert(b.film.look_index==still)
		key(KEY_ESCAPE)
		key(KEY_ESCAPE)
		assert(b.music.stream_paused)
		key(KEY_1+(int(row[3])+1)%3)
		assert(b.wrong>=0. and b.accepted<0.)
		if i%2:click(250,332+int(row[3])*62)
		else:key(KEY_1+int(row[3]))
		g._process(.6)
		assert(not b.choosing and b.which==i+1 and not b.music.stream_paused)
		b.music.stop()
	print("PASS 5 choice pause/retry/answer/resume")
	b.music.play(b.scene.end-.25)
	await create_timer(.75).timeout
	assert(b.ended)
	await snap("finish")
	key(KEY_ENTER)
	assert(g.state==g.MENU)
	print("PASS curtain call")
func preview():
	var events=[]
	g.offset=0.
	var sections=[[[1,28.,34.],[1,36.,49.]],[[1,71.,77.],[1,85.,91.]],[[1,97.,112.],[1,129.,134.]],[[1,167.,174.]]]
	var segment=int(OS.get_cmdline_user_args()[-1])
	folder+="part%d/"%segment
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for pair in sections[segment]:
		var court=pair[0]==1
		var pos=pair[1]
		if court:
			g.change(g.PALACE)
			b.reveal=3.
			b.speaking=true
			while b.which<5 and b.scene.questions[b.which][0]<pos:b.which+=1
		else:
			g.entry_time=pos
			g.change(g.OPERA)
			g.music.stop()
		while g.cue<11 and g.chart.moves[g.cue][0]<pos:g.cue+=1
		while pos<pair[2]-.001:
			if g.paused:g.toggle()
			if court and b.choosing:
				if b.age>=1.3 and b.accepted<0.:
					key(KEY_1+int(b.scene.questions[b.which][3]))
					events.append([counter,"up"])
				b.perform(1./30.)
			else:
				if court:at(pos)
				else:
					g.t=pos
					g.update_song()
				if not b.choosing and g.remaining()<.001:
					events.append([counter,g.cue])
					key(KEY_SPACE)
				pos+=1./30.
			await snap("%04d"%counter)
			counter+=1
	print("PASS preview ",counter," events ",events)
