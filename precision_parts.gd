extends RefCounted

# Work in the panel's XY plane, with Z pointing out of its face.
# All static parts sharing a finish are submitted as one surface.
var surfaces := {}
var orientation: Basis

func _init(basis := Basis.IDENTITY) -> void:
	orientation = basis

func surface(material: Material) -> SurfaceTool:
	if not surfaces.has(material):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		surfaces[material] = tool
	return surfaces[material]

func triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	tool.set_normal(orientation * (c-a).cross(b-a).normalized())
	for point in [a,b,c]:
		tool.add_vertex(orientation * point)

func strip(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	triangle(tool,a,b,c)
	triangle(tool,a,c,d)

func panel(at: Vector3, width: float, height: float, depth: float, cut: float, material: Material, angle := 0.0) -> void:
	var tool := surface(material)
	var x := width * 0.5
	var y := height * 0.5
	var bevel := minf(depth * 0.27, cut * 0.38)
	var front := Vector3.BACK * depth * 0.5
	var outline := PackedVector2Array([
		Vector2(cut-x,-y),Vector2(x-cut,-y),Vector2(x,cut-y),Vector2(x,y-cut),
		Vector2(x-cut,y),Vector2(cut-x,y),Vector2(-x,y-cut),Vector2(-x,cut-y)])
	var rim := PackedVector3Array()
	var face := PackedVector3Array()
	for p in outline:
		var q := p.rotated(angle)
		var inset := (p-p.sign()*bevel).rotated(angle)
		rim.append(at + Vector3(q.x,q.y,0))
		face.append(at + Vector3(inset.x,inset.y,0) + front)
	var shoulder := front - Vector3.BACK * bevel
	for i in 8:
		var a := rim[i-1]
		var b := rim[i]
		triangle(tool,at+front,face[i],face[i-1])
		triangle(tool,at-front,a-front,b-front)
		strip(tool,face[i-1],face[i],b+shoulder,a+shoulder)
		strip(tool,a+shoulder,b+shoulder,b-front,a-front)

func arc(at: Vector3, radius: float, thickness: float, depth: float, start: float, span: float, material: Material) -> void:
	var tool := surface(material)
	var steps := maxi(3,ceili(span*8))
	var back := Vector3.FORWARD * depth
	for i in steps:
		var angle := start + span*i/steps
		var next := angle + span/steps
		var u := Vector3(cos(angle),sin(angle),0)
		var v := Vector3(cos(next),sin(next),0)
		var a := at + u*radius
		var b := at + v*radius
		var c := b - v*thickness
		var d := a - u*thickness
		strip(tool,a,d,c,b)
		strip(tool,a,b,b+back,a+back)
		strip(tool,c,d,d+back,c+back)
		strip(tool,a+back,b+back,c+back,d+back)
		if i == 0:
			strip(tool,d,a,a+back,d+back)
		if i == steps-1:
			strip(tool,b,c,c+back,b+back)

func mount(parent: Node3D) -> void:
	for material in surfaces:
		var part := MeshInstance3D.new()
		var tool: SurfaceTool = surfaces[material]
		tool.index()
		part.mesh = tool.commit()
		part.material_override = material
		parent.add_child(part)
