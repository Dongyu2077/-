extends "res://scripts/ink.gd"
# Draw interface elements above the independently skinned character.
@onready var g=get_parent()
var part=0
var foot=Vector2.ZERO

func _init():
	music.free()

func _draw():
	t=g.t
	mouse=g.mouse
	if g.state==g.OPERA:
		if g.picking:draw_picker()
		else:draw_hud()
	if g.state==g.PALACE and g.palace.speaking and not g.palace.ended and not g.palace.choosing:
		draw_hud()
	if g.state in [g.FILM,g.OPERA,g.ENCORE,g.PALACE]:settings_icon()
	if g.paused:draw_settings()

func draw_hud():
	if g.slow_weight>.01:draw_suspended()
	if g.echo_ok and t-g.echo_at<.94:
		var age=t-g.echo_at
		if age<.24:
			var u=age/.24
			glow(g.swing.x,g.swing.y,68.+u*31.,Color(1.,.77,.36,.77*(1.-u)))
		draw_ribbon(age)
		if age<.31:
			var r=age/.31
			draw_arc(g.swing,9.+r*87.,0,TAU,68,Color(GOLD,.78*(1.-r)),2.,true)
			for i in 20:
				var vec=Vector2.from_angle(TAU*i/20.)
				var pos=g.swing+vec*(12.+(1.-pow(1.-r,2.))*(55.+i%5*16.))
				draw_line(pos,pos+vec*16.*(1.-r),Color(PAPER,.8*(1.-r)),2.,true)
	var progress=clampf(t/g.chart.end,0.,1.)
	for i in 68:box(0,i,1280,1,Color(.05,.012,.012,.8*(1.-i/68.)))
	box(0,717,1280,3,Color("2b1316"))
	box(0,717,1280*progress,3,GOLD)
	for mark in g.chart.parts:gem(1280.*mark/g.chart.end,717,3.6,PAPER)
	if g.close_weight<.08:
		box(37,19,4,23,RED)
		if g.court_mode:
			var j=0
			for k in g.chart.parts.size():
				if t>=g.chart.parts[k]:j=k
			txt("第二幕   ·   "+["传召","上殿","对笑","架刀","惊变","盼归"][j],53,30,26,PAPER,0,0)
		else:txt("第一幕   ·   "+["父女对答","斥父","抗旨拒婚","定计佯疯","装疯试父","唤夫","打鬼","回房"][part],53,30,26,PAPER,0,0)
	if g.current_move()>=0 and g.remaining()<=g.cue_span():
		draw_cue(g.PAD)
	if t-g.echo_at<.38 and g.echo_ok:
		var f=clampf((t-g.echo_at)/.38,0.,1.)
		var center=g.PAD
		var alpha=(1.-f)*(1.-g.close_weight*.65)
		draw_arc(center,36.+30.*f,0,TAU,72,Color(GOLD,alpha),2.4,true)
		for n in 8:
			var a=Vector2.from_angle(n*TAU/8.)
			draw_line(center+a*(33.+26.*f),center+a*(42.+25.*f),Color(PAPER,alpha),1.9,true)
		if f<.45:drum_face(center,1.-f/.45,.9+f*.28)
	if g.court_mode:return
	for j in range(100):
		box(0,619+j,1280,1,Color(.036,.012,.015,smoothstep(0.,87.,j)*.96))
	if g.current_text!="":
		var line=g.current_text
		var pct=clampf((t-g.line_start)/(g.line_end-g.line_start),0.,1.)
		var prefix_length: int = g.speaker_prefix.length()
		var highlighted: float = prefix_length + pct * (line.length() - prefix_length)
		for j in line.length():
			var x=640+(j-(line.length()-1)*.5)*37
			txt(line[j],x,678,32,BLACK)
			txt(line[j],x+1,675,32,BLACK)
			txt(line[j],x,675,32,GOLD if j <= highlighted else PAPER)
	
	if t>g.chart.end-2.:draw_rect(FULL,Color(BLACK,smoothstep(g.chart.end-2.,g.chart.end,t)))

