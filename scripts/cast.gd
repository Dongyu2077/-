extends "res://scripts/ink.gd"

const PROFILE=preload("res://assets/cast/turn.png")
var turn_face=false
var rise=0.
var arm_values=[Vector2(-.32,-.75),Vector2(-.12,-.59)]
var arm_v=[Vector2.ZERO,Vector2.ZERO]
var shift=0.
var flip=1.
var duck_depth=0.
var dodge_side=0.
var motion_phase=0.
var braking=0.
var swish=0.
var stride=0.
var trail_speed=0.
var prev_hip=0.
var pleat_angle=0.
var look=0.
var rig=preload('res://scripts/yanrong.gd').new()
var gather=0.
var hem_lag=0.
var floor_y=608.
var acting_sorrow=0.
var acting_decision=0.
var acting_feint=0.
var acting_close=0.
var acting_line=0
var acting_phrase=0.
func grounding(x,y,width,alpha):
	for j in range(12,0,-1):
		oval(x+(x-640)*.046,y+2,width*(.29+j*.081),2+j*.73,Color(.05,.014,.006,.103*alpha))
func reflection(tex,x,y,center,size,alpha):
	place(Vector2(x,y),0,Vector2(size,-size*.42))
	draw_texture(tex,Vector2(-center,-847),Color(.87,.55,.39,.21*alpha))
	place(Vector2.ZERO)
const HEAD=preload("res://assets/cast/head.png")
const TORSO=preload("res://assets/cast/bodice.png")
const SKIRT=preload("res://assets/cast/skirt.png")
const SILK=preload("res://assets/cast/silk.png")
const UPPER=[preload("res://assets/cast/upper0.png"),preload("res://assets/cast/upper1.png")]
const LOWER=[preload("res://assets/cast/lower0.png"),preload("res://assets/cast/lower1.png")]
const HAND=[preload("res://assets/cast/hand0.png"),preload("res://assets/cast/hand1.png")]
const GUESTS={1:preload("res://assets/cast/side2.png"),2:preload("res://assets/cast/side4.png")}
var wrists=[Vector2.ZERO,Vector2.ZERO]
var silk_pos=[[],[]]
var silk_prev=[[],[]]
var last_anim=-1.
var root_pose=Transform2D.IDENTITY
var bones=[]
var silk_strength=0.
var arc_kind=-1

func reset_cast():
	gather=0.
	hem_lag=0.
	prev_hip=0.
	swish=0.
	trail_speed=0.
	look=0.
	flip=1.
	shift=0.
	rise=0.
	silk_pos=[[],[]]
	silk_prev=[[],[]]
	last_anim=-1.
	bones.clear()
	arm_values=[Vector2(-.32,-.75),Vector2(-.12,-.59)]
	arm_v=[Vector2.ZERO,Vector2.ZERO]

func guest(id,x,y,h,angle,alpha=1.):
	if alpha<=0:return
	var size=h/830.
	var center=[184,174,181][id]
	grounding(x,y,75,alpha)
	reflection(GUESTS[id],x,y,center,size,alpha)
	var breath=sin(t*2.1+id*2.4)*.004
	place(Vector2(x,y),angle*.22,Vector2(-size if id==2 else size,size*(1+breath)))
	draw_texture(GUESTS[id],Vector2(-center,-848),Color(1,1,1,alpha))
	place(Vector2.ZERO)

func pivot(v,angle):
	return Transform2D(0,v)*Transform2D(angle,Vector2.ZERO)*Transform2D(0,-v)

func parry_amount(kind,v):return v if kind==4 else 0.

func accent(seconds,begin,peak,release,settle):
	return smoothstep(begin,peak,seconds)*(1.-smoothstep(release,settle,seconds))

