@tool
class_name Collector
extends Node2D
## Pickup magnet. Attach as a child of a body: pickups within `magnet_range`
## fly to it and are collected within `collect_radius`. 5/6 tune range live.

signal collected(pickup: Node2D)

@export_range(20.0, 1200.0, 10.0) var magnet_range := 110.0:
	set(v):
		magnet_range = clampf(v, 20.0, 1200.0)
		queue_redraw()
@export var collect_radius := 24.0
@export var live_controls := true
@export var range_step := 30.0

@export_group("Debug")
@export var show_range := true:
	set(v):
		show_range = v
		queue_redraw()
@export var range_color := Color(0.35, 0.85, 1.0, 0.18):
	set(v):
		range_color = v
		queue_redraw()


func _ready() -> void:
	if not Engine.is_editor_hint():
		InputDefaults.ensure()


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or get_parent().get("dead"):
		return
	var r2 := magnet_range * magnet_range
	for p in get_tree().get_nodes_in_group("pickup"):
		if global_position.distance_squared_to(p.global_position) <= r2:
			p.magnetize(self)


func collect(pickup: Node2D) -> void:
	if pickup.is_queued_for_deletion():
		return
	collected.emit(pickup)
	pickup.queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not live_controls:
		return
	if event.is_action_pressed("magnet_range_down"):
		magnet_range -= range_step
	elif event.is_action_pressed("magnet_range_up"):
		magnet_range += range_step


func _draw() -> void:
	if show_range:
		var segments := 48
		for i in segments:  # dashed circle so it reads differently from the turret range
			if i % 2 == 0:
				var a := TAU * i / segments
				draw_arc(Vector2.ZERO, magnet_range, a, a + TAU / segments, 4, range_color, 2.0, true)
