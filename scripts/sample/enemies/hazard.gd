class_name Hazard
extends Node2D
## A ground patch (trail) or a following field (aura) built from a HazardSpec.
## Applies the spec's status to bodies in `spec.affects_group` inside its radius.

const CHECK_INTERVAL := 0.1

var spec: HazardSpec
var is_aura := false

var _age := 0.0
var _check := 0.0
var _blobs: Array[Vector3] = []  ## x, y offset + radius for goop/lava shapes


func _ready() -> void:
	z_index = -1  # on the floor, under characters
	var n := 4 if spec.style in [HazardSpec.Style.GOOP, HazardSpec.Style.LAVA] else 1
	for i in n:
		var off := Vector2.from_angle(randf() * TAU) * spec.radius * randf_range(0.0, 0.45)
		_blobs.append(Vector3(off.x, off.y * 0.6, spec.radius * randf_range(0.45, 0.75)))


func _physics_process(delta: float) -> void:
	_age += delta
	if not is_aura and _age >= spec.lifetime:
		queue_free()
		return
	_check -= delta
	if _check <= 0.0:
		_check = CHECK_INTERVAL
		var r2 := spec.radius * spec.radius
		for body in get_tree().get_nodes_in_group(spec.affects_group):
			# Squash vertically to match the drawn ellipse.
			var d: Vector2 = body.global_position - global_position
			d.y /= 0.6
			if d.length_squared() <= r2 and body.has_method("apply_status"):
				body.apply_status(spec.id, spec.make_status())
	queue_redraw()


func _fade() -> float:
	if is_aura:
		return 1.0
	return clampf(_age / 0.15, 0.0, 1.0) * clampf((spec.lifetime - _age) / 0.8, 0.0, 1.0)


func _draw() -> void:
	var a := _fade()
	var c := spec.color
	match spec.style:
		HazardSpec.Style.GOOP:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
			for b in _blobs:
				draw_circle(Vector2(b.x, b.y / 0.6), b.z, Color(c.darkened(0.35), 0.75 * a))
			for b in _blobs:
				draw_circle(Vector2(b.x, b.y / 0.6), b.z * 0.8, Color(c, 0.7 * a))
				draw_circle(Vector2(b.x - b.z * 0.3, b.y / 0.6 - b.z * 0.3), b.z * 0.18, Color(1, 1, 1, 0.5 * a))
		HazardSpec.Style.LAVA:
			var pulse := 0.85 + 0.15 * sin(_age * 9.0 + _blobs[0].x)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
			for b in _blobs:
				draw_circle(Vector2(b.x, b.y / 0.6), b.z * 1.15, Color(c.darkened(0.5), 0.6 * a))
			for b in _blobs:
				draw_circle(Vector2(b.x, b.y / 0.6), b.z * 0.85 * pulse, Color(c, 0.85 * a))
				draw_circle(Vector2(b.x, b.y / 0.6), b.z * 0.4 * pulse, Color(1.0, 0.9, 0.4, 0.9 * a))
		HazardSpec.Style.FROST:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
			draw_circle(Vector2.ZERO, spec.radius, Color(c, 0.12 * a))
			draw_arc(Vector2.ZERO, spec.radius, 0.0, TAU, 64, Color(c, 0.5 * a), 2.0, true)
			for i in 6:  # slowly turning snowflake spokes
				var ang := _age * 0.6 + i * TAU / 6.0
				var p := Vector2.from_angle(ang) * spec.radius * 0.7
				draw_line(p * 0.75, p, Color(1, 1, 1, 0.6 * a), 2.0, true)
				draw_line(p, p + Vector2.from_angle(ang + 0.6) * 6.0, Color(1, 1, 1, 0.6 * a), 1.5, true)
				draw_line(p, p + Vector2.from_angle(ang - 0.6) * 6.0, Color(1, 1, 1, 0.6 * a), 1.5, true)
		_:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
			draw_circle(Vector2.ZERO, spec.radius, Color(c, 0.5 * a))