func animate(feet,kind,age,run,prepare,duel=false):
	var dt=t-last_anim
	last_anim=t
	var u=clampf(age/(.84 if duel else 1.29),0.,1.)
	# Fast attack, suspended pose and a longer return.
	var w=smoothstep(0,.195,u)*(1.-smoothstep(.4,1.,u))
	var weight=smoothstep(0,.16,u)*(1.-smoothstep(.35,.91,u))
	# Turn toward the speaker once per phrase. Compress the far shoulder before changing profile.
	look=maxf(smoothstep(31.4,32.3,t),smoothstep(0.,.4,run))*(1.-swish)
	turn_face=look>.56
	shift=lerpf(shift,(.38*parry_amount(kind,weight)-.13*prepare+.08*sin(t*1.7)),clampf(dt*10,0.,1.))
	var bow=w if kind==1 or kind==2 else 0.
	var low=bow*(1. if kind==2 else .63)
	duck_depth=low
	var spring=w if kind==3 else 0.
	var parry=w if kind==4 else 0.
	var sink=0.
	var neck=0.
	var hip_set=0.
	var pitch=0.
	var turn=1.
	gather=0.
	floor_y=feet.y+2. if duel else 608.
	if duel:
		# Leg compression, spine and gaze have separate timing. Keep the hem on the floor.
		turn=1.
		sink=braking*16.+run*(6.+7.*cos(motion_phase*2.))
		pitch=.12*prepare
		hip_set=-10.*prepare
		if kind==1:
			sink+=18.*low
			pitch+=.28*bow
			neck=.14*bow
		elif kind==2:
			low=accent(age,-.01,.158,.275,.755)
			bow=accent(age,.021,.222,.307,.795)
			hip_set-=low*30.
			sink+=low*77.
			pitch+=.76*bow-.065*accent(age,.68,.82,.83,1.09)
			neck=-.36*accent(age,.076,.24,.34,.86)
		elif kind==3:
			gather=accent(age,.095,.34,.40,.675)
			var land=accent(age,.68,.769,.78,1.05)
			sink+=land*31.-accent(age,.99,1.07,1.09,1.26)*3.
			pitch+=.31*accent(age,.016,.22,.235,.53)-.13*accent(age,.33,.56,.58,.74)+.22*land
			neck=-.2*accent(age,.08,.24,.33,.52)+.125*accent(age,.47,.61,.652,.79)-.16*land
		elif kind==4:
			parry=accent(age,.014,.133,.21,.58)
			sink+=16.*parry
			pitch+=.265*parry-.16*accent(age,.143,.285,.32,.69)
			neck=-.17*parry
		elif kind==5:
			sink+=18.*dodge_side
			hip_set-=22.*dodge_side
			pitch-=.59*dodge_side-.15*accent(age,.47,.68,.73,.97)
			neck=.31*accent(age,.065,.24,.39,.82)
		sink+=acting_sorrow*11.
		pitch+=acting_sorrow*.105-acting_decision*.055+acting_feint*.11*sin(1.6*t)
		neck+=acting_sorrow*.145-acting_decision*.075+acting_feint*.135*sin(1.6*t+.48)
		hem_lag=lerpf(hem_lag,sink,1.-exp(-maxf(dt,0.)*12.))
	var sway=sin(t*2.25)
	var step=sin(motion_phase)*run
	stride=step
	var hip=feet+Vector2((4*sway+shift*42)*flip,low*4.-absf(step)*6+braking*11)
	if duel:hip=feet+Vector2((5.*sway+shift*36.+hip_set)*flip*turn,0.)
	if dt>0. and dt<.14 and prev_hip!=0.:
		var v=clampf((hip.x-prev_hip)/dt,-950.,950.)
		trail_speed=lerpf(trail_speed,v,1.-exp(-dt*13.))
	prev_hip=hip.x
	pleat_angle=clampf(-trail_speed*.116,-83.,83.)*flip
	rise=143*pow(sin(PI*clampf(age/.735,0.,1.)) if age<.735 else 0.,.83) if kind==3 else 0.
	if duel and kind==3:
		var flight=clampf(age/.68,0.,1.)
		rise=4.*132.*flight*(1.-flight)
	root_pose=Transform2D(0,hip-Vector2(0,rise)).scaled_local(Vector2(.41*flip,.41))*Transform2D(0,Vector2(-370,-845))
	var waist=Vector2(370,456)
	var bend=.026*sway+.12*run+(.80 if kind==2 else .48)*low-.105*prepare+.22*parry+.43*spring-dodge_side*.59
	if duel:bend=(.038*sway+.11*run+pitch)*turn
	var body=root_pose*Transform2D(0,waist+Vector2(0,low*186+4*sway)).scaled_local(Vector2(1.-.16*look,1.))*Transform2D(0,-waist)*pivot(waist,bend)
	var skirt=root_pose*Transform2D(0,Vector2(370,845)).scaled_local(Vector2(1.+.28*low,1.-.39*low))*Transform2D(0,Vector2(-370,-845))*pivot(waist,.09*step+.28*spring-.02*sway)
	var head=body*Transform2D(0,Vector2(370+look*11,162)).scaled_local(Vector2(1.+.16*look,1.))*Transform2D(0,Vector2(-370,-162))*pivot(Vector2(370,162),.035*sin(t*2.8)+-.22*bow-.12*parry-.24*spring-.11*run)
	rig.visible=duel
	if duel:
		rig.transform=view*root_pose
		var compression=10.+sink/.41+3.*sway
		var roll=(.058*step-.10*low+.06*dodge_side)*turn
		var tilt=turn*(neck-.075*prepare-.09*run+.04*sin(t*2.8))
		rig.set_body(compression,0.,bend*1.12,tilt,roll,look,3.*sin(t*3.5))
		move_legs(feet,hip,run,low)
		body=root_pose*rig.skin("Chest")
		head=root_pose*rig.skin("Head")
	bones=[skirt,body,head]
	silk_strength=w
	arc_kind=kind
	for i in 2:
		var side=i*2-1
		var bias=0 if i==0 else -67
		var mirror=Transform2D.IDENTITY if i==0 else Transform2D(0,Vector2(675,0)).scaled_local(Vector2(-1,1))
		var shoulder=Vector2(302+bias,224)
		var elbow=Vector2(253+bias,334)
		var wrist=Vector2(171+bias,416)
		var a=-.21+.12*sin(t*1.85+i)+step*.25*side-prepare*.25
		var b=-.69+.21*cos(t*2.3+i)-step*.22*side-prepare*.22
		# Each arm follows a different path. The palm settles last.
		var left=[Vector2(.25,-.94),Vector2(-.47,-.93),Vector2(-.24,-.91),Vector2(.82,-.19),Vector2(-.33,-.91),Vector2(1.02,.16)]
		var right=[Vector2(.85,.59),Vector2(-.35,-1.22),Vector2(.21,-.84),Vector2(.48,.49),Vector2(.72,.09),Vector2(-.32,-.75)]
		var target=Vector2(a,b)
		if kind>=0:
			var delay=.059 if (i==0 and kind!=5) or (i==1 and kind==5) else 0.
			var lead=smoothstep(0,.12,u-delay)*(1.-smoothstep(.34,.88,u-delay))
			var follow=smoothstep(.02,.22,u-delay)*(1.-smoothstep(.45,1.,u-delay))
			var pose=(left if i==0 else right)[kind]
			if duel and kind==2:pose=Vector2(.63,-.28) if i==0 else Vector2(.40,-1.05)
			if duel and kind==3:
				pose=Vector2(.97,.12) if i==0 else Vector2(.69,.62)
				lead=accent(age,.015,.205,.26,.65)
				follow=accent(age,.07,.32,.36,.82)
				a+=.42*accent(age,.52,.71,.76,1.08)
			if duel and kind==4:pose=Vector2(-.45,-1.52) if i==0 else Vector2(.98,.26)
			if duel and kind==5:
				pose=Vector2(1.48,.35) if i==0 else Vector2(.75,-.35)
				lead=accent(age,.0,.165,.24,.61) if i==0 else accent(age,.07,.32,.46,.81)
				follow=accent(age,.065,.27,.31,.7) if i==0 else accent(age,.14,.43,.51,.86)
			target=Vector2(lerpf(a,pose.x,lead),lerpf(b,pose.y,follow))
		if duel:
			var phrase=accent(acting_phrase,.05,.88,1.83,3.38) if acting_line>0 else 0.
			var gesture=Vector2(.39,-.53) if i==0 else Vector2(.71,.21)
			if acting_line in [902,908,929,932,988,993]:
				gesture=Vector2(-.42,-1.25) if i==0 else Vector2(1.05,.32)
			if acting_line in [904,917,981,976,937]:
				gesture=Vector2(-.62,-1.58) if i==0 else Vector2(-.48,-1.12)
			if kind<0 or age>1.05:target=target.lerp(gesture,phrase*.77)
			target+=Vector2(.38*sin(t*1.9+i*2),.29*cos(t*1.9+i*2))*acting_feint
			var held=Vector2(-.47,-1.16) if i==0 else Vector2(.63,.22)
			var purposeful=Vector2(.32,-.94) if i==0 else Vector2(-.45,-1.5)
			target=target.lerp(held.lerp(purposeful,acting_decision),acting_close)
		var count=clampi(ceili(dt*120),1,16)
		var h=clampf(dt,0.,.13)/count
		if dt>.14:
			arm_values[i]=target
			arm_v[i]=Vector2.ZERO
		for j in count:
			arm_v[i]+=((target-arm_values[i])*1040.-arm_v[i]*56.)*h
			arm_values[i]+=arm_v[i]*h
		a=arm_values[i].x
		b=arm_values[i].y
		var upper=body*mirror*pivot(shoulder,a)
		var lower=upper*pivot(elbow,b)
		var hand=lower*pivot(wrist,.26*sin(t*4+i)-w*.49)
		if duel:
			var s=str(i)
			var fan=accent(age,.07,.23,.30,.57) if kind==5 else 0.
			rig.set_arm(i,a,b,.25*sin(t*4+i)-w*.49-.38*fan)
			upper=root_pose*rig.skin("Arm"+s)*mirror
			lower=root_pose*rig.skin("Elbow"+s)*mirror
			hand=root_pose*rig.skin("Hand"+s)*mirror
		bones.append_array([upper,lower,hand])
		wrists[i]=root_pose*rig.model("Hand"+str(i)).origin if duel else lower*wrist
		update_silk(i,dt,run,u)

