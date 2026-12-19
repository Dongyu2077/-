extends "res://scripts/throne.gd"

const ART=preload("res://assets/act2/palace.jpg")
const BOARD=Rect2(240,135,800,450)
const EMPTY_TINT=Color(.17,.145,.13)
const CELL=Vector2(800./3.,225.)
var pieces=[]
var fixed=[]
var shapes=[]
var selected=-1
var dragging=false
var origin=Vector2.ZERO
var flash=-2.
var last_piece=-1
var reveal=-1.
var speaking=false
func _ready():
	setup()
	setup_performance()
	for i in 6:shapes.append(outline(i))

func center(i):
	return BOARD.position+(Vector2(i%3,floori(i/3.))+Vector2(.5,.5))*CELL

func tray(i):
	var slot=pieces.find(i)
	return Vector2(117 if slot<3 else 1163,164+196*(slot%3))

func outline(i):
	var points=PackedVector2Array()
	var corners=[Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]
	var signs=[0 if i<3 else 1,0 if i%3==2 else -1,0 if i>=3 else -1,0 if i%3==0 else 1]
	for k in 4:
		var a=corners[k]*CELL*.5
		var b=corners[(k+1)%4]*CELL*.5
		points.append(a)
		if signs[k]==0:continue
		var dir=(b-a).normalized()
		var norm=Vector2(-dir.y,dir.x)*signs[k]
		for j in range(31):
			var ang=lerpf(-.75,PI+.75,j/30.)
			points.append((a+b)*.5-dir*cos(ang)*21.+norm*(sin(ang)+sin(.75))*21.)
	return points

func start_round():
	t=0.
	music.stop()
	fixed.clear()
	pieces=[2,3,1,4,0,5]
	pieces.shuffle()
	selected=-1
	dragging=false
	flash=-2.
	reveal=-1.
	speaking=false
	reset_performance()
	queue_redraw()

func tick(delta):
	t+=delta
	if reveal>=0.:
		reveal+=delta
		if reveal>=1.62 and not speaking:
			speaking=true
			music.play()
		if speaking:perform(delta)
	queue_redraw()

func piece_at(pt):
	for i in 6:
		if i not in fixed and Geometry2D.is_point_in_polygon((pt-tray(i))/.59,shapes[i]):return i
	return -1

func fit(pt):
	if selected<0:return
	var pos=(pt-center(selected)).abs()
	if pos.x>CELL.x*.57 or pos.y>CELL.y*.60:return
	last_piece=selected
	fixed.append(selected)
	selected=-1
	flash=t
	g.drum("up" if fixed.size()==6 else "left",-7.)
	if fixed.size()==6:
		reveal=0.
		g.emphasis.pitch_scale=1.
		g.emphasis.volume_db=-8.
		g.emphasis.play()

func release(pt):
	if not dragging:return
	dragging=false
	if origin.distance_to(pt)>10.:fit(pt)

func click(pt):
	if ended:
		if absf(pt.y-515)<35:
			if absf(pt.x-508)<110:g.change(g.PALACE)
			elif absf(pt.x-772)<110:g.change(g.MENU)
		return
	if speaking:
		act_click(pt)
		return
	if reveal>=0.:return
	var id=piece_at(pt)
	if id>=0:
		selected=id
		dragging=true
		origin=pt
		g.drum("right",-16.)
	elif BOARD.has_point(pt):fit(pt)

func press(k):
	if ended:
		if k in [KEY_SPACE,KEY_ENTER]:g.change(g.MENU)
		elif k==KEY_R:g.change(g.PALACE)
		return
	if speaking:
		act_key(k)
		return
	if reveal>=0.:return
	if k in [KEY_LEFT,KEY_UP,KEY_DOWN,KEY_RIGHT,KEY_TAB]:
		var dir=-1 if k in [KEY_LEFT,KEY_UP] else 1
		var j=pieces.find(selected)
		for n in 6:
			j=posmod(j+dir,6)
			if pieces[j] not in fixed:
				selected=pieces[j]
				break
	elif k in [KEY_SPACE,KEY_ENTER]:
		if selected<0:press(KEY_RIGHT)
		else:fit(center(selected))

func tile(i,at,scale_factor,col,border):
	var pts=PackedVector2Array()
	var uv=PackedVector2Array()
	for v in shapes[i]:
		pts.append(at+v*scale_factor)
		uv.append((center(i)-BOARD.position+v)/BOARD.size)
	draw_colored_polygon(pts,col,uv,ART)
	pts.append(pts[0])
	draw_polyline(pts,border,1.7,true)

func _draw():
	mouse=g.mouse
	if reveal<0.:
		draw_texture_rect(ART,FULL,false,Color(.21,.16,.14))
		draw_rect(FULL,Color(.07,.009,.005,.34))
		dust(0,720,64,GOLD)
		for x in [-1,1]:
			var c=640+175*x
			line(c,65,c+90*x,65,Color(GOLD,.6))
			gem(c,65,4.,GOLD)
		txt("第二幕   ·   金殿",640,65,34,PAPER)
		draw_rect(BOARD.grow(11),Color("200d08"))
		for k in [5,10]:draw_rect(BOARD.grow(k),Color("b78a49"),false,1.3)
		draw_texture_rect(ART,BOARD,false,EMPTY_TINT)
		for i in 6:
			if i not in fixed:tile(i,center(i),1.,EMPTY_TINT,Color("976c3e"))
		for i in fixed:tile(i,center(i),1.,Color.WHITE,Color(GOLD,.34))
		var hover=piece_at(mouse)
		for i in 6:
			if i in fixed:continue
			var active=i==selected
			if active:
				var pulse=.5+.5*sin(t*5.)
				tile(i,center(i),1.,Color(.61,.53,.44),Color(1.,.86,.45,.75+pulse*.25))
			if active and dragging and origin.distance_to(mouse)>10.:continue
			tile(i,tray(i),.59,Color.WHITE,PAPER if active or hover==i else GOLD)
		if selected>=0 and dragging and origin.distance_to(mouse)>10.:
			tile(selected,mouse,.78,Color(1.,1.,1.,.87),PAPER)
		txt("拖动两侧拼块，放到发亮的位置" if selected<0 else "点亮处放入   ·   空格自动归位",640,652,23,PAPER)
		if t-flash<.35:glow(center(last_piece).x,center(last_piece).y,128,Color(1.,.72,.32,.5*(1.-(t-flash)/.35)))
		return
	if speaking and not ended:
		draw_performance()
		return
	var z=smoothstep(.4,1.55,reveal)
	if z<1.:
		draw_texture_rect(ART,FULL,false,Color(.15,.11,.09))
	var rect=Rect2(BOARD.position.lerp(Vector2.ZERO,z),BOARD.size.lerp(FULL.size,z))
	draw_texture_rect(ART,rect,false)
	if reveal<.45:
		draw_rect(rect,Color(GOLD,1.-reveal/.45),false,3.)
	dust(80,560,40,GOLD)
	if ended:
		draw_rect(FULL,Color(.06,.01,.01,.72))
		txt("第二幕  ·  落幕",640,292,46,PAPER)
		option("重演第二幕",508,515,mouse.distance_to(Vector2(508,515))<93)
		option("返回主菜单",772,515,mouse.distance_to(Vector2(772,515))<93)

