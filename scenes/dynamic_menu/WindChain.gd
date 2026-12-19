@tool
extends RefCounted

var anchors := PackedVector2Array()
var position := PackedVector2Array()
var previous := PackedVector2Array()
var last_step := PackedVector2Array()
var lengths := PackedFloat32Array()
var phase := 0.0
var gravity_scale := 1.0


func _init(points: PackedVector2Array, wind_phase: float, weight: float) -> void:
	anchors = points
	position = anchors.duplicate()
	previous = anchors.duplicate()
	last_step = anchors.duplicate()
	phase = wind_phase
	gravity_scale = weight
	for index in range(anchors.size() - 1):
		lengths.append(anchors[index].distance_to(anchors[index + 1]))


func step(dt: float, airflow: Vector2, clock: float, softness: float, gravity: float, damping: float, amplitude: float, constraint: float, speed: float) -> void:
	last_step = position.duplicate()
	var count := position.size()
	for index in range(1, count):
		var t := float(index) / (count - 1)
		var velocity := (position[index] - previous[index]) * exp(-damping * dt)
		var wind := airflow.rotated(sin(clock * speed * .79 - t * 2.7 + phase) * .29)
		var follow := (anchors[index] - position[index]) * lerpf(26.0, 8.0, softness)
		var flutter := Vector2(sin(clock * speed * 1.6 - t * 5.0 + phase), cos(clock * speed * 2.4 - t * 4.2 + phase)) * 16.0
		var force := follow + (wind * (0.77 + .23 * t) + Vector2(0, gravity * gravity_scale) + flutter * t * t) * t
		previous[index] = position[index]
		position[index] += velocity + force * dt * dt
	position[0] = anchors[0]
	for iteration in range(5):
		for index in range(count - 1):
			var delta := position[index + 1] - position[index]
			var error := delta * (1.0 - lengths[index] / maxf(delta.length(), .001)) * constraint
			position[index + 1] -= error if index == 0 else error * .5
			if index > 0:
				position[index] += error * .5
		for index in range(1, count):
			var limit := amplitude * pow(float(index) / (count - 1), 0.78)
			position[index] = anchors[index] + (position[index] - anchors[index]).limit_length(limit)


func shader_anchors() -> PackedVector2Array:
	var result := anchors.duplicate()
	result.resize(16)
	return result


func shader_movement(alpha: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	result.resize(16)
	for index in range(anchors.size()):
		result[index] = last_step[index].lerp(position[index], alpha) - anchors[index]
	return result
