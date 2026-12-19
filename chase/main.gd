extends Node2D

signal flight_finished

const CITY = preload("res://chase/assets/city.png")
const ART = preload("res://chase/assets/art.png")
const JET = preload("res://chase/assets/jet.png")
const CENTER = Vector2(836,370)
const BLUE = Color("6eeaff")
const GOLD = Color("ffca7c")
const CAB = [0,389,195,765,215,789,248,785,574,683,603,684,583,715,514,754,750,726,921,726,1156,754,1089,716,1068,684,1098,683,1423,785,1460,790,1478,764,1672,389,1672,941,0,941]
enum Mode {READY,RUN,PAUSED,END}
var mode = Mode.READY
var t := 0.0
var dist := 0.0
var gap := 96.0
var lane := 0
var x := 0.0
var goal := 1
var y := 1.0
var next := 3.0
var drift := 0.0
var bank := 0.0
var roll := 0.0
var rv := 0.0
var boost := 0.0
var hold := 0.0
var score := 0.0
var locked := false
var trails := [[],[]]
var font := SystemFont.new()
var glow := GradientTexture2D.new()
var sound := AudioStreamPlayer.new()
var music := AudioStreamPlayer.new()
var rush := AudioStreamPlayer.new()
var chime := AudioStreamPlayer.new()
var cab := PackedVector2Array()
var uv := PackedVector2Array()
var pointer_look := Vector2.ZERO
var finish_button := Button.new()

func motor_tone() -> AudioStreamWAV:
 var wav=AudioStreamWAV.new()
 var data=PackedByteArray()
 var count=22050
 data.resize(count*2)
 var noise=0.0
 for i in count:
  var a=i*TAU/22050
  noise=lerpf(noise,randf_range(-1,1),0.24)
  var sample=(sin(a*61)+0.35*sin(a*122)+noise*2.2)
  data.encode_s16(i*2,int(sample*7400))
 wav.format=AudioStreamWAV.FORMAT_16_BITS
 wav.mix_rate=22050
 wav.data=data
 wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
 wav.loop_end=count
 return wav

func _ready():
 scale = get_viewport_rect().size / Vector2(1672,941)
 add_child(fx)
 fx.stream=preload("res://chase/audio/impact.wav")
 fx.volume_db=-7
 font.font_names=PackedStringArray(["Microsoft YaHei","Noto Sans CJK SC","PingFang SC","Arial"])
 font.font_weight=600
 for i in range(0,CAB.size(),2):
  var p=Vector2(CAB[i],CAB[i+1])
  cab.append(p)
  uv.append(p/Vector2(1672,941))
 glow.gradient=Gradient.new()
 glow.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
 glow.fill=GradientTexture2D.FILL_RADIAL
 glow.fill_from=Vector2(.5,.5)
 glow.fill_to=Vector2(1,.5)
 add_child(sound)
 add_child(chime)
 sound.stream=motor_tone()
 add_child(music)
 add_child(rush)
 music.stream=preload("res://chase/audio/chase.wav")
 music.volume_db=-6
 rush.stream=preload("res://chase/audio/rush.wav")
 rush.volume_db=-9
 chime.stream=preload("res://chase/audio/lock.wav")
 chime.volume_db=-11
 finish_button.name="FinishGame"
 finish_button.text="结束游玩"
 finish_button.position=Vector2(721,660)
 finish_button.size=Vector2(230,58)
 finish_button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 finish_button.add_theme_font_override("font",font)
 finish_button.add_theme_font_size_override("font_size",24)
 finish_button.add_theme_color_override("font_color",Color("#d8f9ff"))
 var finish_style:=StyleBoxFlat.new()
 finish_style.bg_color=Color("#153646")
 finish_style.border_color=BLUE
 finish_style.set_border_width_all(1)
 finish_button.add_theme_stylebox_override("normal",finish_style)
 var hover_style:=finish_style.duplicate() as StyleBoxFlat
 hover_style.bg_color=Color("#22596b")
 finish_button.add_theme_stylebox_override("hover",hover_style)
 finish_button.pressed.connect(return_to_theater)
 finish_button.hide()
 add_child(finish_button)

