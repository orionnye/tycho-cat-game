class_name Hairball
extends Area2D
## Projectile fired by a Turret. Flight and impact are shaped by `mods`
## (see Upgrades): elements add status effects, behaviours change the path
## (sine wave, boomerang), the impact (bap) or the ending (black hole).
## Bodies that are neither targets nor walls (e.g. the shooter) are ignored.

@export var spin_speed := 14.0
@export var sine_wavelength := 150.0  ## px travelled per full wave
@export var lifetime_limit := 8.0     ## safety net, seconds

var direction := Vector2.RIGHT
var speed := 650.0
var damage := 1
var max_distance := 500.0
var target_group := &"bad_dog"
var shooter: Turret
var mods := {}
var pellet := false  ## Litter Kick pellet: small, plain, short range

var _base_pos := Vector2.ZERO  ## position along the straight path (before sine offset)
var _travelled := 0.0
var _age := 0.0
var _returning := false
var _hit := {}                 ## instance ids hit on the current leg
var _ended := false
var _pierce_left := 0

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_base_pos = position
	var shape: CircleShape2D = $CollisionShape2D.shape.duplicate()
	$CollisionShape2D.shape = shape
	if pellet:
		_sprite.visible = false
		shape.radius = 5.0
	else:
		_sprite.modulate = _tint()
		var b := Upgrades.breadth_scale(_lvl(&"breadth"))
		shape.radius *= b
		_sprite.scale *= b
		_pierce_left = Upgrades.depth_pierce(_lvl(&"depth"))
	queue_redraw()


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > lifetime_limit:
		_end()
		return

	if _returning:
		var home: Variant = _home_position()
		if home == null:
			_end()
			return
		direction = _base_pos.direction_to(home)
		if _base_pos.distance_to(home) < 24.0:
			queue_free()
			return

	var step_speed := speed * (Upgrades.boomerang_return_speed(mods[&"boomerang"]) if _returning else 1.0)
	_base_pos += direction * step_speed * delta
	_travelled += step_speed * delta

	var offset := Vector2.ZERO
	if mods.has(&"sine_wave"):
		var envelope := minf(_travelled / 60.0, 1.0)  # start the wave at the mouth
		var amp := Upgrades.sine_amplitude(mods[&"sine_wave"]) * envelope
		offset = direction.orthogonal() * sin(_travelled / sine_wavelength * TAU) * amp
	position = _base_pos + offset

	_sprite.rotation += spin_speed * delta
	if not _returning and _travelled >= max_distance:
		if mods.has(&"boomerang"):
			_start_return()
		else:
			_end()


func _on_body_entered(body: Node2D) -> void:
	if _ended:
		return
	if body.is_in_group(target_group) and body.has_method("take_hit"):
		var id := body.get_instance_id()
		if _hit.has(id):
			return
		_hit[id] = true
		body.take_hit(damage, body.global_position - direction * 10.0)
		_apply_on_hit(body)
		if mods.has(&"boomerang"):  # boomerangs always pierce
			return
		if _pierce_left > 0:
			_pierce_left -= 1
		else:
			_end()
	elif body is StaticBody2D:
		if mods.has(&"boomerang"):
			if not _returning:
				_start_return()  # bounce home; returning hairballs pass through walls
		else:
			_end()


func _apply_on_hit(body: Node2D) -> void:
	for id in [&"fire", &"poison", &"frost", &"bap"]:
		if mods.has(id) and not body.dead:
			var st := Upgrades.status(id, mods[id])
			st.time *= Upgrades.persistence_mult(_lvl(&"persistence"))
			body.apply_status(id, st)
	if mods.has(&"bap") and not body.dead:
		body.velocity += direction * Upgrades.bap_knockback(mods[&"bap"]) * (1.0 - body.knockback_resist)


func _start_return() -> void:
	_returning = true
	_hit.clear()
	_maybe_black_hole()


func _end() -> void:
	if _ended:
		return
	_ended = true
	if not mods.has(&"boomerang"):
		_maybe_black_hole()
	queue_free()


func _maybe_black_hole() -> void:
	if not mods.has(&"blackhole") or randf() > Upgrades.blackhole_chance(mods[&"blackhole"]):
		return
	var lvl: int = mods[&"blackhole"]
	var hole := BlackHole.new()
	hole.radius = Upgrades.blackhole_radius(lvl) * Upgrades.breadth_scale(_lvl(&"breadth"))
	hole.duration = Upgrades.blackhole_duration(lvl) * Upgrades.persistence_mult(_lvl(&"persistence"))
	hole.target_group = target_group
	hole.position = position
	get_parent().add_child.call_deferred(hole)


func _lvl(id: StringName) -> int:
	return mods.get(id, 0)


func _home_position() -> Variant:
	if not is_instance_valid(shooter):
		return null
	return get_parent().to_local(shooter.global_position)


func _tint() -> Color:
	var c := Color.WHITE
	for id in mods:
		if Upgrades.INFO[id].kind == "element":
			c = c.lerp(Upgrades.INFO[id].color, 0.6)
	return c


func _draw() -> void:
	if pellet:
		# Litter: a little grey clump at chest height with a ground shadow.
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, 5.0, Color(0, 0, 0, 0.3))
		draw_set_transform(Vector2(0, -20))
		draw_rect(Rect2(-4, -4, 8, 8), Color(0.78, 0.74, 0.66))
		draw_rect(Rect2(-4, -4, 8, 8), Color(0.3, 0.28, 0.25), false, 1.5)
		return
	# Small ground shadow under the airborne hairball.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 9.0, Color(0, 0, 0, 0.3))
