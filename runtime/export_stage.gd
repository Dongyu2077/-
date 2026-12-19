extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var stage = load("res://AerialTheater.tscn").instantiate()
	root.add_child(stage)
	var file := FileAccess.open("res://runtime/theater.bin",FileAccess.WRITE)
	for group in [stage.frame,stage.get_node("RestorationStudio")]:
		for part in group.find_children("*","MeshInstance3D",true,false):
			# The projection and translucent haze are drawn separately in the city.
			if part.mesh is QuadMesh:
				continue
			var material = part.get_active_material(0)
			var color := Color.GRAY
			if material is StandardMaterial3D:
				color = material.albedo_color
				if material.emission_enabled:
					color = material.emission.lightened(0.17)
			elif material is ShaderMaterial and material.get_shader_parameter("base_tint") is Color:
				color = material.get_shader_parameter("base_tint")
			var arrays = part.mesh.surface_get_arrays(0)
			var vertices = arrays[Mesh.ARRAY_VERTEX]
			var indices = arrays[Mesh.ARRAY_INDEX]
			var count: int = indices.size() if indices != null and indices.size() else vertices.size()
			for i in count:
				var k: int = indices[i] if indices != null and indices.size() else i
				var v: Vector3 = part.global_transform * vertices[k]
				var normal: Vector3 = part.global_basis * arrays[Mesh.ARRAY_NORMAL][k]
				var shade := 0.48 + 0.52 * maxf(0.0, normal.dot(Vector3(-0.4,0.6,0.7)))
				for n in [v.x,v.y,v.z,color.r*shade,color.g*shade,color.b*shade]:
					file.store_float(n)
	file.close()
	await create_timer(1.2).timeout
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("res://runtime/theater.png")
	quit()