func control(dir:int):
 if mode==Mode.END:return
 if mode==Mode.READY:
  cursor=0;combo=0;clears=0;air=0;age=2;penalty=0;turbo=0;until=0;impact=0
  escape=-1;elapsed_chase=0;passed=0
  t=0;dist=0;gap=START_GAP;lane=0;x=0;goal=1;y=1;next=3
  drift=0;bank=0;roll=0;rv=0;boost=0;score=0;hold=0;locked=false
  for q in trails:q.clear()
  mode=Mode.RUN
  sound.play()
  music.volume_db=-6
  music.play()
 elif dir==0:
  mode=Mode.PAUSED if mode==Mode.RUN else Mode.RUN
  for player in [sound,music,rush,chime,fx]:player.stream_paused=mode==Mode.PAUSED
 if mode==Mode.RUN and escape<0 and lane!=clampi(lane+dir,-1,1):
  lane+=dir
  rush.pitch_scale=1.28
  rush.play()
 queue_redraw()

func _input(ev):
 if mode==Mode.END:return
 if ev is InputEventKey and ev.pressed and not ev.echo:
  match ev.keycode:
   KEY_LEFT,KEY_A:control(-1)
   KEY_RIGHT,KEY_D:control(1)
   KEY_SPACE,KEY_UP,KEY_W:
    if mode==Mode.RUN:jump()
    else:control(0)
   KEY_ENTER,KEY_ESCAPE:control(0)
   KEY_DOWN,KEY_S:
    if mode==Mode.RUN and age<1.05:dropping=true
   KEY_F11: get_window().mode=Window.MODE_WINDOWED if get_window().mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
 if ev is InputEventMouseButton and ev.pressed and ev.button_index==1:
  if mode==Mode.RUN and (ev.position / scale).y>118 and absf((ev.position / scale).x-836)<225:
   jump()
   return
  control(0 if mode!=Mode.RUN or (ev.position / scale).y<118 else (-1 if (ev.position / scale).x<836 else 1))

func _notification(what):
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT and mode==Mode.RUN:control(0)

func _process(dt: float) -> void:
 var viewport := get_viewport()
 update_pointer_look(dt,viewport.get_mouse_position(),viewport.get_visible_rect(),get_window().has_focus())

func update_pointer_look(dt: float, pointer: Vector2, area: Rect2, focused: bool) -> void:
 var target := Vector2.ZERO
 if focused and area.has_point(pointer):
  target=((pointer-area.get_center())/(area.size*.5)).clamp(-Vector2.ONE,Vector2.ONE)
 var previous := pointer_look
 pointer_look=pointer_look.lerp(target,1.0-exp(-6.5*dt))
 if pointer_look.distance_squared_to(previous)>.00000001:
  queue_redraw()

func _physics_process(dt):
 if mode!=Mode.RUN:return
 if escape>=0:
  escape_step(dt)
  return
 elapsed_chase+=dt
 if elapsed_chase>=CHASE_DURATION:
  elapsed_chase=CHASE_DURATION
  start_blockade()
  return
 t+=dt
 if t>=38.4:
  t-=38.4
  cursor=0
  next=2.0
  until=0
  for q in trails:q.clear()
 if music.get_playback_position()>=35.2:music.seek(3.2)
 course_step(dt)
 hold=hold+dt if locked and escape<0 else 0.0
 var old_boost=boost
 boost=lerpf(boost,minf(1,hold*1.65),dt*5)
 if old_boost<.65 and boost>=.65:
  rush.pitch_scale=.68
  rush.play()
 dist+=dt*(.65+t*.018+.29*boost+.28*turbo)*72*(1-.48*penalty)
 var forced=false
 for idx in range(cursor,mini(cursor+2,COURSE.size())):
  var ob=COURSE[idx]
  if ob[1]=="echo" and ob[0]-t<1.48:
   goal=ob[2]
   forced=true
  if ob[1]=="wall" and ob[0]-t<1.63:
   goal=ob[2]
   forced=true
 if forced:next=t+.35
 if not forced and t>=next and escape<0:
  goal=0 if goal else [-1,1].pick_random()
  next=t+2.52-t*.036
  rush.pitch_scale=.95
  rush.play()
 x=lerpf(x,lane,14*dt)
 bank=lerpf(bank,(x-lane)*.7,6*dt)
 drift=lerpf(drift,(goal-y)*4,8*dt)
 y+=drift*dt
 rv+=dt*(68*(.225*drift+.025*sin(t*3)-roll)-10*rv)
 roll+=rv*dt
 var ok=penalty<=0 and absf(x-goal)<.18 and absf(y-goal)<.35
 if ok and not locked and escape<0:
  chime.pitch_scale=1.0
  chime.play()
 locked=ok
 if ok:score+=dt
 gap=clampf(gap+dt*(-2.6-boost*1.6 if ok else 1.65+absf(drift)*.42),TRIGGER,START_GAP)
 if elapsed_chase>=FINAL_APPROACH:
  var approach=smoothstep(FINAL_APPROACH,CHASE_DURATION,elapsed_chase)
  gap=minf(gap,lerpf(START_GAP,FINAL_GAP,approach))
  if approach>.52:
   y=lerpf(y,x,minf(1.0,dt*approach*4.7))
 sound.pitch_scale=.85+t*.014+boost*.46+absf(bank)*.7
 sound.volume_db=-15+boost*4+exp(-fmod(dist+44,132)*.12)*6
 queue_redraw()

