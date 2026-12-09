class_name BlackHole
extends Node2D
## Temporary vortex left by a Black Hole hairball: pulls targets toward its
## centre and periodically damages anything near the core.

@export var radius := 100.0
@export var duration := 2.0
@export var pull := 1600.0          ## px/s² at the centre, fading to 0 at the rim
@export var core_ratio := 0.45      ## fraction of radius that takes damage
@export var damage := 1
@export var tick_interval := 0.6
@export var target_group := &"bad_dog"

var _age := 0.0
var _tick := 0.0


func _ready() -> void:
	z_index = -1  # on the floor, under characters


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= duration:
		queue_free()
		return
	_tick -= delta
	var do_tick := _tick <= 0.0
	if do_tick:
		_tick += tick_interval
	for body in get_tree().get_nodes_in_group(target_group):
		var to_center: Vector2 = global_position - body.global_position
		var d := to_center.length()
		if d > radius or d < 1.0:
			continue
		var strength := 1.0 - d / radius
		body.velocity += to_center / d * pull * (0.35 + 0.65 * strength) * delta * (1.0 - body.knockback_resist)
		body.apply_status(&"blackhole", {"time": 0.15, "damage": 0, "tick_interval": 1.0, "slow": 0.5, "color": Color(0.6, 0.4, 1.0)})
		if do_tick and d <= radius * core_ratio:
			body.take_damage(damage)
	queue_redraw()


func _draw() -> void:
	var fade := minf(_age / 0.2, 1.0) * minf((duration - _age) / 0.3, 1.0)
	var r := radius * (0.85 + 0.15 * sin(_age * 6.0))
	draw_circle(Vector2.ZERO, r, Color(0.25, 0.1, 0.45, 0.18 * fade))
	for i in 4:  # rotating spiral arms
		var a0 := _age * 5.0 + i * TAU / 4.0
		draw_arc(Vector2.ZERO, r * (0.35 + 0.15 * i), a0, a0 + 2.2, 24, Color(0.7, 0.5, 1.0, 0.55 * fade), 3.0, true)
	draw_circle(Vector2.ZERO, radius * 0.16, Color(0.05, 0.0, 0.1, 0.9 * fade))