func draw_suspended():
	var a=g.slow_weight
	var clock=g.video_clock()
	# Suspended silk dust in the wings. Keep the performers and rhythm ring clear.
	for i in 71:
		var x=fposmod(i*374.72+cos(clock*.82+i)*15.,1330.)-25.
		var y=fposmod(i*213.407-clock*(12.+i%11),680.)
		if x>330. and x<990.:continue
		var p=Vector2(x,y)
		if p.distance_to(g.PAD)<92.:continue
		var light=(.58+.29*sin(clock*2.+i))*a
		var size=1.+fposmod(i*6.317,2.6)
		gem(x,y,size,Color(1.,.87,.51,light))
		if i%3==0:glow(x,y,size*6.,Color(1.,.64,.24,.38*light))
	for i in 18:
		var x=35.+fposmod(i*217.37,1190.)
		var y=80.+fposmod(i*183.13,520.)
		if x>222. and x<1058.:continue
		var dir=(Vector2(x,y)-Vector2(640,340)).normalized()
		var start=Vector2(x,y)+dir*sin(clock*2.1+i)*21.
		draw_line(start,start+dir*(24+i%4*15),Color(.84,.94,1.,.23*a),1.2,true)


func drum_face(p,a,k):
	draw_circle(p+Vector2(0,3),38*k,Color(.10,.024,.016,.9*a),true,-1,true)
	draw_circle(p,36*k,Color(.38,.055,.04,a),true,-1,true)
	draw_circle(p,31*k,Color(.78,.145,.087,a),true,-1,true)
	draw_arc(p,35.5*k,0,TAU,72,Color(GOLD,a),1.6,true)
	draw_arc(p,27*k,0,TAU,72,Color(1.,.64,.30,a*.64),1.,true)
	for n in 16:
		draw_circle(p+Vector2.from_angle(n*TAU/16.)*31.8*k,1.32*k,Color(GOLD,a),true,-1,true)
	# Pair of lacquered sticks.
	for sign_x in [-1.,1.]:
		var v=Vector2(sign_x*.68,-.84)
		draw_line(p-v*14*k,p+v*12*k,Color(PAPER,a),3.1*k,true)
		draw_circle(p+v*12*k,3.5*k,Color(PAPER,a),true,-1,true)

func draw_cue(p):
	var ratio=g.cue_progress()
	var opacity=smoothstep(0.,.08,ratio)*(1.-smoothstep(.24,.37,-g.remaining()))
	var compression=maxf(0.,1.-(t-g.last_tap)/.12)
	var radius=36.+48.*(1.-ratio)
	var ready=smoothstep(0.,.38,g.HIT-absf(g.remaining()))
	if g.pending:ready=1.
	if ready>0.:glow(p.x,p.y,92,Color(1.,.63,.12,ready*.62))
	drum_face(p,opacity,1.-compression*.075)
	draw_arc(p,radius,0,TAU,96,Color(.15,.038,.01,opacity*.67),5.,true)
	draw_arc(p,radius,0,TAU,96,Color(1.,.856,.51,opacity),2.5,true)
	# Keep the instruction until the first successful stroke.
	if g.perfect+g.good==0:
		txt("光圈合拢时",p.x,p.y+101,20,Color(BLACK,opacity),1)
		txt("光圈合拢时",p.x,p.y+99,20,Color(PAPER,opacity),1)
	var prompt="按空格击鼓" if g.perfect+g.good==0 else "空格"
	var y=p.y+(129 if g.perfect+g.good==0 else 102)
	txt(prompt,p.x,y+2,24,Color(BLACK,opacity),1)
	txt(prompt,p.x,y,24,Color(GOLD.lerp(PAPER,ready),opacity),1)

func silk_path(f):
	var sign_x=g.sweep_sign
	var r=g.swing
	if g.close_weight>.1:r=Vector2(r.x,584.)
	var v=Vector2(sign_x*(355.*f-104.*sin(PI*f)), -168.*sin(f*PI*.97)+54.*sin(TAU*f))
	if g.sweep_y>0.:v.y=-v.y*.57
	if g.action==5:v.x*=.85
	return r+v