var white_quad = PackedColorArray([Color.WHITE,Color.WHITE,Color.WHITE,Color.WHITE])
func poly(points: PackedVector2Array,tex: Texture2D,coords: PackedVector2Array):
 draw_primitive(points,white_quad,coords,tex)

func project(u,v,z):
 return CENTER+Vector2(u-4*x,v+air)*(850+minf(dist,3200)*.089)/maxf(1,z)

const EDGE=6.34
const BLOCK=22.0

func city():
 var zoom=1.1+minf(dist,3200)/1840
 draw_texture_rect(CITY,Rect2(CENTER*(1-zoom)-Vector2(x*14,0),Vector2(1672,941)*zoom),false)
 # Facades, rails and pavement share one boundary at every depth.
 var base=floori(dist/BLOCK)
 for n in range(base+14,base-2,-1):
  var z=(n+1)*BLOCK-dist
  var back=z+BLOCK
  if back<=1:continue
  for d in [-1,1]:
   var id=posmod(n*7+int(d)+1,8)
   var u=d*EDGE
   var far=project(u,2,back)
   if far.x < -60 or far.x>1732:continue
   var a=[.003,.14,.26,.56,.69,.89,.78,.36][id]
   var h=-23-id*3
   # Fixed world slices keep the wall texture from sliding past the near clip.
   # Distant walls occupy only a few pixels horizontally.
   var slices := 8 if z<66 else (4 if z<132 else 2)
   var slice_depth := BLOCK/slices
   for j in range(slices-1,-1,-1):
    var start=z+j*slice_depth
    var stop=start+slice_depth
    if stop<=1:continue
    var front=maxf(start,1)
    var ua=a+.095*(front-z)/BLOCK
    var ub=a+.095*(stop-z)/BLOCK
    poly([project(u,h,front),project(u,h,stop),project(u,2,stop),project(u,2,front)],CITY,[Vector2(ua,0),Vector2(ub,0),Vector2(ub,.38),Vector2(ua,.38)])
   if z>1:
    draw_line(project(u,h,z),project(u,2,z),Color("71dcff88"),1.6)
   for r in range(-14,2,4):
    var start=maxf(1,z)
    draw_colored_polygon([project(u,r,start),project(u,r,back),project(u,r+.09,back),project(u,r+.09,start)],Color("041926"))
  if n%6==3 and z>3:
   var left=project(-EDGE,-11,z)
   draw_texture_rect_region(CITY,Rect2(left,project(EDGE,-8,z)-left),Rect2(575,104,560,46))
   draw_line(project(-EDGE,-8,z),project(EDGE,-8,z),BLUE,42/z)
 var slope_l=(-EDGE-4*x)/(2+air)
 var slope_r=(EDGE-4*x)/(2+air)
 for i in range(1,640,6):
  var r=clampf(i+10*sin(dist*.24+420.0/(i+1)),2,530)
  var l=(824-r*.78)/1672
  var right_u=(824+r*.78)/1672
  var v=(370+r)/941
  var j=i+6
  poly([CENTER+Vector2(slope_l*i,i),CENTER+Vector2(slope_r*i,i),CENTER+Vector2(slope_r*j,j),CENTER+Vector2(slope_l*j,j)],CITY,[Vector2(l,v),Vector2(right_u,v),Vector2(right_u,v+.006),Vector2(l,v+.006)])
 for d in [-1,1]:
  for u in [2,EDGE]:
   draw_line(CENTER,project(d*u,2,2.6),BLUE if u==EDGE else Color.WHITE,3,true)
  var rail=d*EDGE
  for section in [[1.48,2.0,Color("07192c")],[1.48,1.54,BLUE],[1.83,1.86,Color("29739f")]]:
   draw_colored_polygon([project(rail,section[0],340),project(rail,section[0],1.1),project(rail,section[1],1.1),project(rail,section[1],340)],section[2])
  for n in range(floori(dist/8)+35,floori(dist/8),-1):
   var z=n*8-dist
   var u=d*EDGE
   if z>2.5:
    draw_line(project(u,1.55,z),project(u,1.55,z+1.3),GOLD if n%4==0 else Color.WHITE,70/z)
    draw_line(project(d*2,2,z),project(d*2,2,z+2),Color.WHITE,65/z)
 for i in 165:
  var p=15/(1.034-fmod(i*.618034+dist*.0067,1))
  var v=Vector2((1 if i%2 else -1)*(4.8+i%13)-2*x,(i*37%23-15)*.47)*p
  if absf(v.x)>1120 or absf(v.y)>820:continue
  draw_line(CENTER+v,CENTER+v*(1.06+boost*.12),Color("83ceff52"),p*.018)

