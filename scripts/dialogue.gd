extends RefCounted
# Both channels are indexed from the score clock. Seeking and drum cutaways do
# not stop the wide take. Each decoded texture is reused across render frames.
const DIRECTORY="res://assets/stage/"
var records=FileAccess.get_file_as_bytes(DIRECTORY+"frames.dat")
var file:FileAccess
var pack=-1
var frame=-1
var texture:ImageTexture
var img=Image.new()

var motion=FileAccess.open("res://assets/performers/motion.dat",FileAccess.READ)
var fields=JSON.parse_string(FileAccess.get_file_as_string("res://assets/performers/motion.json"))
var mat=ShaderMaterial.new()
var later:ImageTexture
var vectors:ImageTexture
var buffered=-1

func _init():
	mat.shader=preload("res://scripts/suspended.gdshader")

func decode(target):
	var i=target*12
	var part=records.decode_u32(i)
	if part!=pack:
		file=FileAccess.open(DIRECTORY+"shot%02d.dat"%part,FileAccess.READ)
		if not file:
			pack=-1
			push_error("Missing dialogue segment %d"%part)
			return false
		pack=part
	file.seek(records.decode_u32(i+4))
	if img.load_jpg_from_buffer(file.get_buffer(records.decode_u32(i+8)))!=OK:
		push_error("Could not read dialogue frame %d"%target)
		return false
	return true

func sample(seconds,amount,center,release_wave):
	var exact=seconds*24.
	var target=clampi(floori(exact+.00001),0,records.size()/12-1)
	if target!=frame:
		if not decode(target):return false
		if texture==null:texture=ImageTexture.create_from_image(img)
		else:texture.update(img)
		frame=target
	if amount<.001 and release_wave<.001:return false
	var key=str(frame)
	var tween=fields.has(key)
	if tween and buffered!=frame:
		if not decode(frame+1):return false
		if later==null:later=ImageTexture.create_from_image(img)
		else:later.update(img)
		motion.seek(int(fields[key]))
		var field=Image.create_from_data(320,180,false,Image.FORMAT_RGB8,motion.get_buffer(320*180*3))
		if vectors==null:vectors=ImageTexture.create_from_image(field)
		else:vectors.update(field)
		buffered=frame
	mat.set_shader_parameter("following",later if tween else texture)
	mat.set_shader_parameter("velocity",vectors if tween else texture)
	mat.set_shader_parameter("phase",clampf(exact-frame,0.,1.) if tween else 0.)
	mat.set_shader_parameter("strength",amount)
	mat.set_shader_parameter("center",center)
	mat.set_shader_parameter("release_wave",release_wave)
	return true
