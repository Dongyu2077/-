extends Node2D

const HEAD=preload("res://assets/portrait/phoenix.png")
const COAT=preload("res://assets/portrait/brocade.png")
const EYES=preload("res://assets/portrait/eyes.png")
const LIPS=preload("res://assets/portrait/lips.png")
const JEWEL=preload("res://assets/portrait/tassel.png")
const HALL=preload("res://assets/cast/hall_focus.jpg")
const NECK=Vector2(365,475)
var seconds=0.
var mouth=0.
var determination=0.
var sorrow=0.
var eye_frame=0

func pose(d,weight,grief,resolve,amplitude):
	visible=weight>.001
	if not visible:return
	seconds=d
	sorrow=grief
	determination=resolve
	modulate.a=weight
	mouth=amplitude
	var gaze=.27+.14*sin(d*.86)-.24*grief
	gaze=lerpf(gaze,1.,smoothstep(8.4,11.3,d))
	for hit in [1.7,7.3,16.6,22.85]:
		var hold=1.1 if hit==7.3 else .07
		gaze*=1.-smoothstep(hit-.13,hit,d)*(1.-smoothstep(hit+hold,hit+hold+.21,d))
	eye_frame=roundi(clampf(gaze,0.,1.)*17)
	queue_redraw()

func _draw():
	var d=seconds
	var breath=sin(2.1*d)
	var lift=smoothstep(8.,12.,d)
	var turn=-.03-.106*sorrow+.187*lift+.009*breath
	var zoom=1.36+.07*smoothstep(0.,13.,d)
	var anchor=Vector2(868.-18.*lift,491.+sorrow*16.-lift*9.+breath*2.)
	draw_texture_rect(HALL,Rect2(-53,-48,1386,806),false,Color(.49,.42,.43))
	draw_rect(Rect2(0,0,1280,720),Color(.08,.01,.01,.18))
	var center=Transform2D(0.,anchor).scaled_local(Vector2.ONE*zoom)
	draw_set_transform_matrix(center)
	draw_texture(COAT,-NECK)
	var head=center*Transform2D(turn,Vector2.ZERO)*Transform2D(0.,-NECK)
	draw_set_transform_matrix(head)
	draw_texture(HEAD,Vector2.ZERO)
	var src=Rect2((eye_frame%6)*138,floori(eye_frame/6.)*111,138,111)
	draw_texture_rect_region(EYES,Rect2(119,276,138,111),src)
	draw_texture_rect_region(LIPS,Rect2(164,462,84,64),Rect2(roundi(mouth*11)*84,0,84,64))
	var tear=smoothstep(2.4,8.7,d)
	var drop=Vector2(181.-tear*7.,365.+tear*71.)
	var light=sin(PI*tear)
	if light>.01:
		draw_line(drop-Vector2(-1,15),drop,Color(1,.95,.88,.49*light),1.,true)
		draw_circle(drop,3.2,Color(.65,.83,.92,.57*light),true,-1,true)
		draw_circle(drop-Vector2(.9,1.1),1.25,Color(1,1,.93,light),true,-1,true)
	var bob=.017*sin(d*3.1)+.065*sin(d*4.)*determination*(1.-smoothstep(11.,14.,d))
	draw_set_transform_matrix(head*Transform2D(-turn+bob,Vector2(67,196)))
	draw_texture(JEWEL,Vector2(-59,-2))