func halo(at,size,color):
 draw_texture_rect(glow,Rect2(at-size*.5,size),false,color)

func rival():
 var e=smoothstep(.33,1.42,escape)
 var z=front_z()
 var focal=850+minf(dist,3200)*.089
 var k=focal/z
 var w=k*3.55
 var h=w*(.39+.023*sin(t*4)+.025*absf(drift))
 var pos=Vector2(836+(y-x)*4*k,370+k*(.74+air-flight()+.11*sin(dist*.067)+.045*sin(t*9)-e*.22))
 pos.y-=e*26.0
 var angle=roll*.73+.018*sin(t*6)
 var shear=-drift*.27+(y-x)*4/z+.04*sin(t*3.4)
 halo(Vector2(pos.x,370+(2+air)*k),Vector2(w,k*1.45),Color("000710c0"))
 for d in [-1,1]:
  var q=trails[0 if d<0 else 1]
  var v=h*.137
  var tip=pos+Vector2(w*.484*d+shear*v,v).rotated(angle)
  if q.is_empty() or q[0][0]<t:
   q.push_front([t,dist+z,(tip-CENTER)/k+Vector2(x*4,-air),minf(.46,.035+absf(roll)+absf(rv)*.05)])
  while q.size()>1 and t-q.back()[0]>.36:q.pop_back()
  var last=tip
  for p in q:
   var depth=p[1]-dist
   if depth<3:break
   var elapsed=t-p[0]
   var point=CENTER+(p[2]+Vector2(-4*x-d*elapsed*.34,elapsed*.87+air))*focal/depth
   draw_line(last,point,Color(.7,.91,1,p[3]*exp(-elapsed*9)),1+elapsed*22,true)
   last=point
  halo(Vector2(pos.x+d*w*.12,370+k*(2.6+air)),Vector2(k,k*2),Color("16dcff70"))
 var points=[]
 var coords=[]
 for pair in [Vector2(-.5,-.426),Vector2(.5,-.426),Vector2(.5,.32),Vector2(-.5,.32)]:
  points.append(pos+Vector2(pair.x*w+pair.y*h*shear,pair.y*h).rotated(angle))
  coords.append(Vector2(pair.x+.5,0 if pair.y<0 else 1))
 poly(points,JET,coords)
 for d in [-1,1]:
  var clock=t+maxf(escape,0)
  var burst=exp(-pow((escape-.43)/.21,2))
  var pulse=.92+.09*sin(clock*29+d)+.06*sin(clock*53+d*2)
  var origin=pos+Vector2(d*.12*w+shear*.082*h,.082*h).rotated(angle)
  var thrust=(1.02+.18*boost+.23*absf(drift)+burst*.76)*pulse
  var axis=Vector2((y-x)*3/z-drift*.29+d*.22,1).rotated(angle)
  var side=axis.orthogonal().normalized()
  var span=k*thrust*lerpf(1.14,.55,e)
  for i in range(11,-1,-1):
   var f=i/12.0
   var ripple=.055*sin(f*9-clock*26+d)+.04*cos(f*17-clock*39)
   var p=origin+axis*span*f+side*k*f*(ripple+.21*d*f)
   var heat=pow(1-f,1.45)*1.30
   var radius=k*(.85-.48*f+.08*cos(f*18-clock*21))
   halo(p,Vector2.ONE*radius,Color(.04,.43,1,.3*heat))
   halo(p,Vector2.ONE*radius*.55,Color(.12,.9,1,.55*heat))
   halo(p,Vector2.ONE*radius*.28,Color(.96,1,1,.75*heat*heat))
  halo(origin,Vector2(1.35,.7)*k*(1+burst),Color(.21,.85,1,.55))
  halo(origin,Vector2(1.7,.085)*k*pulse,Color(.84,1,1,.68))
  if burst>.01:
   halo(origin,Vector2(4.2,.22)*k,Color(.45,.94,1,burst*.75))