# Fixed substeps, independent sleeve histories, fixed-length links and a free hem.
func update_silk(i,dt,run,u):
	var chain=silk_pos[i]
	var history=silk_prev[i]
	var root=wrists[i]
	var side=(i*2-1)*flip
	if dt<0 or dt>.14 or chain.is_empty():
		chain.clear()
		history.clear()
		for j in 21:
			var p=root+Vector2(side*j*.48,j*6.3)
			chain.append(p)
			history.append(p)
		dt=.016
	if dt<=0:return
	var count=clampi(ceili(dt*120),1,14)
	var h=dt/count
	var old_root=chain[0]
	for sub in count:
		chain[0]=old_root.lerp(root,(sub+1.)/count)
		for j in range(1,21):
			var v=chain[j]
			var f=j/20.
			var wave=sin(f*6-t*4+i)*f
			var air=run*(.48 if i else .72)
			var rest=root+Vector2(side*(14+wave*21)*f-air*f*f*68*flip*(1.-swish)-trail_speed*.073*f,126*f-air*39*f*f)
			var a=PI*(.54-f*.83+u*1.6)
			var arc=root+Vector2(side*(72*sin(PI*f)+52*cos(a)*f),f*88+54*sin(a)*f)
			if arc_kind==3:arc=root+Vector2(-124*flip*f,82*sin(f*PI)*sin(PI*u)+24*wave)
			if (i==0 and arc_kind==0) or (i==1 and arc_kind==5):arc=rest
			if arc_kind==5 and i==0 and rig.visible:
				var angle=lerpf(1.2,-1.32,smoothstep(.06,.48,u))+.84*f
				arc=root+Vector2(-flip*cos(angle),sin(angle))*127.*f
			if arc_kind==4:arc=root+Vector2(126*f*flip,41*sin(PI*f*1.4+u*4))
			if arc_kind in [1,2]:arc=root+Vector2(side*68*f,81*f-15*wave)
			var force=(rest.lerp(arc,silk_strength)-v)*(97+266*silk_strength)+Vector2(0,185)
			chain[j]=v+(v-history[j]).limit_length(11)*exp(-7.4*h)+force*h*h
			history[j]=v
		for iteration in 6:
			for j in range(1,21):
				var d=chain[j]-chain[j-1]
				var diff=d.normalized()*(d.length()-clampf(d.length(),3.8,6.45))
				if j==1:chain[j]-=diff
				else:
					chain[j-1]+=diff*.5
					chain[j]-=diff*.5
				chain[j].y=minf(floor_y,chain[j].y)
			for j in range(1,20):
				chain[j]=chain[j].lerp((chain[j-1]+chain[j+1])*.5,.19)

