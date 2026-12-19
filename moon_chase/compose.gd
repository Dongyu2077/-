extends SceneTree
# Rebuild the score with godot --headless --script res://moon_chase/compose.gd
const RATE = 24000
const E = 0.234375 # eighth at 128 bpm
var buf = PackedFloat32Array()

func start(seconds):
	buf = PackedFloat32Array()
	buf.resize(roundi(seconds*RATE))

func note(at:float, midi:float, length:float, amp:float, kind=0, bend=0.0):
	var hz = 440*pow(2.0,(midi-69)/12.0)
	var phase = 0.0
	var prev = 0.0
	var offset = roundi(at*RATE)
	for i in int(length*RATE):
		var t = float(i)/RATE
		var u = t/length
		phase += TAU*hz/RATE*(1+bend*u)
		var a = sin(phase)
		var env = exp(-4*u)
		match kind:
			0: a += 0.4*sin(2*phase)*exp(-12*t)+0.23*sin(3*phase)*exp(-22*t)
			1:
				a += 0.13*sin(phase*2+0.3)
				env = sin(PI*pow(u,0.66))
			2: a += 0.34*sin(phase*2)
			3: a = sin(phase+4.8*(1-exp(-60*t)))
			4:
				var noise = randf_range(-1,1)
				a = noise-prev
				prev = noise
			5: a += 0.38*sin(phase*2.76)+0.16*sin(phase*4.17)
		buf[(offset+i)%buf.size()] += amp*a*env*minf(1,t*270)*minf(1,(length-t)*100)

func bake(id,loop=false):
	var bytes = PackedByteArray()
	bytes.resize(buf.size()*2)
	var peak = 0.0
	for i in buf.size():
		peak = maxf(peak,absf(buf[i]))
		bytes.encode_s16(2*i,int(32767*clampf(buf[i],-1,1)))
	var wave = AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	wave.data = bytes
	if loop:
		wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wave.loop_end = buf.size()
		wave.save_to_wav("user://MoonChase.wav")
	print(id," peak ",peak)
	ResourceSaver.save(wave,"res://moon_chase/sounds/"+id+".res")

func _initialize():
	seed(43)
	start(128*E)
	var melody = [
	[76,79,81,0,79,76,74,0],[72,74,76,79,76,0,74,72],
	[69,72,74,0,76,74,72,69],[67,0,69,72,74,0,79,0],
	[76,79,81,84,81,0,79,76],[74,76,79,0,76,74,72,0],
	[69,72,76,74,72,0,69,67],[72,0,0,0,0,67,72,74],
	[81,0,84,81,79,0,76,79],[81,79,76,0,74,72,69,0],
	[72,76,79,0,84,0,81,79],[74,0,76,79,74,0,0,0],
	[81,84,81,79,76,0,72,76],[79,0,76,74,72,69,67,0],
	[69,72,74,76,79,0,74,0],[72,0,0,0,67,69,72,74]]
	var chords = [[36,55,60,64],[33,52,57,60],[41,53,57,60],[43,55,59,62]]
	for bar in 16:
		var ch = chords[[0,1,2,3,0,3,2,0,2,1,0,3,2,0,3,0][bar]]
		for j in 8:
			var at = (bar*8+j)*E + (0.012 if j%2 else 0.0)
			var n = melody[bar][j]
			if n:
				var dur = 0.41 if j<7 and not melody[bar][j+1] else 0.21
				note(at,n,dur+0.09,0.21,0)
				note(at,n,dur,0.085,1)
				note(at+E*1.5,n,0.29,0.035,0)
			if j in [0,4,7]: note(at,ch[0]+(7 if j==4 else 0),0.39,0.18,2)
			if j%2: note(at,ch[1+(j>>1)%3],0.32,0.105)
			if j in [0,4]: note(at,36,0.21,0.2,3)
			if j in [2,6]:
				note(at,68,0.075,0.085,3)
				note(at,60,0.09,0.052,4)
			if j%2: note(at,60,0.052,0.028,4)
			if bar%4==3 and j in [4,5,6]: note(at, [84,88,91][j-4],0.43,0.09,5)
	bake("theme",true)
	start(0.13)
	note(0,65,0.11,0.115,1,0.72)
	note(0,60,0.08,0.028,4)
	bake("wing")
	start(0.44)
	for j in 4: note(j*0.055, [72,76,79,84][j],0.25,0.135)
	bake("boost")
	start(0.32)
	note(0,84,0.12,0.16,1,0.22)
	note(0.13,88,0.15,0.14,1,0.16)
	bake("alert")
	start(0.58)
	note(0,79,0.35,0.2,5)
	note(0.09,84,0.47,0.19,5)
	bake("pass")
	start(0.48)
	note(0,62,0.39,0.26,3,-0.74)
	note(0,60,0.1,0.1,4)
	bake("hit")
	start(1.6)
	note(0,40,0.5,0.4,3)
	note(0,60,0.19,0.15,4)
	for j in 4: note(0.12+j*0.18,[79,76,74,72][j],0.87,0.23,5)
	bake("lock")
	quit()