func label(msg:String,a:float,b:float,size:int,col=Color.WHITE):
 var p=Vector2(a-font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5,b)
 draw_string_outline(font,p,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,6,Color("001222dd"))
 draw_string(font,p,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)

func _draw():
 var pass_by=exp(-fmod(dist+44,132)*.12)
 var amp=minf(1,t*2)*(1+boost*.34+t*.009)
 var bounce=impact*38*sin(t*68)+amp*(6*sin(dist*.121)+3*sin(dist*.325)+1.35*sin(dist*.79)+pass_by*12*sin((dist+44)*.65))
 var scale_factor=1.14+boost*.029
 var tilt=bank*.37+.004*amp*sin(dist*.16)+pointer_look.x*.014
 var offset=Vector2(bank*53+amp*3*sin(dist*.105),bounce+boost*8)
 offset-=pointer_look*Vector2(32,19)
 draw_set_transform(CENTER+offset-CENTER.rotated(tilt)*scale_factor,tilt,Vector2.ONE*scale_factor)
 city()
 if escape<0:hazards(false)
 rival()
 if escape<0:hazards(true)
 if escape>=0:draw_blockade()
 var cab_offset=Vector2(-16,-18-bounce*.38)+pointer_look*Vector2(7,4)
 draw_set_transform(cab_offset,0,Vector2(1.02,1.025))
 draw_polygon(cab,PackedColorArray([Color.WHITE]),uv,ART)
 draw_set_transform(Vector2.ZERO)
 draw_rect(Rect2(0,0,1672,96),Color("00122185"))
 label("宇 宙 锋   /   追 光",166,62,26,BLUE)
 if mode==Mode.RUN:
  if escape>=0:
   label("警告  ·  全车道封锁",836,61,28,Color("#ff5968"))
   return
  guide()
  label("Ⅱ    暂停",1568,62,24)
  var state=("尾流加速" if boost>.65 else "已锁定") if locked else ("向右  ›" if goal>x else "‹  向左")
  if penalty>0:state="减速"
  elif turbo>.36:state="超速推进"
  if gap<19:state="即将追上"
  label("赵艳容    %d m    ·    %s"%[ceili(gap),state],836,61,28,BLUE if locked or gap<19 else GOLD)
  draw_rect(Rect2(626,84,420,4),Color("354b58"))
  draw_rect(Rect2(626,84,420*clampf((START_GAP-gap)/(START_GAP-FINAL_GAP),0,1),4),BLUE)
  for i in [-1,0,1]:
   draw_rect(Rect2(814+i*54,838,44,8),BLUE if i==goal else Color("52707e"))
   if i==lane:label("▲",836+i*54,872,22,GOLD)
  label("%d km/h"%roundi((310+t*6+boost*108+turbo*76)*(1-.48*penalty)),582,875,21,GOLD)
  label("%04d"%roundi(score*25+clears*100),1090,875,25,GOLD)
 else:
  draw_rect(Rect2(455,540,762,202 if mode==Mode.END else 166),Color("001221ed"))
  draw_line(Vector2(455,540),Vector2(1217,540),BLUE,2)
  label(["追踪赵艳容","","追踪暂停","前方封锁  ·  追逐结束"][mode],836,594,36)
  label("通过 %d / %d     同轨率 %d%%     得分 %d"%[clears,passed,roundi(score*100/maxf(1,elapsed_chase)),roundi(score*25+clears*100)] if mode==Mode.END else "← → 换道    空格跃升    ↓ 下降    Esc 暂停",836,640,24,BLUE)
  if mode!=Mode.END:
   label("点击或按空格"+["启动","","继续"][mode],836,683,23,GOLD)

