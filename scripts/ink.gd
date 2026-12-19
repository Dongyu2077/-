extends Node2D

const PAPER = Color("ffebc9")
const GOLD = Color("edbc77")
const RED = Color("d43928")
const BLACK = Color("100e10")
const CYAN = Color("79effb")
const FULL = Rect2(0,0,1280,720)
const TITLE = preload("res://output/imagegen/title.png")
const HALL=preload("res://assets/cast/hall.png")
var brush = SystemFont.new()
var sans = SystemFont.new()
var digits = SystemFont.new()
var t = 0.0
var paused = false
var cursor = 0
var mouse = Vector2(-50,-50)
var music = AudioStreamPlayer.new()
var sounds = {}
var view=Transform2D.IDENTITY
var halo=GradientTexture2D.new()

func place(pos,rotation=0.,scale_xy=Vector2.ONE):
	draw_set_transform_matrix(view*Transform2D(rotation,pos).scaled_local(scale_xy))

var best = 0
var points = 0

func setup():
	halo.width=128
	halo.height=128
	halo.fill=GradientTexture2D.FILL_RADIAL
	halo.fill_from=Vector2(.5,.5)
	halo.fill_to=Vector2(1.,.5)
	halo.gradient=Gradient.new()
	halo.gradient.offsets=PackedFloat32Array([0.,.22,.5,.75,1.])
	halo.gradient.colors=PackedColorArray([Color(1,1,1,.74),Color(1,1,1,.51),Color(1,1,1,.22),Color(1,1,1,.052),Color(1,1,1,0)])
	brush.font_names = ["KaiTi","STKaiti","Kaiti SC","SimSun"]
	sans.font_names = ["Microsoft YaHei","PingFang SC","Noto Sans CJK SC"]
	digits.font_names = ["Consolas","Courier New"]
	add_child(music)

func play(key):
	music.stop()
	music.stream = load("res://assets/"+key+".ogg")
	music.stream.loop = key=="menu"
	music.play()

func txt(s,x,y,size,c=PAPER,font=0,align=0.5):
	var f = [brush,sans,digits][font]
	var a = f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size)
	var pos = Vector2(x-a.x*align,y+(f.get_ascent(size)-f.get_descent(size))*.5).round()
	draw_string(f,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func line(x,y,u,v,c,w=1.0):
	draw_line(Vector2(x,y),Vector2(u,v),c,w,true)

func poly(a,c):
	if a.size()==3 and absf((a[1]-a[0]).cross(a[2]-a[0]))<.001:return
	draw_colored_polygon(PackedVector2Array(a),c)

func box(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func gem(x,y,r,c):
	if r<.5:return
	poly([Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r),Vector2(x-r,y)],c)

func oval(x,y,rx,ry,c):
	place(Vector2(x,y),0,Vector2(rx,ry))
	draw_circle(Vector2.ZERO,1,c)
	place(Vector2.ZERO)

func glow(x,y,r,c):
	if r>0.:draw_texture_rect(halo,Rect2(x-r,y-r,r*2,r*2),false,c)

func dust(start,h,count,c):
	for i in count:
		var x = fposmod(i*179.3+17*sin(t*.7+i),1280)
		var y = start+fposmod(303.5*i-t*(8+i%21),h)
		draw_circle(Vector2(x,y),.6+i%5*.32,Color(c,.36+.3*sin(i+t*2)))

func option(s,x,y,on):
	if on:
		for i in 42:
			var a = (1.0-pow(i/42.0,2))*.82
			box(x+i*4,y-21,4,42,Color("aa271c",a))
			box(x-4-i*4,y-21,4,42,Color("aa271c",a))
		line(x-110,y,x-82,y,GOLD)
		line(x+82,y,x+110,y,GOLD)
		gem(x-115,y,4,GOLD)
		gem(x+115,y,4,GOLD)
	txt(s,x,y,29 if on else 26,PAPER if on else Color("ddc7ab"))

func settings_icon():
	var p = Vector2(1232,37)
	var hover = mouse.distance_to(p)<28 and not paused
	draw_circle(p,22,Color("0c1014",.84))
	draw_arc(p,21,0,TAU,48,PAPER if hover else Color(GOLD,.6),1.4,true)
	for i in range(8):
		draw_line(p+Vector2.from_angle(i*PI/4)*8,p+Vector2.from_angle(i*PI/4)*12,PAPER,4,true)
	draw_arc(p,8,0,TAU,36,PAPER,3,true)
	draw_circle(p,2,PAPER)
