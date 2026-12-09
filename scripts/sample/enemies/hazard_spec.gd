@tool
class_name HazardSpec
extends Resource
## What a trail patch or aura looks like and what it does to whoever stands in it.
## One spec drives both the visual (style + color) and the effect (status), so
## what players see always matches what happens. Make a new .tres to add a hazard.

enum Style { GOOP, LAVA, FROST, PLAIN }

@export var id := &"goop"                 ## status id applied to victims
@export var display_name := "Goop"
@export var style := Style.GOOP
@export var color := Color(0.45, 0.9, 0.3)
@export var radius := 24.0
@export var lifetime := 5.0               ## trail patches only; auras last while the dog lives
@export var drop_spacing := 26.0          ## trail: px travelled between patches
@export var affects_group := &"player"

@export_group("Status applied while inside")
@export var status_time := 0.5            ## lingers this long after stepping out
@export var status_damage := 0
@export var status_tick := 1.0
@export_range(0.0, 1.0) var status_slow := 0.0


func make_status() -> Dictionary:
	return {"time": status_time, "damage": status_damage, "tick_interval": status_tick,
		"slow": status_slow, "color": color}