# Timestamp, obstacle type, open lane (for walls) or occupied lane (echo).
const COURSE=[
 [5.5,"laser",0],[8.7,"wall",-1],[11.4,"wall",0],[14.6,"pit",0],
 [17.2,"laser",0],[18.65,"gate",0],[21.0,"wall",1],[23.3,"pit",0],
 [24.1,"wall",0],[26.4,"echo",0],[28.7,"laser",0],[30.2,"gate",0],
 [31.9,"wall",-1],[33.6,"echo",-1],[35.4,"pit",0]]
const RED=Color("ff574b")
var cursor=0
var air=0.0
var dropping=false
var age=2.0
var combo=0
var clears=0
var penalty=0.0
var turbo=0.0
var notice=""
var until=0.0
var impact=0.0
var fx=AudioStreamPlayer.new()

func jump():
 if mode!=Mode.RUN or escape>=0 or age<1.35:return
 dropping=false
 age=0.0
 rush.pitch_scale=.72
 rush.play()

func height_at(s):
 return 3.15*smoothstep(0.0,.39,s)*(1-smoothstep(.65,1.05,s))

func feedback(msg,pitch_scale_):
 notice=msg
 until=t+.83
 fx.pitch_scale=pitch_scale_
 fx.play()

func course_step(dt):
 var previous=age
 age+=dt
 if dropping and age<1.05:
  air=maxf(0,air-dt*10)
  if air==0:age=1.05
 else:air=height_at(age)
 if age>=1.05 and previous<1.05:impact=.22
 impact=maxf(0,impact-dt)
 penalty=maxf(0,penalty-dt)
 turbo=maxf(0,turbo-dt)
 if cursor>=COURSE.size():return
 var item=COURSE[cursor]
 if t<item[0]:return
 cursor+=1
 passed+=1
 var good=false
 match item[1]:
  "wall":good=absf(x-item[2])<.36
  "echo":good=absf(x-item[2])>.65 or air>1.6
  "laser":good=air>1.6
  "pit":good=air>1.95 and age<.79 and not dropping
  "gate":good=air<.65
 if good:
  clears+=1
  combo+=1
  turbo=1.35 if combo%3==0 else .36
  gap=maxf(TRIGGER+.15,gap-2)
  feedback("三连闪避  ·  超速推进" if combo%3==0 else "通过  +100",1.45)
 elif penalty<=0:
  combo=0
  penalty=1.05
  impact=.45
  gap=minf(96,gap+8)
  if item[1]=="pit":
   dropping=false
   age=.4
   feedback("断桥  ·  紧急救回",.42)
  else:feedback("碰撞  ·  动力受损",.52)

func front_z():
 return 14+gap*.124

func flight():
 var lift=0.0
 for ob in COURSE:
  if ob[1] in ["pit","laser","echo"]:
   lift=maxf(lift,height_at(t-ob[0]+.51+(front_z()-5)/48))
 return lift if escape<0 else 0.0

# Projected light is strongest at the emitter and disappears towards the sky.
var visibility_factor=1.0

func light_bar(a,b,col,width):
 for layer in [4.2,2.1,1.0]:
  var ink=col
  ink.a*=visibility_factor*.08 if layer>3 else (.2 if layer>1 else .94)
  draw_line(a,b,ink,maxf(.8,width*layer),true)

func field(origin,unit,span,height,ink,vertical):
 var w=unit*span
 var h=unit*height*vertical
 var start=origin-Vector2(w*.5,0)
 var end=origin+Vector2(w*.5,0)
 var rise=Vector2(0,h)
 var base_color=Color(ink,.32*visibility_factor)
 var clear=Color(ink,0)
 draw_polygon([start,end,end+rise,start+rise],[base_color,base_color,clear,clear])
 halo(origin,Vector2(w*1.45,unit*1.2),Color(ink,.38*visibility_factor))
 light_bar(start,end,ink,unit*.055)
 for j in 25:
  var f=fmod(j/25.0+t*.34,1.0)
  var pt=start+rise*f
  var strength=(1-f)*(.1+.13*sin(PI*f))
  draw_line(pt,pt+Vector2(w,0),Color(ink,strength*visibility_factor),maxf(.7,unit*.011))
 for side in [-1,1]:
  var foot=origin+Vector2(side*w*.49,0)
  halo(foot,Vector2(.65,.65)*unit,Color(ink,.84*visibility_factor))
  light_bar(foot,foot+rise*.16,ink,.035*unit)
  for j in 9:
   var f=.18+j*.082
   draw_line(foot+rise*f,foot+rise*(f+.038),Color(ink,(.86-f*.9)*visibility_factor),maxf(1,unit*.025))
 for j in 30:
  var f=fmod(t*.44+j*.38197,1.0)
  var v=start+Vector2(w*fmod(j*.723,1.0),0)+rise*f
  draw_line(v,v+rise*.024,Color(ink,.75*(1-f)*visibility_factor),maxf(1,unit*.021))

