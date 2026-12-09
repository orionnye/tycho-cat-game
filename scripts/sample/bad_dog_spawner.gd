extends Node2D
## Spawns bad dogs at child Marker2D points that are far enough from the player.
## Difficulty ramps with survival time: spawns get faster, more dogs may be
## alive at once, and new dogs get tougher. Move/add Marker2D children to change spawns.

@export var dog_scene: PackedScene
@export var container: Node              ## where spawned dogs are added
@export var enabled := true
@export var min_player_distance := 450.0
@export var variants: Array[DogVariant] = []  ## picked by spawn_weight once unlock_time is reached
@export var debug_spawn_key := KEY_F2         ## spawns one of every variant around the player

@export_group("Ramp")
@export var start_interval := 3.0        ## seconds between spawns at t=0
@export var end_interval := 0.35         ## seconds between spawns once fully ramped
@export var ramp_duration := 240.0       ## seconds to go from start to end values
@export var ramp_curve := 1.6            ## >1 eases in (slow start, fast late game)
@export var start_max_alive := 8
@export var end_max_alive := 45
@export var health_bonus_per_minute := 1.0  ## extra dog HP per minute survived

var elapsed := 0.0
var current_interval := 0.0
var current_max_alive := 0
var _timer := 0.0


func _ready() -> void:
	_update_ramp()


func _physics_process(delta: float) -> void:
	if not enabled or dog_scene == null:
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or player.dead:
		return
	elapsed += delta
	_update_ramp()
	_timer -= delta
	if _timer > 0.0:
		return
	_timer += current_interval
	_try_spawn(player)


func ramp_t() -> float:
	return pow(clampf(elapsed / ramp_duration, 0.0, 1.0), ramp_curve)


func _update_ramp() -> void:
	var t := ramp_t()
	current_interval = lerpf(start_interval, end_interval, t)
	current_max_alive = int(round(lerpf(start_max_alive, end_max_alive, t)))


func _try_spawn(player: Player) -> void:
	if get_tree().get_nodes_in_group("bad_dog").size() >= current_max_alive:
		return
	var points: Array[Marker2D] = []
	for child in get_children():
		if child is Marker2D and child.global_position.distance_to(player.global_position) >= min_player_distance:
			points.append(child)
	if points.is_empty():
		return
	_spawn(pick_variant(), points.pick_random().global_position)


func _spawn(variant: DogVariant, at: Vector2) -> BadDog:
	var dog := dog_scene.instantiate() as BadDog
	dog.variant = variant
	dog.position = at
	dog.max_health += int(elapsed / 60.0 * health_bonus_per_minute)
	(container if container else get_parent()).add_child.call_deferred(dog)
	return dog


## Weighted random among variants unlocked at the current survival time.
func pick_variant() -> DogVariant:
	var total := 0.0
	for v in variants:
		if v.unlock_time <= elapsed:
			total += v.spawn_weight
	var roll := randf() * total
	for v in variants:
		if v.unlock_time <= elapsed and v.spawn_weight > 0.0:
			roll -= v.spawn_weight
			if roll <= 0.0:
				return v
	return null


func unlocked_variants() -> Array:
	return variants.filter(func(v): return v.unlock_time <= elapsed and v.spawn_weight > 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == debug_spawn_key:
		var player := get_tree().get_first_node_in_group("player") as Node2D
		if player == null:
			return
		var list := variants.filter(func(v): return v.spawn_weight > 0.0)
		for i in list.size():
			var at := player.global_position + Vector2.from_angle(TAU * i / list.size()) * 330.0
			_spawn(list[i], at)
