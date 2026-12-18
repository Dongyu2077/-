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
	points=g.points
	if g.state==g.OPERA:draw_hud()
	if g.state in [g.FILM,g.OPERA,g.ENCORE]:settings_icon()
	if g.paused:draw_settings()

func draw_hud():
	if g.close_weight<.08:
		box(0,0,1280,58,Color("130906a8"))
		txt("第一幕   ·   "+["父女相争","抗旨拒婚","定计佯疯","装疯试父","唤夫指石","赵高收场"][part],38,30,26,PAPER,0,0)
		txt("%02d 连韵    %06d"%[g.combo,g.points],1178,31,20,PAPER,1,1)
		if g.current_move()>=0 and g.remaining()<=g.cue_span():
			if g.displayed_key!=g.cue:
				g.cue_anchor=g.view_origin(foot,g.ARROWS.find(g.needs()),false)
				g.displayed_key=g.cue
			draw_cue(g.cue_anchor,g.current_move())
			g.echo_pos=g.cue_anchor
		if t-g.judged<.48:
			txt(g.judgement,g.last_anchor.x,g.last_anchor.y+76-(t-g.judged)*42,26,g.feedback)
	for j in range(100):
		box(0,619+j,1280,1,Color(.036,.012,.015,.91*j/100.))
	if g.current_text!="":
		var line=g.current_text
		var pct=clampf((t-g.line_start)/(g.line_end-g.line_start),0.,1.)
		for j in line.length():
			var x=640+(j-(line.length()-1)*.5)*37
			txt(line[j],x,661,32,BLACK)
			txt(line[j],x,659,32,GOLD if j<=pct*line.length() else PAPER)
	if t<5.5:txt("金环走满时轻按方向键，随唱腔击鼓",640,697,17,PAPER,1)
	if t>g.chart.end-2.:draw_rect(FULL,Color(BLACK,smoothstep(g.chart.end-2.,g.chart.end,t)))

func draw_cue(p,k):
	var ratio=g.cue_progress()
	var start=-PI*.5
	var end=start+TAU*ratio
	var ready=absf(g.remaining())<=g.HIT
	var key_label=g.MARKS[g.ARROWS.find(g.needs())]
	var rim=Color("ffe099") if not ready else Color("fff5cd")
	if k==4:rim=Color("fff4df")
	if ready:glow(p.x,p.y,87,Color(1,.65,.14,.7))
	draw_circle(p,52,Color("231009",.93),true,-1,true)
	draw_circle(p,39,RED if ready else Color("402014"),true,-1,true)
	draw_arc(p,39,0,TAU,96,Color(GOLD,.77),1.4,true)
	draw_arc(p,46,0,TAU,96,Color("765033"),5,true)
	if ratio>.002:draw_arc(p,46,start,end,96,rim,5,true)
	var tip_pos=p+Vector2.from_angle(end)*46
	draw_circle(tip_pos,4.3,Color.WHITE,true,-1,true)
	gem(p.x,p.y-49,5,GOLD)
	txt(key_label,p.x,p.y-10,33,PAPER,1)
	txt(g.MOVE[k],p.x,p.y+16,17,rim)


func draw_settings():
	draw_rect(FULL,Color(0,0,0,.68))
	box(351,132,578,452,Color("161312"))
	draw_rect(Rect2(358,139,564,438),Color(GOLD,.65),false,1)
	txt("设  置",640,193,36,PAPER)
	for i in 2:
		var y=270+i*73
		var f=g.volume if i==0 else .5+g.offset*2.5
		var col=GOLD if g.cursor==i else PAPER
		txt(["总音量","判定偏移"][i],465,y,23,col)
		line(548,y,788,y,Color("504238"),5)
		line(548,y,548+f*240,y,GOLD,5)
		gem(548+f*240,y,10,col)
		txt("%d%%"%roundi(g.volume*100) if i==0 else "%+d ms"%roundi(g.offset*1000),846,y,17,col,2)
	option("返  回" if g.state==g.MENU else "继续游戏",640,432,g.cursor==2)
	if g.state!=g.MENU:option("返回主菜单",640,492,g.cursor==3)
	txt("Esc  关闭设置      ·      F11  全屏",640,548,15,Color(GOLD,.76),1)