func draw_silk(i,canvas=null):
	if canvas==null:canvas=self
	var chain=silk_pos[i]
	var last=Vector2.ZERO
	var a=PackedVector2Array()
	var b=PackedVector2Array()
	var vertices=PackedVector2Array()
	var uv=PackedVector2Array()
	var colors=PackedColorArray()
	var indices=PackedInt32Array()
	for j in 21:
		var tangent=chain[mini(20,j+1)]-chain[maxi(0,j-1)]
		var n=tangent.orthogonal().normalized()
		if n.dot(last)<0:n=-n
		last=n
		var f=j/20.
		var width=9+f*13+sin(8*f+t*3+i)*2.7
		a.append(chain[j]-n*width)
		b.append(chain[j]+n*width)
		# Pleats travel toward the hem and turn as the wrist rolls.
		for col in 7:
			var v=col/6.
			var fold=sin(15*v+f*5-t*3.4+i)
			var shade=.92+.115*fold+.04*cos(f*9-t*4)
			vertices.append(a[j].lerp(b[j],v)+tangent.normalized()*fold*4*f)
			uv.append(Vector2(v,f))
			colors.append(Color(shade,.90*shade,.79*shade,.91+.07*fold))
			var k=7*j+col
			if j>0 and col>0:indices.append_array([k-8,k-7,k-1,k-1,k-7,k])
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),indices,vertices,colors,uv,PackedInt32Array(),PackedFloat32Array(),SILK.get_rid())
	canvas.draw_polyline(a,Color(1,1,.97,.78),1.35,true)
	canvas.draw_polyline(b,Color(.84,.85,.93,.8),1.1,true)