func draw_ribbon(age):
	# A tapered silk band with drifting embroidery and free gold flecks.
	var u=clampf(age/.92,0.,1.)
	var end=1.-pow(1.-clampf(u/.55,0.,1.),2.8)
	var start=smoothstep(.09,.9,u)
	if end-start<.006:return
	var opacity=(1.-smoothstep(.24,.91,u))*(1.-g.close_weight*.42)
	var top=PackedVector2Array()
	var bottom=PackedVector2Array()
	for j in 40:
		var f=j/39.
		var a=lerpf(start,end,f)
		var v=silk_path(a)
		var n=(silk_path(a+.01)-silk_path(a-.01)).normalized().orthogonal()
		var radius=(11.+7.*cos(a*12.-u*7.))*sin(f*PI)
		top.append(v+n*radius)
		bottom.append(v-n*radius)
	for j in range(1,40):
		var col=Color(1.,.88,.73,opacity*(.28+.25*sin(j*.37-u*7.)))
		draw_colored_polygon(PackedVector2Array([top[j-1],bottom[j-1],bottom[j],top[j]]),col)
	draw_polyline(top,Color(1.,.98,.85,opacity*.88),2.,true)
	draw_polyline(bottom,Color(1.,.69,.29,opacity*.88),1.5,true)
	for j in 48:
		var phase=fposmod(j*.61803,1.)
		var v=u-.31*phase
		if v<0.:continue
		var q=silk_path(phase)+Vector2.from_angle(j*14.37)*v*(50.+j%9*16.)+Vector2(g.sweep_sign*50.*v,145.*v*v-67.*v)
		var light=(1.-v)*opacity
		if j%4==0:
			glow(q.x,q.y,15.,Color(1.,.59,.19,.52*light))
			gem(q.x,q.y,3.6*light,Color(1.,.94,.68,light))
		else:draw_circle(q,1.+j%3*.34,Color(1.,.69+.22*phase,.32,light),true,-1,true)

func draw_picker():
	var n=g.choosing_index
	var item=g.chart.choices[n]
	var focus=g.choice_time
	var solved=g.solved_at>=0.
	var rise=smoothstep(0.,.19,focus)
	var alpha=rise*(1.-smoothstep(.30,.53,focus-g.solved_at) if solved else 1.)
	for x in range(0,830,3):
		var shade=(1.-smoothstep(.16,.94,x/830.))*.73
		box(x,0,3,720,Color(.055,.012,.017,shade*alpha))
	var left=g.PICK_X
	txt("接唱    "+["壹","贰","叁","肆","伍","陆"][n],left,185,19,Color(GOLD,alpha),0,0)
	line(left+105,184,left+249,184,Color(GOLD,.45*alpha))
	gem(left+253,184,3.,Color(GOLD,alpha))
	var phrase=item[1]+("＿＿" if not solved else item[3][int(item[4])])+item[2]
	if n==5:phrase="呸！真真的多事啊" if not solved else item[3][int(item[4])]
	txt(phrase,left,244,31,Color(PAPER,alpha),0,0)
	for i in item[3].size():
		var selected=g.selection==i
		var wrong=i==g.wrong_index and g.wrong_at>=0. and focus-g.wrong_at<.52 and not solved
		var y=g.PICK_Y+i*g.PICK_STEP
		var x=left+(sin((focus-g.wrong_at)*45)*4. if wrong else 0.)
		var tint=Color("ff856e") if wrong else (Color("ffdb92") if selected else Color("f4e6ce"))
		if selected:gem(x+3,y,4.2,Color(tint,alpha))
		txt(str(i+1),x+28,y,17,Color(tint,.85*alpha),2)
		txt(item[3][i],x+56,y+1,25,Color(.07,.02,.02,alpha*.7),0,0)
		txt(item[3][i],x+55,y,25,Color(tint,alpha),0,0)

func draw_settings():
	draw_rect(FULL,Color(0,0,0,.68))
	box(351,94,578,532,Color("161312"))
	draw_rect(Rect2(358,101,564,518),Color(GOLD,.65),false,1)
	txt("设  置",640,163,36,PAPER)
	for i in 2:
		var y=g.ROWS[i]
		var f=g.volume if i==0 else .5+g.offset*2.5
		var col=GOLD if g.cursor==i else PAPER
		txt(["总音量","判定偏移"][i],465,y,23,col)
		line(548,y,788,y,Color("504238"),5)
		line(548,y,548+f*240,y,GOLD,5)
		gem(548+f*240,y,10,col)
		txt("%d%%"%roundi(g.volume*100) if i==0 else "%+d ms"%roundi(g.offset*1000),846,y,17,col,2)
	option("返  回" if g.state==g.MENU else "继续游戏",640,g.ROWS[2],g.cursor==2)
	if g.can_skip():
		option("跳过第二幕" if g.state == g.PALACE else "跳过第一幕",640,g.ROWS[3],g.cursor==3)
	if g.state!=g.MENU:
		var i=4 if g.can_skip() else 3
		option("返回主菜单",640,g.ROWS[i],g.cursor==i)
	txt("Esc  关闭设置   ·   F11  全屏" + ("   ·   PgUp / PgDn  换段" if g.state==g.OPERA else ""),640,575,15,Color(GOLD,.76),1)
