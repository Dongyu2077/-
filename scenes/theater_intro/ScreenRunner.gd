extends Node

const SHEET := preload("res://scenes/theater_intro/assets/zhao_fluorescent.png")
const SCREEN := Vector2i(256, 90)
const FRONT := Rect2(170, 20, 279, 424)
const RUN := [
	Rect2(140, 547, 300, 414),
	Rect2(588, 547, 351, 414),
	Rect2(1086, 547, 322, 414)
]

var left_sprite: Sprite2D
var right_sprite: Sprite2D
var surfaces: Array[MeshInstance3D] = []
var runner: Sprite3D
var ledge := Vector3(3.58, -0.09, -0.36)
var launch: Vector3

func perform(studio: Node3D) -> void:
	left_sprite = mount_screen(studio.get_node("Console/RepairSignal"), 1.37)
	right_sprite = mount_screen(studio.get_node("Console/TheaterRelay"), 1.53)
	right_sprite.hide()
	draw_at(0.0)
	var playback := create_tween()
	playback.tween_method(draw_at, 0.0, 5.31, 5.31)
	await playback.finished
	right_sprite.hide()
	var monitor := studio.get_node("Console/TheaterRelay") as Node3D
	launch = studio.to_local(monitor.to_global(Vector3(0.65, -0.065, 0.15)))
	runner = Sprite3D.new()
	runner.texture = SHEET
	runner.region_enabled = true
	runner.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	runner.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	studio.add_child(runner)
	jump_to_ledge(0.0)
	var escape := create_tween()
	escape.tween_method(jump_to_ledge, 0.0, 1.0, 0.65)
	escape.tween_interval(0.36)
	escape.tween_method(dive_into_city, 0.0, 1.0, 1.95)
	await escape.finished
	runner.queue_free()


func jump_to_ledge(u: float) -> void:
	runner.region_rect = RUN[1] if u < 1.0 else FRONT
	runner.pixel_size = lerpf(0.00069, 0.00091, u)
	runner.position = launch.lerp(ledge, u) + Vector3.UP * 1.35 * u * (1.0 - u)


func dive_into_city(u: float) -> void:
	runner.region_rect = RUN[2]
	runner.position = ledge + Vector3(4.9 * u, 6.4 * u - 11.7 * u * u, -7.0 * u)
	runner.rotation.z = -0.55 * smoothstep(0.22, 0.8, u)
	runner.pixel_size = lerpf(0.00091, 0.00058, u)
	runner.modulate.a = 1.0 - smoothstep(0.76, 0.97, u)


func mount_screen(monitor: Node3D, screen_width: float) -> Sprite2D:
	var viewport := SubViewport.new()
	viewport.size = SCREEN
	viewport.disable_3d = true
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)


	var sprite := Sprite2D.new()
	sprite.texture = SHEET
	sprite.region_enabled = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.region_filter_clip_enabled = true
	sprite.show_behind_parent = false
	viewport.add_child(sprite)

	var quad := QuadMesh.new()
	quad.size = Vector2(screen_width - 0.07, 0.405)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = viewport.get_texture()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	var surface := MeshInstance3D.new()
	surface.mesh = quad
	surface.material_override = material
	surface.position = Vector3(0, -0.065, 0.141)
	monitor.add_child(surface)
	surfaces.append(surface)
	return sprite

func draw_at(time: float) -> void:
	left_sprite.visible = time < 2.18
	right_sprite.visible = time >= 3.64 and time < 5.64
	var frame: Rect2 = RUN[int(time * 12.0) % RUN.size()]
	var bounce := 3.4 * absf(sin(time * TAU * 4.0))
	if left_sprite.visible:
		var travel := smoothstep(0.42, 2.18, time)
		var region := FRONT if time < 0.42 else frame
		set_pose(left_sprite, region, lerpf(42.0, 294.0, travel), bounce if time >= 0.42 else 0.0)
		left_sprite.modulate.a = smoothstep(0.0, 0.28, time)
	if right_sprite.visible:
		var travel := clampf((time - 3.64) / 2.0, 0.0, 1.0)
		set_pose(right_sprite, frame, lerpf(-38.0, 294.0, travel), bounce)

func set_pose(sprite: Sprite2D, region: Rect2, x: float, lift: float) -> void:
	var scale_factor := 64.0 / region.size.y
	sprite.region_rect = region
	sprite.scale = Vector2.ONE * scale_factor
	sprite.position = Vector2(x, 48.0 - lift)

func _exit_tree() -> void:
	for surface in surfaces:
		if is_instance_valid(surface):
			surface.queue_free()
