@tool
class_name Player
extends CharacterBody2D
## Monostick top-down controller: one stick/axis pair drives movement,
## and facing follows the movement direction.
## BadDog extends this class and only swaps where movement input comes from.

signal health_changed(health: int, max_health: int)
signal died

@export_group("Movement")
@export var max_speed := 320.0
@export var acceleration := 2400.0   ## px/s² while there is input
@export var friction := 2800.0       ## px/s² of slowdown with no input
@export var turn_speed := 16.0       ## how quickly facing catches up to movement

@export_group("Health")
@export var max_health := 5
@export var invulnerable_time := 0.8  ## seconds of immunity after a hit
@export var knockback := 420.0        ## px/s shove away from the attacker

@export_group("Look")
@export var waddle_angle := 0.14     ## max sprite tilt (radians) at full speed
@export var waddle_speed := 14.0     ## tilt oscillation rate
@export var shadow_size := Vector2(26, 9):
	set(v):
		shadow_size = v
		queue_redraw()

var facing_angle := 0.0
var move_input := Vector2.ZERO
var health := 0
var dead := false
var speed_multiplier := 1.0  ## lowered by slowing status effects
var move_speed_scale := 1.0  ## raised/lowered by abilities (e.g. a charge dash)
var knockback_resist := 0.0  ## 0..1, scales knockback received
var immunities: Array[StringName] = []  ## status ids this body ignores
var statuses := {}           ## id -> {time, damage, tick_interval, tick_timer, slow, color}
var _invulnerable := 0.0
var _waddle_time := 0.0

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	health = max_health
	_on_ready()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	_pre_move(delta)
	move_input = Vector2.ZERO if dead else _get_move_input()

	if move_input != Vector2.ZERO:
		velocity = velocity.move_toward(move_input * max_speed * speed_multiplier * move_speed_scale, acceleration * delta)
		facing_angle = lerp_angle(facing_angle, move_input.angle(), 1.0 - exp(-turn_speed * delta))
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)

	move_and_slide()
	_after_move()
	_process_statuses(delta)
	_update_flash(delta)
	_animate_sprite(delta)


# --- Overridable hooks -------------------------------------------------------

func _on_ready() -> void:
	InputDefaults.ensure()
	add_to_group("player")


## Runs at the start of each physics frame, before input/movement.
func _pre_move(_delta: float) -> void:
	pass


## Direction (length 0..1) this body wants to move this frame.
func _get_move_input() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


## Called after move_and_slide(); inspect slide collisions here.
func _after_move() -> void:
	for i in get_slide_collision_count():
		var other := get_slide_collision(i).get_collider() as Node2D
		if other and other.is_in_group("bad_dog"):
			take_hit(other.damage, other.global_position)


# --- Health ------------------------------------------------------------------

## A direct hit: damage + knockback + brief invulnerability.
func take_hit(amount: int, from_position: Vector2) -> void:
	if dead or _invulnerable > 0.0:
		return
	_invulnerable = invulnerable_time
	velocity += from_position.direction_to(global_position) * knockback * (1.0 - knockback_resist)
	take_damage(amount)


## Raw damage (used by hits and damage-over-time); ignores invulnerability.
func take_damage(amount: int) -> void:
	if dead:
		return
	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)
	if health == 0:
		dead = true
		statuses.clear()
		speed_multiplier = 1.0
		sprite.self_modulate = Color.WHITE
		died.emit()


# --- Status effects (fire, poison, frost...) ----------------------------------

## `status` keys: time, damage, tick_interval, slow (0..1), color. See Elements.
## Re-applying refreshes the duration and keeps the strongest values.
func apply_status(id: StringName, status: Dictionary) -> void:
	if dead or id in immunities:
		return
	if statuses.has(id):
		var cur: Dictionary = statuses[id]
		cur.time = maxf(cur.time, status.time)
		cur.damage = maxi(cur.damage, status.damage)
		cur.slow = maxf(cur.slow, status.slow)
	else:
		var s := status.duplicate()
		s.tick_timer = s.tick_interval
		statuses[id] = s


func _process_statuses(delta: float) -> void:
	var slow := 0.0
	var tint := Color.WHITE
	for id in statuses.keys():
		var s: Dictionary = statuses[id]
		s.time -= delta
		if s.damage > 0:
			s.tick_timer -= delta
			if s.tick_timer <= 0.0:
				s.tick_timer += s.tick_interval
				take_damage(s.damage)
				if dead:
					return
		slow = maxf(slow, s.slow)
		tint = tint.lerp(s.color, 0.45)
		if s.time <= 0.0:
			statuses.erase(id)
	speed_multiplier = 1.0 - slow
	sprite.self_modulate = tint


func _update_flash(delta: float) -> void:
	if dead:
		modulate = Color(0.55, 0.55, 0.55, 1.0)
	elif _invulnerable > 0.0:
		_invulnerable -= delta
		modulate.a = 0.35 if int(_invulnerable * 20.0) % 2 == 0 else 1.0
	else:
		modulate.a = 1.0


# --- Drawing -----------------------------------------------------------------

func _animate_sprite(delta: float) -> void:
	# Front-facing paper cutout: mirror toward horizontal travel, waddle while moving.
	if absf(velocity.x) > 10.0:
		sprite.flip_h = velocity.x < 0.0
	var speed_ratio := clampf(velocity.length() / maxf(max_speed, 1.0), 0.0, 1.0)
	_waddle_time += delta * waddle_speed * speed_ratio
	sprite.rotation = sin(_waddle_time) * waddle_angle * speed_ratio
	if dead:
		sprite.rotation = PI * 0.5


func _draw() -> void:
	# Ground shadow; the sprite child is drawn on top of it.
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(Vector2(cos(a) * shadow_size.x, sin(a) * shadow_size.y))
	draw_colored_polygon(pts, Color(0, 0, 0, 0.35))
