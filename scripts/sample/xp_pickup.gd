@tool
class_name XpPickup
extends Node2D
## Experience orb dropped by bad dogs. Sits on the floor until a Collector's
## magnet range reaches it, then flies to the collector and is collected.

@export var value := 1
@export var color := Color(0.35, 0.85, 1.0):
	set(v):
		color = v
		queue_redraw()
@export var size := 7.0
@export var pull_acceleration := 2200.0
@export var max_pull_speed := 900.0
@export var pop_speed := 120.0  ## little scatter when dropped

var _collector: Collector
var _velocity := Vector2.ZERO
var _age := 0.0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group("pickup")
	_velocity = Vector2.from_angle(randf() * TAU) * pop_speed
	_age = randf() * TAU


func magnetize(collector: Collector) -> void:
	if _collector == null:
		_collector = collector


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_age += delta
	if is_instance_valid(_collector):
		var to := _collector.global_position - global_position
		if to.length() <= _collector.collect_radius:
			_collector.collect(self)
			return
		_velocity = _velocity.move_toward(to.normalized() * max_pull_speed, pull_acceleration * delta)
	else:
		_collector = null
		_velocity = _velocity.move_toward(Vector2.ZERO, 400.0 * delta)
	global_position += _velocity * delta
	queue_redraw()


func _draw() -> void:
	var bob := sin(_age * 4.0) * 2.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, size, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2(0, -10 + bob))
	draw_circle(Vector2.ZERO, size * 1.8, Color(color, 0.18))
	var s := size
	var gem := PackedVector2Array([Vector2(0, -s * 1.3), Vector2(s, 0), Vector2(0, s * 1.3), Vector2(-s, 0)])
	draw_colored_polygon(gem, color)
	draw_polyline(gem + PackedVector2Array([gem[0]]), Color.WHITE, 1.5, true)
	draw_line(Vector2(-s * 0.4, -s * 0.3), Vector2(0, -s * 0.9), Color(1, 1, 1, 0.8), 1.5)
