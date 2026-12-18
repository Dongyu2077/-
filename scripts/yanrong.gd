extends Skeleton2D
# All joints and mesh vertices share the original 675 x 887 costume coordinates.
var joint={}
var bind={}
var debug_layer=Node2D.new()
var trace=false
var silk_layers=[]
var face
var profile
var rig_meshes=[]
var actor
const HIP=Vector2(370,456)
const LENGTH=191.

func attach(id,parent,at):
	var b=Bone2D.new()
	b.name=id
	b.set_autocalculate_length_and_angle(false)
	b.length=48.
	b.position=at-bind.get(parent,Vector2.ZERO)
	b.rest=b.transform
	joint[id]=b
	bind[id]=at
	(joint[parent] if parent!="" else self).add_child(b)

func build(g):
	actor=g
	name="Yanrong"
	attach("Pelvis","",HIP)
	attach("Waist","Pelvis",Vector2(370,405))
	attach("Chest","Waist",Vector2(370,309))
	attach("Neck","Chest",Vector2(370,192))
	attach("Head","Neck",Vector2(370,162))
	for i in 2:
		var s=str(i)
		var side=i*2-1
		attach("Arm"+s,"Chest",Vector2(370+side*69,224))
		attach("Elbow"+s,"Arm"+s,Vector2(370+side*118,334))
		attach("Hand"+s,"Elbow"+s,Vector2(370+side*200,416))
		var x=370+side*36
		attach("Hip"+s,"Pelvis",Vector2(x,456))
		attach("Knee"+s,"Hip"+s,Vector2(x,647))
		attach("Foot"+s,"Knee"+s,Vector2(x,838))
		attach("Toe"+s,"Foot"+s,Vector2(x+55,838))
		attach("Fold"+s,"Pelvis",Vector2(370+side*88,634))
		attach("Hem"+s,"Fold"+s,Vector2(370+side*110,832))
		draw_slipper(s)
	# The two sides share the exact same seam weights as the coat.
	bind_mesh(g.SKIRT,["Pelvis","Waist","Fold0","Fold1","Hem0","Hem1"],true)
	bind_mesh(g.TORSO,["Pelvis","Waist","Chest","Neck"],false)
	face=image_at("Head",g.HEAD,false)
	face.material=ShaderMaterial.new()
	face.material.shader=preload("res://scripts/voice.gdshader")
	profile=image_at("Head",g.PROFILE,true,562.)
	for i in 2:
		var s=str(i)
		image_at("Arm"+s,g.UPPER[i],i==1)
		image_at("Elbow"+s,g.LOWER[i],i==1)
		var cloth=Node2D.new()
		cloth.z_index=4
		cloth.name="Silk"+s
		add_child(cloth)
		cloth.draw.connect(g.draw_silk.bind(i,cloth))
		silk_layers.append(cloth)
		image_at("Hand"+s,g.HAND[i],i==1)
	add_child(debug_layer)
	debug_layer.draw.connect(draw_joints)
	hide()

func image_at(id,tex,mirror,axis=675.):
	var sprite=Sprite2D.new()
	var crop=actor.CROPS[tex]
	sprite.texture=tex
	sprite.region_enabled=true
	sprite.region_rect=crop
	sprite.region_filter_clip_enabled=true
	sprite.position=crop.get_center()-bind[id]
	if mirror:
		sprite.position.x=axis-crop.get_center().x-bind[id].x
		sprite.flip_h=true
	joint[id].add_child(sprite)
	# Bones are drawn before the two costume meshes by default.
	sprite.z_index=2 if id=="Head" else (5 if id.begins_with("Hand") else 3)
	return sprite

func draw_slipper(s):
	# A narrow embroidered toe peeks from under the robe as the ankle lifts.
	var foot=joint["Foot"+s]
	var sock=Polygon2D.new()
	sock.polygon=PackedVector2Array([Vector2(-18,-98),Vector2(17,-98),Vector2(15,-12),Vector2(-14,-12)])
	sock.color=Color("cdc2b6")
	foot.add_child(sock)
	var outline=Polygon2D.new()
	outline.polygon=PackedVector2Array([Vector2(-19,-36),Vector2(15,-36),Vector2(23,-13),
		Vector2(47,-11),Vector2(57,-16),Vector2(59,-6),Vector2(52,2),Vector2(31,7),Vector2(-19,7)])
	outline.color=Color("19232e")
	foot.add_child(outline)
	for i in 2:
		var line=Line2D.new()
		line.points=PackedVector2Array([Vector2(-18,5),Vector2(30,5),Vector2(51,0),Vector2(57,-6)]) if i==0 else PackedVector2Array([Vector2(14,-11),Vector2(26,-6),Vector2(41,-8),Vector2(53,-12)])
		line.default_color=Color("e1cfb6") if i==0 else Color("5fb7c9")
		line.antialiased=true
		line.width=3 if i==0 else 2
		foot.add_child(line)