func chevron(center,direction,unit,ink):
 var axis=direction*unit
 var wing=axis.orthogonal()*.41
 var tip=center+axis*.17
 for side in [-1,1]:
  var tail=center-axis*.17+wing*side
  light_bar(tail,tip,ink,unit*.094)
  draw_line(tail,tip,Color(1,.96,.85,.87*visibility_factor),maxf(.8,unit*.026),true)

func lane_beacon(point,unit,side):
 var coral=Color("ff493b")
 field(point,unit,3.88,4.85,coral,-1)
 var center=point-Vector2(0,1.55*unit)
 halo(center,Vector2(3.1,2.3)*unit,Color(Color("590d18"),.62*visibility_factor))
 for j in 3:
  var pulse=.68+.32*cos(t*6-j*1.3)
  chevron(center+Vector2(side*(j-1)*.62*unit,0),Vector2(side,0),unit*1.21,Color(coral,pulse))
 for j in 12:
  var p=point+Vector2((j-5.5)*.295,-.16)*unit
  draw_line(p,p+Vector2(.083,-.12)*unit,Color(Color("ffac84"),.8*visibility_factor),maxf(1,.028*unit))


func hazards(near_layer):
 for index in range(COURSE.size()-1,cursor-1,-1):
  var ob=COURSE[index]
  var z=5+(ob[0]-t)*48
  if z>130 or (z<front_z())!=near_layer:continue
  visibility_factor=smoothstep(0.0,34.0,130-z)
  var unit=(850+minf(dist,3200)*.089)/z
  var a=project(-6,2,z)
  var b=project(6,2,z)
  if ob[1]=="pit":
   var p=project(-6,2,z+15)
   var q=project(6,2,z+15)
   draw_colored_polygon([a,b,q,p],Color("010716"))
   for j in 9:
    var k0=j/9.0
    var l=a.lerp(p,k0)
    var r=b.lerp(q,k0)
    draw_line(l,r,Color(.04,.2,.31,.35),2)
    for col in 12:
     var pt=l.lerp(r,(col+.23)/12)
     draw_line(pt,pt.lerp(l.lerp(r,(col+1.0)/12),.31),Color("257faa") if (col+j)%4 else GOLD,2)
   for i in 20:
    var v=i/20.0
    draw_line(a.lerp(b,v),p.lerp(q,v),Color("164463"),unit*.03)
   draw_line(p,q,BLUE,unit*.11)
   draw_line(a,b,GOLD,unit*.12)
  elif ob[1]=="laser":
   draw_laser_band(z,2.0,unit,1.0,true)
  elif ob[1]=="gate":
   var edge=(a+b)*.5-Vector2(0,2.65*unit)
   field(edge,unit,12,3.8,GOLD,-1)
   for j in range(-4,5):
    chevron(edge+Vector2(j*1.32,-.64)*unit,Vector2.DOWN,unit,GOLD)
  else:
   for d in [-1,0,1]:
    var point=project(4*d,2,z)
    if ob[1]=="echo":
     if d==ob[2]:
      draw_texture_rect(JET,Rect2(point-Vector2(1.87,1.64)*unit,Vector2(3.74,1.65)*unit),false,Color(1,.31,.36,.55))
      for j in 7:
       var center=point+Vector2(.32*sin(t*24+j),-.26*j)*unit
       draw_line(center-Vector2.RIGHT*unit*1.66,center+Vector2.RIGHT*unit*1.66,RED,.042*unit)
    elif d!=ob[2]:
     lane_beacon(point,unit,signi(ob[2]-d))