const CROPS={
	HEAD:Rect2(290,5,175,191),PROFILE:Rect2(115,12,170,182),TORSO:Rect2(267,140,213,373),
	SKIRT:Rect2(230,410,280,450),UPPER[0]:Rect2(198,178,140,235),UPPER[1]:Rect2(131,178,140,235),
	LOWER[0]:Rect2(150,290,164,225),LOWER[1]:Rect2(83,290,164,225),
	HAND[0]:Rect2(92,390,110,96),HAND[1]:Rect2(25,390,110,96)
}
func piece(tex,transform2,tint=Color.WHITE):
	draw_set_transform_matrix(view*transform2)
	draw_texture_rect_region(tex,CROPS[tex],CROPS[tex],tint)
	place(Vector2.ZERO)

func gown():
	# Keep the waist sewn to the body. Cloth folds trail moving hips.
	var verts=PackedVector2Array()
	var uv=PackedVector2Array()
	var colors=PackedColorArray()
	var tris=PackedInt32Array()
	for row in 15:
		var f=row/14.
		for col in 15:
			var x=col/14.
			var fold=sin(x*15+f*3.6+t*3.1)
			var v=Vector2(229+x*280,418+f*440)
			var dx=f*f*(pleat_angle*1.6-42*stride+fold*8.-rise*.63)
			var dy=f*f*(7*fold-absf(pleat_angle)*(.8-.6*x)-rise*(1.-x)*.51)
			dx+=gather*(62.*sin(f*PI)-24.*f*f)
			dy-=gather*(44.+48.*x)*f*f+hem_lag*.36*sin(PI*f)
			var p=bones[0]*(v+Vector2(dx,dy))
			p=(bones[1]*v).lerp(p,smoothstep(0.,.39,f))
			verts.append(p)
			uv.append(v/Vector2(675,887))
			var brightness=1.+.14*fold*f
			colors.append(Color(brightness,brightness,brightness))
			var n=row*15+col
			if col>0 and row>0:tris.append_array([n-16,n-15,n,n-16,n,n-1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),tris,verts,colors,uv,PackedInt32Array(),PackedFloat32Array(),SKIRT.get_rid())

