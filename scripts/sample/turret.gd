@tool
class_name Turret
extends Node2D
## Auto-aiming hairball spitter. Attach as a child of any body: it targets the
## nearest node in `target_group` within `fire_range` and fires `fire_rate`
## shots per second. Range and rate can also be tuned live with input actions.
## `mods` (id -> level, see Upgrades) changes what the hairballs do.

signal fired(hairball: Node2D)

@export var enabled := true:
	set(v):
		enabled = v
		queue_redraw()
@export_range(50.0, 1500.0, 10.0) var fire_range := 380.0:
	set(v):
		fire_range = clampf(v, 50.0, 1500.0)
		queue_redraw()
@export_range(0.25, 20.0, 0.25) var fire_rate := 2.5:  ## shots per second
	set(v):
		fire_rate = clampf(v, 0.25, 20.0)

@export_group("Projectile")
@export var projectile_scene: PackedScene
@export var projectile_speed := 650.0
@export var damage := 1
@export var target_group := &"bad_dog"
@export var lead_targets := true       ## aim where a moving target will be
@export var litter_spread_deg := 50.0  ## cone width of Litter Kick pellets
@export var litter_range_ratio := 0.45 ## pellet range as a fraction of fire_range

@export_group("Live controls")
@export var live_controls := true      ## 1/2 range, 3/4 fire rate, T toggle
@export var range_step := 40.0
@export var rate_step := 0.5

@export_group("Debug")
@export var show_range := true:
	set(v):
		show_range = v
		queue_redraw()
@export var range_color := Color(1, 1, 1, 0.12):
	set(v):
		range_color = v
		queue_redraw()

var mods := {}  ## upgrade id -> level, e.g. {&"fire": 2, &"boomerang": 1}
var current_target: Node2D
var _cooldown := 0.0


func _ready() -> void:
	if not Engine.is_editor_hint():
		InputDefaults.ensure()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_cooldown -= delta
	current_target = null
	var shooter := get_parent()
	if enabled and shooter and not shooter.get("dead"):
		current_target = _find_target()
	if current_target == null or projectile_scene == null:
		_cooldown = maxf(_cooldown, 0.0)  # ready to fire as soon as a target appears
		return
	if _cooldown <= 0.0001:
		_fire_at(current_target)
		_cooldown += 1.0 / fire_rate  # keep the remainder so the rate stays exact


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not live_controls:
		return
	if event.is_action_pressed("turret_range_down"):
		fire_range -= range_step
	elif event.is_action_pressed("turret_range_up"):
		fire_range += range_step
	elif event.is_action_pressed("turret_rate_down"):
		fire_rate -= rate_step
	elif event.is_action_pressed("turret_rate_up"):
		fire_rate += rate_step
	elif event.is_action_pressed("turret_toggle"):
		enabled = not enabled


func _find_target() -> Node2D:
	var best: Node2D = null
	var best_d2 := fire_range * fire_range
	for node in get_tree().get_nodes_in_group(target_group):
		var d2 := global_position.distance_squared_to(node.global_position)
		if d2 <= best_d2:
			best = node
			best_d2 = d2
	return best


func _fire_at(target: Node2D) -> void:
	var aim := target.global_position
	if lead_targets and target is CharacterBody2D:
		var t := global_position.distance_to(aim) / projectile_speed
		aim += (target as CharacterBody2D).velocity * t
	var dir := global_position.direction_to(aim)

	var flight := fire_range * 1.25 * Upgrades.persistence_range(mods.get(&"persistence", 0))
	# Angling fans extra full hairballs around the aim line.
	var extra := Upgrades.angling_extra(mods.get(&"angling", 0))
	var step := deg_to_rad(Upgrades.angling_step_deg(mods.get(&"angling", 0)))
	for i in extra + 1:
		var a := (i - extra * 0.5) * step
		fired.emit(_spawn(dir.rotated(a), projectile_speed, flight, mods.duplicate(), false))

	if mods.has(&"litter_kick"):
		var n := Upgrades.litter_count(mods[&"litter_kick"])
		var spread := deg_to_rad(litter_spread_deg)
		for i in n:
			var a := -spread * 0.5 + spread * (i + 0.5) / n + randf_range(-0.08, 0.08)
			_spawn(dir.rotated(a), projectile_speed * randf_range(0.75, 0.95), fire_range * litter_range_ratio, {}, true)


func _spawn(dir: Vector2, speed: float, max_distance: float, ball_mods: Dictionary, pellet: bool) -> Hairball:
	var ball := projectile_scene.instantiate() as Hairball
	ball.direction = dir
	ball.speed = speed
	ball.damage = damage
	ball.target_group = target_group
	ball.max_distance = max_distance
	ball.shooter = self
	ball.mods = ball_mods
	ball.pellet = pellet
	# Spawn into the shooter's parent so hairballs don't move with the shooter.
	var world := get_parent().get_parent()
	ball.position = world.to_local(global_position + dir * 22.0)
	world.add_child(ball)
	return ball


func _draw() -> void:
	if show_range and enabled:
		draw_arc(Vector2.ZERO, fire_range, 0.0, TAU, 96, range_color, 2.0, true)
