extends Control

const EMERGE := preload("assets/zhao_emerge.png")
const CLIMB := preload("assets/zhao_climb.png")
const JUMP := preload("assets/zhao_jump.png")
const PEEK := preload("assets/zhao_peek.png")
const CELL := 104
const FRAMES := 12
const ICE := Color("#86efff")

var archive := Rect2(24, 261, 115, 108)
var bird := Rect2(24, 27, 115, 108)
var ship := Rect2(24, 144, 115, 108)
var from_bird := false
var progress := -1.0
var unlocked := false
var hovered := false
var clock := 0.0
var folder_front: CanvasItem
var grip_overlay := Control.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	grip_overlay.z_index = 3
	grip_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grip_overlay)
	grip_overlay.draw.connect(draw_grip)


func _process(delta: float) -> void:
	clock += delta
	if is_instance_valid(folder_front):
		folder_front.z_index = 2 if not from_bird and progress >= 0.0 and progress < 0.48 else 0
	queue_redraw()
	grip_overlay.queue_redraw()


func _draw() -> void:
	var game_hatch := bird.position + Vector2(58, 42)
	if unlocked:
		var active_card := ship if from_bird else bird
		var pulse := 0.68 + 0.22 * sin(clock * 4)
		var outline := Color(ICE, 0.95 if hovered else pulse)
		draw_rect(active_card.grow(3), Color(0.25, 0.74, 0.85, 0.13 if hovered else 0.05))
		draw_rect(active_card.grow(3), outline, false, 2)
		return
	if progress < 0.0 or progress >= 1.0:
		return
	if from_bird:
		draw_ship_transfer(game_hatch)
		return

	var lip := archive.position + Vector2(57, 45)
	var landing := lip + Vector2(0, -1)
	var takeoff := landing + Vector2(54, -30)
	var bird_edge := game_hatch + Vector2(35, 16)
	if progress < 0.48:
		var age := progress / 0.48
		var reveal := 0.57 * smoothstep(0.06, 0.50, age) + 0.43 * smoothstep(0.62, 0.92, age)
		var at := lip + Vector2(sin(age * TAU) * 2, lerpf(49, -14, reveal))
		draw_pose(PEEK, age, at, sin(age * PI) * 0.065, 0.91, lip.y + 4.0)
	elif progress < 0.65:
		var age := (progress - 0.48) / 0.17
		var at := (lip - Vector2(0, 14)).lerp(landing, age)
		at += Vector2(0, -69 * sin(age * PI))
		draw_pose(PEEK, age, at, -0.18 * sin(age * PI), lerpf(0.91, 0.98, sin(age * PI)))
	elif progress < 0.74:
		var age := (progress - 0.65) / 0.09
		var motion := smoothstep(0.12, 0.93, age)
		var at := landing.lerp(takeoff, motion)
		draw_pose(PEEK if age < 0.46 else CLIMB, age, at, motion * 0.11,
			0.91 - sin(age * PI) * 0.07)
	elif progress < 0.92:
		var age := (progress - 0.74) / 0.18
		var lift := smoothstep(0.0, 1.0, age)
		var at := takeoff.lerp(bird_edge, lift) + Vector2(32, -31) * sin(age * PI)
		draw_pose(JUMP, age, at, sin(age * TAU) * 0.095, lerpf(0.91, 0.76, lift))
	else:
		var age := (progress - 0.92) / 0.08
		var entry := smoothstep(0.0, 1.0, age)
		draw_pose(JUMP, age, bird_edge.lerp(game_hatch, entry), -0.10 * sin(age * PI),
			lerpf(0.76, 0.34, entry))


func draw_grip() -> void:
	if from_bird or progress < 0.31 or progress >= 0.50:
		return
	var at := archive.position + Vector2(57, 45)
	var lift := smoothstep(0.31, 0.37, progress) * (1.0 - smoothstep(0.475, 0.50, progress))
	for side in [-1.0, 1.0]:
		var hand := (at + Vector2(side * lerpf(15, 21, lift), lerpf(-8, 3, lift))).round()
		grip_overlay.draw_rect(Rect2(hand - Vector2(5, 5), Vector2(10, 10)), Color("#252030"))
		grip_overlay.draw_rect(Rect2(hand - Vector2(3, 4), Vector2(7, 8)), Color("#f8d6bf"))


func draw_ship_transfer(origin: Vector2) -> void:
	var destination := ship.position + Vector2(57, 43)
	var ledge := origin + Vector2(76, 4)
	var approach := destination + Vector2(42, 11)
	if progress < 0.38:
		var phase := progress / 0.38
		var climb := smoothstep(0.0, 1.0, phase)
		var at := origin.lerp(ledge, climb) - Vector2(0, sin(phase * PI) * 12)
		draw_pose(EMERGE, phase, at, sin(phase * PI) * 0.25, lerpf(0.33, 1.08, climb))
	elif progress < 0.82:
		var phase := (progress - 0.38) / 0.44
		var travel := smoothstep(0.0, 1.0, phase)
		var at := ledge.lerp(approach, travel) + Vector2(49, -22) * sin(phase * PI)
		draw_pose(JUMP, phase, at, -0.16 * sin(phase * PI), lerpf(1.08, 0.79, travel))
	else:
		var phase := (progress - 0.82) / 0.18
		var dive := smoothstep(0.0, 1.0, phase)
		draw_pose(JUMP, phase, approach.lerp(destination, dive), -sin(phase * PI) * 0.22,
			lerpf(0.79, 0.30, dive))


func draw_pose(atlas: Texture2D, age: float, at: Vector2, angle: float, zoom: float, clip_bottom := INF) -> void:
	var index := clampi(floori(age * FRAMES), 0, FRAMES - 1)
	var source := Vector2(index % 4, floori(index / 4.0)) * CELL
	var half := CELL * 0.5
	var height := clampf(floorf((clip_bottom - at.y) / zoom + half), 0.0, CELL)
	if height <= 0.0:
		return
	draw_set_transform(at.round(), angle, Vector2.ONE * zoom)
	draw_texture_rect_region(atlas, Rect2(-half, -half, CELL, height), Rect2(source, Vector2(CELL, height)))
	draw_set_transform(Vector2.ZERO)
