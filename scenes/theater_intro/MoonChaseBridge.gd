extends Control

const GAME_SIZE := Vector2i(1280, 720)
@export var game_scene: PackedScene
var display := SubViewportContainer.new()


func _ready() -> void:
	var margin := ColorRect.new()
	margin.color = Color("#08060b")
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	display.size = Vector2(GAME_SIZE)
	add_child(display)
	var viewport := SubViewport.new()
	viewport.size = GAME_SIZE
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	display.add_child(viewport)
	var game := game_scene.instantiate()
	if game.has_signal("chase_finished"):
		game.connect("chase_finished", return_to_story)
	if game.has_signal("flight_finished"):
		var complete := func():
			var city := preload("res://Parkour.tscn").instantiate()
			add_child(city)
			display.queue_free()
			margin.queue_free()
			city.play_desktop_escape()
		game.connect("flight_finished", complete, CONNECT_ONE_SHOT)
	viewport.add_child(game)
	resized.connect(fit_game)
	fit_game()


func fit_game() -> void:
	if not is_instance_valid(display):
		return
	var dimensions := Vector2(GAME_SIZE)
	var factor := minf(size.x / dimensions.x, size.y / dimensions.y)
	display.position = (size - dimensions * factor) * 0.5
	display.scale = Vector2.ONE * maxf(factor, 0.001)


func return_to_story() -> void:
	get_tree().call_deferred("change_scene_to_file", "res://scenes/theater_intro/AerialTheaterAfterChase.tscn")
