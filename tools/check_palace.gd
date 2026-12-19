extends SceneTree
var g
var b
var path="res://.build/palace/"
var count=0
var video=false
func _initialize():run.call_deferred()
func key(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	g._input(e)
func click(pt):
	var e=InputEventMouseButton.new()
	e.position=pt
	e.pressed=true
	e.button_index=MOUSE_BUTTON_LEFT
	g._input(e)
func snap(label):
	g.queue_redraw()
	b.queue_redraw()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(path+label+".jpg",.96)
func show_frames(n):
	if not video:return
	for j in n:
		if g.paused:g.toggle()
		g._process(1./24.)
		if b.speaking:
			b.music.stop()
			b.speech=maxf(0.,b.reveal-1.62)
		await snap("%04d"%count)
		count+=1
func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	video="--record" in OS.get_cmdline_user_args()
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	b=g.palace
	key(KEY_DOWN)
	await snap("menu")
	key(KEY_ENTER)
	assert(g.state==g.PALACE)
	await snap("start")
	await show_frames(24)
	for n in 6:
		var i=b.pieces[n]
		var at=b.tray(i)
		var dest=b.center(i)
		click(at)
		assert(b.selected==i)
		if n==0:
			await snap("hint")
			b.release(Vector2.ZERO)
			assert(b.fixed.is_empty())
			click(at)
		await show_frames(5)
		for j in 13:
			g.mouse=at.lerp(dest,smoothstep(0.,12.,j))
			await show_frames(1)
		if n%2==1 and not video:
			b.release(at)
			click(dest)
		else:
			var up=InputEventMouseButton.new()
			up.position=dest
			up.button_index=MOUSE_BUTTON_LEFT
			g._input(up)
		assert(b.fixed.size()==n+1)
		if n==2:await snap("middle")
		await show_frames(9)
	assert(b.reveal>=0.)
	await show_frames(178)
	g._process(1.7)
	assert(b.speaking)
	await snap("dialogue")
	if not video:
		assert(b.music.playing)
		key(KEY_ESCAPE)
		assert(b.music.stream_paused)
		key(KEY_ESCAPE)
		b.which=5
		b.music.play(b.scene.end-.24)
		await create_timer(.6).timeout
		assert(b.ended)
		await snap("end")
		click(Vector2(510,515))
		for j in 60:
			b.start_round()
			for k in 6:
				key(KEY_RIGHT)
				key(KEY_SPACE)
			assert(b.fixed.size()==6)
		b.start_round()
		key(KEY_ESCAPE)
		key(KEY_DOWN)
		key(KEY_ENTER)
		assert(g.state==g.MENU)
		g.change(g.WON)
		key(KEY_ENTER)
		assert(g.state==g.PALACE)
	print("PASS palace ", count)
	for player in g.drum_players:player.stop()
	g.emphasis.stop()
	g.music.stop()
	b.music.stop()
	await create_timer(.25).timeout
	g.queue_free()
	await create_timer(.2).timeout
	quit()
