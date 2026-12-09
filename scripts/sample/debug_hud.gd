extends CanvasLayer
## On-screen readout for iterating on the sample. F1 toggles the debug text,
## R restarts the scene at any time.

@export var player: Player
@export var turret: Turret
@export var collector: Collector
@export var progression: Progression
@export var spawner: Node2D

@onready var _label: Label = $Label
@onready var _health_bar: ProgressBar = $HealthBar
@onready var _xp_bar: ProgressBar = $XpBar
@onready var _level_label: Label = $LevelLabel
@onready var _death_label: Label = $DeathLabel


func _ready() -> void:
	_death_label.visible = false
	if player:
		player.died.connect(func(): _death_label.visible = true)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_F1:
			_label.visible = not _label.visible
		KEY_R:
			get_tree().paused = false
			get_tree().reload_current_scene()


func _process(_delta: float) -> void:
	if player == null:
		return
	_health_bar.max_value = player.max_health
	_health_bar.value = player.health
	if progression:
		_xp_bar.max_value = progression.xp_cap
		_xp_bar.value = progression.xp
		_level_label.text = "Lv %d   %d / %d xp" % [progression.level, progression.xp, progression.xp_cap]
	if not _label.visible:
		return
	var lines := PackedStringArray([
		"Move: WASD / Arrows / Left stick / D-pad   F1 hide   R restart",
		"health %d / %d    kills %d" % [player.health, player.max_health, progression.kills if progression else 0],
		"speed  %.0f / %.0f" % [player.velocity.length(), player.max_speed],
	])
	if spawner:
		lines.append("time %s   dogs %d / %d   spawn every %.2fs" % [_time(spawner.elapsed),
			get_tree().get_nodes_in_group("bad_dog").size(), spawner.current_max_alive, spawner.current_interval])
	var counts := {}
	for d in get_tree().get_nodes_in_group("bad_dog"):
		var n: String = d.variant.display_name if d.variant else "Bad Dog"
		counts[n] = counts.get(n, 0) + 1
	if not counts.is_empty():
		var parts := PackedStringArray()
		for n in counts:
			parts.append("%s %d" % [n, counts[n]])
		lines.append("  " + ", ".join(parts) + "    [F2] spawn one of each")
	if turret:
		lines.append("")
		lines.append("Turret %s [T]   range %.0f [1/2]   rate %.2f/s [3/4]" % ["ON" if turret.enabled else "OFF", turret.fire_range, turret.fire_rate])
	if collector:
		lines.append("Magnet range %.0f [5/6]" % collector.magnet_range)
	if progression and not progression.upgrade_levels.is_empty():
		var ups := PackedStringArray()
		for id in progression.upgrade_levels:
			ups.append("%s %d" % [Upgrades.INFO[id].name, progression.upgrade_levels[id]])
		lines.append("Upgrades: " + ", ".join(ups))
	_label.text = "\n".join(lines)


func _time(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]
