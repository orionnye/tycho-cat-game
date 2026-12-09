@tool
class_name DogVariant
extends Resource
## One kind of bad dog: its look, stats, hazards and ability. Every behaviour
## here has a matching visual indicator, drawn by BadDog:
##   trail      -> patches left on the ground (HazardSpec look)
##   aura       -> field drawn around the dog (HazardSpec look)
##   glow       -> pulsing ground glow (e.g. lava dogs)
##   streaks    -> speed lines behind fast dogs
##   CHARGE     -> shakes + red telegraph line before dashing
##   SPLIT      -> mini copies orbit it = what pops out on death
##   armored    -> plated outline ring + HP pips (high HP, knockback resistant)
## Make a new .tres from this script to add a dog, then list it on the spawner.

enum Ability { NONE, CHARGE, SPLIT }

@export var id := &"basic"
@export var display_name := "Bad Dog"
@export var tint := Color.WHITE
@export var scale := 1.0

@export_group("Stats")
@export var speed_mult := 1.0
@export var accel_mult := 1.0
@export var health_mult := 1.0
@export var damage := 1
@export var xp_value := 1
@export_range(0.0, 1.0) var knockback_resist := 0.0
@export var immunities: Array[StringName] = []   ## status ids ignored, e.g. fire

@export_group("Hazards")
@export var trail: HazardSpec
@export var aura: HazardSpec

@export_group("Ability")
@export var ability := Ability.NONE
@export var charge_range := 260.0
@export var charge_windup := 0.65
@export var charge_speed_mult := 3.2
@export var charge_time := 0.45
@export var charge_cooldown := 2.0
@export var split_variant: DogVariant
@export var split_count := 3

@export_group("Indicators")
@export var glow_color := Color(0, 0, 0, 0)  ## alpha 0 = no glow
@export var streaks := false
@export var armored := false

@export_group("Spawning")
@export var spawn_weight := 1.0             ## 0 = never spawned directly
@export var unlock_time := 0.0              ## seconds survived before it can spawn
