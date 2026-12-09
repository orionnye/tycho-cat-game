@tool
class_name BadDog
extends Player
## A clone of the player whose "stick" points at the player instead of
## reading input. Its DogVariant decides look, stats, hazards and ability,
## and every special quality is drawn so you can read it at a glance.

enum Charge { CHASE, WINDUP, DASH, RECOVER }

@export_group("Bad Dog")
@export var variant: DogVariant
@export var damage := 1
@export var speed_variance := 0.2  ## ± fraction applied to max_speed per dog
@export var drop_scene: PackedScene  ## dropped on death (XP orb)
@export var xp_value := 1

var target: Player
var _t := 0.0
var _trail_accum := 0.0
var _last_pos := Vector2.ZERO
var _charge_state := Charge.CHASE
var _charge_timer := 0.0
var _charge_cd := 0.0
var _charge_dir := Vector2.RIGHT
var _base_sprite_scale := Vector2.ONE


func _on_ready() -> void:
	add_to_group("bad_dog")
	max_speed *= 1.0 + randf_range(-speed_variance, speed_variance)
	facing_angle = randf() * TAU
	_waddle_time = randf() * TAU  # so a pack doesn't waddle in lockstep
	_t = randf() * TAU
	_last_pos = position
	_apply_variant()
	died.connect(_on_died)


func _apply_variant() -> void:
	var v := variant
	if v == null:
		return
	max_speed *= v.speed_mult
	acceleration *= v.accel_mult
	max_health = maxi(1, int(round(max_health * v.health_mult)))
	health = max_health
	damage = v.damage
	xp_value = v.xp_value
	knockback_resist = v.knockback_resist
	immunities = v.immunities.duplicate()
	sprite.modulate = v.tint
	sprite.scale *= v.scale
	shadow_size *= v.scale
	var col: CollisionShape2D = $CollisionShape2D
	col.shape = col.shape.duplicate()
	col.shape.radius *= v.scale
	if v.aura:
		var aura := Hazard.new()
		aura.spec = v.aura
		aura.is_aura = true
		add_child(aura)
	_charge_cd = randf_range(0.5, v.charge_cooldown)
	_base_sprite_scale = sprite.scale


func _on_died() -> void:
	# Stop counting as a target/threat immediately, then fade out and free.
	remove_from_group("bad_dog")
	get_tree().call_group("progression", "register_kill", self)
	if drop_scene:
		var drop := drop_scene.instantiate()
		drop.value = xp_value
		drop.position = position
		get_parent().add_child.call_deferred(drop)
	if variant and variant.ability == DogVariant.Ability.SPLIT and variant.split_variant:
		_split()
	for c in get_children():
		if c is Hazard:
			c.queue_free()
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	var tween := create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 0.6)
	tween.tween_callback(queue_free)


func _split() -> void:
	var scene := load(scene_file_path) as PackedScene
	for i in variant.split_count:
		var pup := scene.instantiate() as BadDog
		pup.variant = variant.split_variant
		pup.drop_scene = drop_scene
		var dir := Vector2.from_angle(TAU * i / variant.split_count + randf_range(-0.3, 0.3))
		pup.position = position + dir * 14.0
		pup.velocity = dir * 260.0
		get_parent().add_child.call_deferred(pup)


# --- Movement / abilities -----------------------------------------------------

func _pre_move(delta: float) -> void:
	_t += delta
	if dead:
		return
	if variant and variant.ability == DogVariant.Ability.CHARGE:
		_update_charge(delta)
	queue_redraw()


func _update_charge(delta: float) -> void:
	_charge_timer -= delta
	_charge_cd -= delta
	sprite.position = Vector2.ZERO
	match _charge_state:
		Charge.CHASE:
			move_speed_scale = 1.0
			if _charge_cd <= 0.0 and _has_target() \
					and global_position.distance_to(target.global_position) <= variant.charge_range:
				_charge_state = Charge.WINDUP
				_charge_timer = variant.charge_windup
		Charge.WINDUP:
			# Aim locks in at the end of the windup; shake while charging up.
			_charge_dir = global_position.direction_to(target.global_position) if _has_target() else _charge_dir
			sprite.position = Vector2(sin(_t * 70.0) * 2.5, 0)
			if _charge_timer <= 0.0:
				_charge_state = Charge.DASH
				_charge_timer = variant.charge_time
				move_speed_scale = variant.charge_speed_mult
				velocity = _charge_dir * max_speed * move_speed_scale
		Charge.DASH:
			if _charge_timer <= 0.0:
				_charge_state = Charge.RECOVER
				_charge_timer = 0.5
				move_speed_scale = 0.3
		Charge.RECOVER:
			if _charge_timer <= 0.0:
				_charge_state = Charge.CHASE
				_charge_cd = variant.charge_cooldown
				move_speed_scale = 1.0


func _has_target() -> bool:
	return is_instance_valid(target) and not target.dead