func draw_dan():
	if rig.visible:
		rig.refresh()
		return
	if bones.is_empty():return
	gown()
	piece(TORSO,bones[1])
	if turn_face:
		piece(PROFILE,bones[2]*Transform2D(0,Vector2(562,0)).scaled_local(Vector2(-1,1)))
	else:piece(HEAD,bones[2])
	for i in 2:
		piece(UPPER[i],bones[3+i*3])
		piece(LOWER[i],bones[4+i*3])
		draw_silk(i)
		piece(HAND[i],bones[5+i*3])


# Solve two leg chains in bind coordinates. At rest the ankles stay on the
# stage while the pelvis recoils. Fold and hem bones follow different joints.
func move_legs(feet,hip,run,low):
	var offset=(feet.x-hip.x)*flip/.41
	var air=clampf(rise/95.,0.,1.)
	var cross_stride=sin(motion_phase)*run*(1.-swish)
	var gait=signf(trail_speed)*flip
	for i in 2:
		var side=i*2.-1.
		var lift=maxf(0.,cos(motion_phase)*side)*run
		var dx=side*cross_stride*112.*gait
		var step_up=lift*57.
		var jump_x=(-105. if i==0 else 49.)*gather
		var jump_y=(113. if i==0 else 78.)*gather
		var stance=side*(44.+low*63.+dodge_side*45.)
		var anchor=Vector2(370.+stance+offset+dx+jump_x,838.-step_up-jump_y)
		var toe=(.64 if i==0 else -.28)*air+lift*.36
		var chain=rig.solve_leg(i,anchor,toe,1.)
		var knee=chain[0]
		var ankle=chain[1]
		var drift=pleat_angle*(1.-swish)
		var swing=-gather*18.+drift*.34
		var middle=Vector2(370.+side*(88.+low*19.+gather*17.),634.+hem_lag*.85)
		middle.x+=clampf(knee.x-370.-side*36.,-130.,162.)*(.30 if i else .07)+swing
		middle.y=lerpf(middle.y,knee.y,.33)-gather*(42. if i else 12.)
		var bottom=Vector2(370.+side*(110.+low*46.+gather*40.+dodge_side*25.),832.)
		bottom.x+=offset*.73+drift*.7+dx*.39-46.*gather
		bottom.y-=step_up*.69+gather*(126. if i==0 else 76.)+absf(drift)*.24
		bottom.y=lerpf(bottom.y,ankle.y-6.,.43)
		bottom.x+=clampf(ankle.x-anchor.x,-32.,32.)*.36
		rig.drape(i,middle,bottom,.045*stride-.11*air+.04*sin(t*4.+i))
