class_name Progression
extends Node
## Experience, levels and upgrades. Collected XP fills the bar; reaching the
## level's cap levels up, pauses the game and offers upgrade choices
## (always including at least one hairball variation). See Upgrades.

signal xp_changed(xp: int, cap: int, level: int)
signal leveled_up(level: int)

@export var player: Player
@export var turret: Turret
@export var collector: Collector
@export var level_up_ui: LevelUpUI

@export_group("XP curve")
@export var base_cap := 5          ## XP needed for level 2
@export var cap_growth := 1.35     ## multiplier per level...
@export var cap_flat := 2          ## ...plus this much per level
@export var choices_per_level := 3

var level := 1
var xp := 0
var xp_cap := 0
var kills := 0
var upgrade_levels := {}  ## id -> level taken
var _pending := 0


func _ready() -> void:
	add_to_group("progression")
	xp_cap = cap_for(level)
	if collector:
		collector.collected.connect(func(p: Node2D): add_xp(p.value))
	if level_up_ui:
		level_up_ui.chosen.connect(_on_chosen)


func _exit_tree() -> void:
	if get_tree():
		get_tree().paused = false


func cap_for(lvl: int) -> int:
	return int(round(base_cap * pow(cap_growth, lvl - 1))) + cap_flat * (lvl - 1)


func register_kill(_dog: Node) -> void:
	kills += 1


func add_xp(amount: int) -> void:
	xp += amount
	while xp >= xp_cap:
		xp -= xp_cap
		level += 1
		xp_cap = cap_for(level)
		_pending += 1
		leveled_up.emit(level)
	xp_changed.emit(xp, xp_cap, level)
	if _pending > 0 and not get_tree().paused:
		_offer()


func _offer() -> void:
	var choices := Upgrades.roll(upgrade_levels, choices_per_level)
	if choices.is_empty() or level_up_ui == null:
		_pending = 0
		return
	get_tree().paused = true
	level_up_ui.show_choices(choices, upgrade_levels, level - _pending + 1)


func _on_chosen(id: StringName) -> void:
	var lvl: int = upgrade_levels.get(id, 0) + 1
	upgrade_levels[id] = lvl
	Upgrades.apply(id, lvl, turret, collector, player)
	_pending -= 1
	if _pending > 0:
		_offer()
	else:
		level_up_ui.close()
		get_tree().paused = false