func _get_move_input() -> Vector2:
	if not is_instance_valid(target):
		target = get_tree().get_first_node_in_group("player") as Player
	if target == null or target.dead:
		return Vector2.ZERO
	match _charge_state:
		Charge.WINDUP:
			return Vector2.ZERO
		Charge.DASH:
			return _charge_dir
	return global_position.direction_to(target.global_position)


func _after_move() -> void:
	var hit_wall := false
	for i in get_slide_collision_count():
		var other := get_slide_collision(i).get_collider()
		if other == target:
			target.take_hit(damage * (2 if _charge_state == Charge.DASH else 1), global_position)
		elif other is StaticBody2D:
			hit_wall = true
	if hit_wall and _charge_state == Charge.DASH:
		_charge_timer = 0.0  # slam into a wall ends the dash
	_drop_trail()


func _drop_trail() -> void:
	if variant == null or variant.trail == null or dead:
		return
	_trail_accum += position.distance_to(_last_pos)
	_last_pos = position
	if _trail_accum < variant.trail.drop_spacing:
		return
	_trail_accum = 0.0
	var patch := Hazard.new()
	patch.spec = variant.trail
	patch.position = position
	get_parent().add_child(patch)


# --- Indicators -----------------------------------------------------------------

func _draw() -> void:
	if variant == null or dead:
		super._draw()
		return
	var v := variant
	var s := v.scale
	# Glow under the dog (lava): pulsing, with embers rising off it.
	if v.glow_color.a > 0.0:
		var pulse := 0.8 + 0.2 * sin(_t * 6.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, 34.0 * s * pulse, Color(v.glow_color, v.glow_color.a * 0.35))
		draw_circle(Vector2.ZERO, 22.0 * s * pulse, Color(v.glow_color, v.glow_color.a * 0.5))
		draw_set_transform(Vector2.ZERO)
		for i in 4:
			var phase := fmod(_t * 0.9 + i * 0.25, 1.0)
			var x := sin(i * 2.3 + _t) * 14.0 * s
			draw_circle(Vector2(x, -phase * 70.0 * s), 2.5 * (1.0 - phase), Color(1.0, 0.75, 0.2, 1.0 - phase))
	# Armor ring (tank).
	if v.armored:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
		draw_arc(Vector2.ZERO, 30.0 * s, 0.0, TAU, 40, Color(0.75, 0.8, 0.9, 0.8), 5.0, true)
		for i in 8:
			var a := i * TAU / 8.0
			draw_circle(Vector2.from_angle(a) * 30.0 * s, 4.0, Color(0.85, 0.9, 1.0))
		draw_set_transform(Vector2.ZERO)
	super._draw()  # shadow
	# Charge telegraph: a red lane showing exactly where the dash will go.
	if _charge_state == Charge.WINDUP:
		var k := 1.0 - _charge_timer / v.charge_windup
		var length := max_speed * v.charge_speed_mult * v.charge_time
		var w := 26.0 * s
		var pts := PackedVector2Array([
			_charge_dir.orthogonal() * w * 0.5, _charge_dir.orthogonal() * -w * 0.5,
			_charge_dir * length - _charge_dir.orthogonal() * w * 0.5, _charge_dir * length + _charge_dir.orthogonal() * w * 0.5])
		draw_colored_polygon(pts, Color(1, 0.15, 0.1, 0.12 + 0.25 * k))
		draw_line(Vector2.ZERO, _charge_dir * length * k, Color(1, 0.2, 0.1, 0.9), 3.0, true)
	# Speed streaks (runner) trailing opposite to motion, at body height.
	if v.streaks and velocity.length() > 40.0:
		var back := -velocity.normalized()
		for i in 3:
			var off := back.orthogonal() * (i - 1) * 10.0 * s + Vector2(0, -28.0 * s)
			var l := 16.0 + 10.0 * sin(_t * 20.0 + i)
			draw_line(off + back * 18.0 * s, off + back * (18.0 * s + l), Color(1, 0.95, 0.5, 0.7), 2.0, true)
	# Split preview: the mini dogs that will pop out orbit the splitter.
	if v.ability == DogVariant.Ability.SPLIT and v.split_variant:
		var tex := sprite.texture
		var mini_scale := _base_sprite_scale / v.scale * v.split_variant.scale
		var size := tex.get_size() * mini_scale
		for i in v.split_count:
			var a := _t * 2.2 + i * TAU / v.split_count
			var c := Vector2(cos(a) * 34.0 * s, sin(a) * 12.0 * s - 6.0)
			draw_texture_rect(tex, Rect2(c - Vector2(size.x * 0.5, size.y * 0.95), size), false, Color(v.split_variant.tint, 0.85))
	# HP pips for tough dogs once hurt.
	if max_health >= 4 and health < max_health:
		var top := -sprite.texture.get_height() * _base_sprite_scale.y - 8.0
		var bw := 36.0 * s
		draw_rect(Rect2(-bw * 0.5, top, bw, 5), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-bw * 0.5, top, bw * health / max_health, 5), Color(0.9, 0.25, 0.25))