func bind_mesh(tex,ids,skirt):
	var mesh=Polygon2D.new()
	mesh.name="Skirt" if skirt else "Coat"
	mesh.texture=tex
	var rect=actor.CROPS[tex]
	var verts=PackedVector2Array()
	var cells=[]
	var channels=[]
	for id in ids:channels.append(PackedFloat32Array())
	for row in 19:
		for col in 13:
			var p=rect.position+rect.size*Vector2(col/12.,row/18.)
			var k=verts.size()
			verts.append(p)
			if col and row:cells.append(PackedInt32Array([k-14,k-13,k,k-1]))
			var w=[]
			if skirt:
				var side=smoothstep(263.,477.,p.x)
				var hip=1.-smoothstep(480.,632.,p.y)
				var waist=hip*(1.-smoothstep(395.,470.,p.y))
				var hem=smoothstep(632.,831.,p.y)
				var middle=1.-hip-hem
				w=[hip-waist,waist,middle*(1.-side),middle*side,hem*(1.-side),hem*side]
			else:
				var bottom=smoothstep(395.,470.,p.y)
				var top=1.-smoothstep(296.,395.,p.y)
				var collar=1.-smoothstep(169.,217.,p.y)
				w=[bottom,1.-bottom-top,top-collar,collar]
			for j in ids.size():channels[j].append(maxf(0.,w[j]))
	mesh.polygon=verts
	mesh.uv=verts
	mesh.polygons=cells
	add_child(mesh)
	mesh.skeleton=NodePath("..")
	for j in ids.size():mesh.add_bone(get_path_to(joint[ids[j]]),channels[j])
	rig_meshes.append(mesh)

# Model space only. Bone2D updates propagate immediately to the hand anchors,
# even when a replay asks for a pose outside the physics tick.
func model(id):
	var b=joint[id]
	var m=b.transform
	while b.get_parent()!=self:
		b=b.get_parent()
		m=b.transform*m
	return m

func skin(id):
	return model(id)*Transform2D(0,-bind[id])

func set_body(depth,travel,pitch,neck,roll,twist,breath):
	joint.Pelvis.position=HIP+Vector2(travel,depth)
	joint.Pelvis.rotation=roll
	joint.Waist.rotation=.54*pitch-roll
	joint.Chest.rotation=.46*pitch
	joint.Chest.position=Vector2(0,-96+breath)
	joint.Chest.scale=Vector2(1.-.13*twist,1.)
	joint.Neck.rotation=.42*neck
	joint.Head.rotation=.58*neck
	joint.Head.scale=Vector2(1./joint.Chest.scale.x,1.)
	joint.Head.position=Vector2(twist*8.,-30.)
	face.visible=not actor.turn_face
	profile.visible=actor.turn_face

func set_arm(i,a,b,hand):
	var s=str(i)
	var sign_x=1.-2.*i
	joint["Arm"+s].rotation=sign_x*a
	joint["Elbow"+s].rotation=sign_x*b
	joint["Hand"+s].rotation=sign_x*hand

func solve_leg(i,target,toe,bend_sign):
	var s=str(i)
	var hip=model("Hip"+s).origin
	var reach=(target-hip).limit_length(2.*LENGTH-.02)
	var alpha=acos(clampf(reach.length()/(2.*LENGTH),0.,1.))*bend_sign
	var angle=reach.angle()-PI*.5-alpha
	joint["Hip"+s].rotation=angle-joint.Pelvis.rotation
	joint["Knee"+s].rotation=alpha*2.
	joint["Foot"+s].rotation=toe-angle-alpha*2.
	var foot=model("Foot"+s).origin
	var knee=model("Knee"+s).origin
	return [knee,foot]

func drape(i,mid,end,angle):
	var s=str(i)
	var fold=joint["Fold"+s]
	var hem=joint["Hem"+s]
	fold.position=model("Pelvis").affine_inverse()*mid
	fold.rotation=-joint.Pelvis.rotation+angle*.36
	hem.position=model("Fold"+s).affine_inverse()*end
	hem.rotation=angle*.64

func refresh():
	for layer in silk_layers:
		layer.transform=actor.root_pose.affine_inverse()
		layer.queue_redraw()
	debug_layer.z_index=7
	debug_layer.visible=trace
	if trace:debug_layer.queue_redraw()

func draw_joints():
	for id in joint:
		var b=joint[id]
		var pos=model(id).origin
		if b.get_parent()!=self:
			var start=model(str(b.get_parent().name)).origin
			var c=Color("fff39b") if not (id.begins_with("Hem") or id.begins_with("Fold")) else Color("fa956e")
			debug_layer.draw_line(start,pos,Color("142131"),9.,true)
			debug_layer.draw_line(start,pos,c,4.,true)
		debug_layer.draw_circle(pos,10.,Color("112730"),true,-1,true)
		debug_layer.draw_circle(pos,6.,Color("87f9ff"),true,-1,true)
