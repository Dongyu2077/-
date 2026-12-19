extends SceneTree
# Run with godot --headless --script res://chase/score.gd
# 150 BPM, 20 bars. Each step is a sixteenth note.
const R=44100
var left=PackedFloat32Array()
var right=PackedFloat32Array()
var cache={}
var rng=RandomNumberGenerator.new()

func clear(seconds):
 left.fill(0)
 right.fill(0)
 left.resize(roundi(R*seconds))
 right.resize(left.size())

func hit(kind:String,step:float,level:float,note:int=38,pan:float=0.0):
 var key=kind+str(note)
 if not cache.has(key):
  var length={"kick":.36,"snare":.25,"hat":.095,"gong":2.4,"drum":.46,"lead":.38,"bass":.2,"pad":1.83,"rush":.68,"rise":1.6,"warp":2.9,"lock":.32}[kind]
  var wave=PackedFloat32Array()
  wave.resize(int(length*R))
  var freq=440*pow(2,(note-69)/12.0)
  var lp=0.0
  for i in wave.size():
   var s=i/float(R)
   var q=s/length
   var a=TAU*s
   var p=a*freq
   var v=0.0
   var n=rng.randf_range(-1,1)
   lp+=.18*(n-lp)
   match kind:
    "kick":v=tanh(1.9*sin(48*a+22*(1-exp(-42*s))))*exp(-10*s)+n*.25*exp(-330*s)
    "snare":v=(sin(186*a+5*(1-exp(-70*s)))*exp(-31*s)+1.3*(n-lp)*exp(-19*s))
    "hat":v=(n-lp*1.7+.18*sin(7090*a))*exp(-48*s)
    "drum":v=(sin(p+5*(1-exp(-44*s)))+.38*sin(p*1.58)+n*.36*exp(-120*s))*exp(-12*s)
    "gong":
     var g=p+12*(1-exp(-5*s))
     v=(sin(g)+.56*sin(1.485*g)+.32*sin(2.613*g)+.29*sin(3.78*g)+.13*sin(5.23*g))*exp(-2.7*s)+.45*n*exp(-35*s)
    "bass":v=tanh(1.8*sin(p)+.57*sin(p*2)+.41*sin(p*3+.6*sin(p*2)))*exp(-4*s)*smoothstep(0,.016,length-s)
    "lead":
     var phase=p+.055*sin(a*5)
     v=(sin(phase+1.45*exp(-12*s)*sin(phase*2))+.46*sin(phase*2.006)+.26*sin(phase*3.99))*exp(-9*s)
    "pad":v=(sin(p)+sin(p*.995)+.48*sin(2.003*p)+.28*sin(3*p))*sin(PI*q)*.48
    "rush":v=(lp*2+sin(a*(320-178*q))*.21)*sin(PI*q)*exp(-2*q)
    "rise":v=q*q*(lp*1.8+.28*sin(a*(110+230*q))+.17*sin(a*(112+232*q)))
    "warp":v=(.85*sin(a*34+54*(1-exp(-10*s)))+.52*lp+.26*sin(a*440+90*(1-exp(-7*s))))*exp(-1.65*s)
    "lock":v=sin(p+maxf(0,s-.065)*freq*PI)*exp(-11*s)
   wave[i]=v*minf(1,s*800)*minf(1,(length-s)*145)
  cache[key]=wave
 var start=roundi(step*R*.1)
 var src:PackedFloat32Array=cache[key]
 for i in mini(src.size(),left.size()-start):
  left[start+i]+=src[i]*level*(1-pan)
  right[start+i]+=src[i]*level*(1+pan)

func save(name):
 var wav=AudioStreamWAV.new()
 var raw=PackedByteArray()
 raw.resize(left.size()*4)
 for i in left.size():
  var fade=minf(1,(left.size()-i)/2205.0)
  raw.encode_s16(i*4,roundi(28700*tanh(left[i])*fade))
  raw.encode_s16(i*4+2,roundi(28700*tanh(right[i])*fade))
 wav.mix_rate=R
 wav.stereo=true
 wav.format=AudioStreamWAV.FORMAT_16_BITS
 wav.data=raw
 assert(wav.save_to_wav("res://chase/audio/"+name+".wav")==OK)

func _initialize():
 rng.seed=885
 clear(40)
 for bar in 22:
  var b=bar*16
  var root_note=[38,38,34,36,38,41,36,33,34,36,38,33,38,34,36,33,34,33,38,36,34,33][bar]
  var fill=bar in [3,7,11,15,17,19,21]
  hit("pad",b,.165,root_note+12,-.24)
  hit("pad",b,.125,root_note+19,.36)
  if bar in [0,4,8,12,16]:hit("gong",b,.26,74,.14)
  if bar in [3,11,15,17,19,21]:hit("rise",b,.26)
  for i in 16:
   var j=b+i
   if i in [0,6,8,11] or (bar>=4 and i in [4,12]):hit("kick",j,.82)
   if i in [4,12]:hit("snare",j,.44)
   if i%2 or bar>=12:hit("hat",j,.09 if i%2 else .15,38,.26*(-1 if i%3 else 1))
   if i in [0,3,6,8,10,14] or (bar>=8 and i in [5,13]):
    hit("bass",j,.49 if i%4 else .31,root_note+(12 if i in [5,10,13] else 0))
   if fill and i>=10:
    hit("drum",j,.37,50-(i-10)*2,.45-i*.06)
    if bar>=15:hit("snare",j+.5,.2)
   if i in [0,3,6,10,12,14] and not (fill and i>=10):
    var m=[62,65,69,72,69,65] if bar%2==0 else [74,72,69,67,65,62]
    var note=m[[0,3,6,10,12,14].find(i)]
    if root_note==33 and note==62:note=61
    if bar<4:note-=12
    if bar>=12 and i==12:note+=12
    hit("lead",j,.25,note,-.12)
    hit("lead",j+3,.081,note,.64)
    hit("lead",j+6,.037,note,-.72)
    if bar>=8:hit("drum",j,.19,50,.16)
 hit("kick",352,.9)
 hit("warp",360,.86)
 hit("gong",360,.43,62)
 hit("lead",366,.19,81,.4)
 hit("lead",372,.12,74,-.45)
 save("chase")
 clear(.68)
 hit("rush",0,.84)
 save("rush")
 clear(.32)
 hit("lock",0,.54,76)
 save("lock")
 clear(.52)
 hit("drum",0,.87,41)
 hit("snare",0,.26)
 save("impact")
 quit()
