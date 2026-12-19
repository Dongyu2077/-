extends RefCounted

const ROOT="res://assets/act2/new/"
const FIELD_BYTES=160*90*2
var tables=[]
var files={}
var flow_files=[]
var previous=-1
var pair=[null,null]
var field:ImageTexture
var look:ImageTexture
var look_index=-1

func _init():
	for n in [1,2]:
		tables.append(JSON.parse_string(FileAccess.get_file_as_string(ROOT+"stage%d.json"%n)))
	for n in 3:
		flow_files.append(FileAccess.open(ROOT+"phase%d.dat"%n,FileAccess.READ))

func frame(channel,index,tex):
	var row=tables[channel][index]
	var name=ROOT+"stage%d_%d.dat"%[channel+1,int(row[0])]
	if not files.has(name):files[name]=FileAccess.open(name,FileAccess.READ)
	var f=files[name]
	f.seek(int(row[1]))
	var img=Image.new()
	if img.load_jpg_from_buffer(f.get_buffer(int(row[2])))!=OK:
		push_error("Unreadable court frame "+str(index))
		return tex
	if tex==null:return ImageTexture.create_from_image(img)
	tex.update(img)
	return tex

func portrait(index):
	index=clampi(index,0,tables[0].size()-1)
	if index!=look_index:
		look=frame(0,index,look)
		look_index=index
	return look

func wide(exact,sprite):
	var n=clampi(floori(exact),0,tables[1].size()-2)
	var mat=sprite.material
	if previous!=n:
		if previous+1!=n or previous<0:pair[n%2]=frame(1,n,pair[n%2])
		pair[1-n%2]=frame(1,n+1,pair[1-n%2])
		var file=flow_files[n/1200]
		file.seek(n%1200*FIELD_BYTES)
		var img=Image.create_from_data(160,90,false,Image.FORMAT_RG8,file.get_buffer(FIELD_BYTES))
		if field==null:field=ImageTexture.create_from_image(img)
		else:field.update(img)
		sprite.texture=pair[n%2]
		mat.set_shader_parameter("following",pair[1-n%2])
		mat.set_shader_parameter("velocity",field)
		previous=n
	# Each 20 s take has its own camera framing. Never interpolate across a cut.
	mat.set_shader_parameter("phase",0. if n%600==599 else clampf(exact-n,0.,1.))