func guide():
 if penalty>.6:draw_rect(Rect2(0,0,1672,941),Color(1,.07,.03,(penalty-.6)*.42))
 var msg=""
 var color=BLUE
 if cursor<COURSE.size():
  var ob=COURSE[cursor]
  var wait=ob[0]-t
  if wait<1.85:
   msg={"laser":"激光  ·  跃升","pit":"断桥  ·  跃升","gate":"低闸  ·  保持低空","wall":"路障  ·  走"+["左","中","右"][ob[2]+1]+"轨","echo":"残影  ·  换道或跃升"}[ob[1]]
   color=GOLD
   if ob[1] in ["laser","pit"] and .24<wait and wait<.76 and age>=1.35:msg="↑   现在起跳"
   if air>1.8 and ob[1] in ["pit","laser"]:msg="已跃升"
   msg+="   %.1f s"%wait
 if msg=="" and gap<35:msg="贴近目标  ·  %d m"%ceili(gap)
 if msg=="" and until>t:msg=notice
 if msg=="" and t<3:msg="左右换道    空格 / ↑ 跃升"

 if msg!="":
  draw_rect(Rect2(560,119,552,53),Color("031421dc"))
  label(msg,836,155,25,color)
 label("连击  × %d"%combo,142,135,22,GOLD)

const TRIGGER=35.0
const START_GAP=96.0
const FINAL_GAP=10.0
const FINAL_APPROACH=24.0
const CHASE_DURATION=30.0
const BLOCKADE_DURATION=1.52
const LASER_LAYER_HEIGHT=1.32
const BLOCKADE_LAYERS=6
var escape=-1.0
var elapsed_chase=0.0
var passed=0


func start_blockade():
 escape=0.0
 gap=FINAL_GAP
 boost=0.0
 turbo=0.0
 locked=false
 fx.pitch_scale=.66
 fx.play()
 queue_redraw()


func escape_step(dt):
 escape=minf(escape+dt,BLOCKADE_DURATION)
 t+=dt
 var brake=smoothstep(.15,1.07,escape)
 music.volume_db=lerpf(-6.0,-32.0,brake)
 gap=lerpf(FINAL_GAP,108.0,smoothstep(.38,1.36,escape))
 dist+=dt*lerpf(76.0,0.0,brake)
 drift=move_toward(drift,0.0,dt*5.0)
 sound.pitch_scale=lerpf(1.09,.65,brake)
 air=move_toward(air,0.0,dt*6.0)
 bank=move_toward(bank,0.0,dt)
 roll=move_toward(roll,0.0,dt)
 if escape>=BLOCKADE_DURATION:
  mode=Mode.END
  for player in [sound,music,fx,rush,chime]:player.stop()
  finish_button.show()
  set_process(false)
 queue_redraw()

func return_to_theater() -> void:
 if mode!=Mode.END or finish_button.disabled:return
 finish_button.disabled=true
 flight_finished.emit()

func draw_blockade():
 var depth=lerpf(56.0,15.2,smoothstep(0.0,1.10,escape))
 var near=maxf(3.2,depth-13.0)
 var unit=(850+minf(dist,3200)*.089)/depth
 var reflection=smoothstep(0.0,.40,escape)
 visibility_factor=1.0
 draw_colored_polygon([project(-EDGE,2,near),project(EDGE,2,near),project(EDGE,2,depth),project(-EDGE,2,depth)],Color(.60,.022,.045,.35*reflection))
 for layer in range(BLOCKADE_LAYERS):
  var onset=layer*.107
  var built=smoothstep(onset,onset+.17,escape)
  if built>0:
   draw_laser_band(depth,2.0-LASER_LAYER_HEIGHT*layer,unit,built,false)

func draw_laser_band(depth: float, floor_height: float, unit: float, built: float, arrows: bool) -> void:
 var center: Vector2=project(0,floor_height,depth)
 var height := LASER_LAYER_HEIGHT*built
 field(center,unit,12.0,height,RED,-1)
 var top := Vector2.UP*height*unit
 light_bar(center+top-Vector2(6*unit,0),center+top+Vector2(6*unit,0),RED,unit*.068)
 if arrows:
  for lane in [-1,0,1]:
   chevron(center+Vector2(lane*4,-.66)*unit,Vector2.UP,unit*1.25,RED)
