extends Node2D

const CITY = preload("res://scenes/ending/assets/city.png")
var mode := 0
var progress := 0.0
var time := 0.0

func _process(delta: float) -> void:
	if mode != 2:
		time += delta
	queue_redraw()

func _draw() -> void:
	if mode == 1:
		draw_stage()
		return
	draw_texture_rect(CITY, Rect2(0, 0, 1280, 720), false)
	draw_rect(Rect2(0, 0, 1280, 720), Color("#140a2225"))
	for i in range(25):
		var x := fposmod(i * 231.7 - time * (16.0 + i % 12), 1300.0)
		var y := fposmod(i * 102.4 + time * (9.0 + i % 6), 730.0)
		draw_set_transform(Vector2(x, y), i + time * 0.75, Vector2(1.0, 0.48))
		draw_circle(Vector2.ZERO, 1.8 + i % 3, Color("#f6a0bd68"), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)

func shape(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)

func draw_stage() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("#140b18"))
	for i in range(90):
		var amount := float(i) / 89
		draw_rect(Rect2(0, i * 8, 1280, 8), Color("#211024").lerp(Color("#623337"), amount))
	shape([Vector2(0, 580), Vector2(1280, 580), Vector2(1280, 720), Vector2(0, 720)], Color("#391d25"))
	for i in range(17):
		draw_line(Vector2(440 + i * 25, 581), Vector2(-280 + i * 115, 720), Color("#8d51434d"), 2.0)
	draw_line(Vector2(0, 580), Vector2(1280, 580), Color("#ac7050"), 2.0)
	shape([Vector2(562, 30), Vector2(720, 30), Vector2(926, 602), Vector2(359, 602)], Color("#ffd8a61f"))
	for i in range(36):
		var dust := Vector2(390 + fposmod(i * 53.7, 504), 89 + fposmod(i * 76.4 + time * 10, 480))
		draw_circle(dust, 1.1, Color("#ffcd918d"), true, -1.0, true)
	var curtain_bottom := lerpf(92.0, 722.0, progress)
	for i in range(128):
		var x := i * 10.0
		var fold := (sin(x * 0.064) + 1.0) * 0.5
		draw_rect(Rect2(x, 0, 10.2, curtain_bottom - 7 * fold), Color("#290d1b").lerp(Color("#893442"), fold))
		draw_line(Vector2(x, curtain_bottom - 13 - 7 * fold), Vector2(x + 10.2, curtain_bottom - 13 - 7 * fold), Color("#c7895d"), 2.0)
	draw_rect(Rect2(0, 0, 82, 720), Color("#1b0d19"))
	draw_rect(Rect2(1198, 0, 82, 720), Color("#1b0d19"))
	for x in [79.0, 1201.0]:
		draw_line(Vector2(x, 0), Vector2(x, 720), Color("#b68154"), 2.0)
