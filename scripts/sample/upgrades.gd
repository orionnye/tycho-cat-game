class_name Upgrades
extends RefCounted
## Data + rules for level-up choices. "Variations" change how hairballs behave
## (elements and behaviours); "stats" tune numbers. Every number that defines an
## upgrade's strength per level lives in this file, so balance changes happen here.

const VARIATION_KINDS := ["element", "behavior", "modifier"]

const INFO := {
	# Elements: damage/slow over time on hit.
	&"fire":        {"name": "Fire Hairball",   "kind": "element",  "max": 5, "color": Color(1.0, 0.45, 0.1)},
	&"poison":      {"name": "Poison Hairball", "kind": "element",  "max": 5, "color": Color(0.45, 0.9, 0.2)},
	&"frost":       {"name": "Frost Hairball",  "kind": "element",  "max": 5, "color": Color(0.5, 0.8, 1.0)},
	# Behaviours: change the hairball's flight / impact.
	&"blackhole":   {"name": "Black Hole",      "kind": "behavior", "max": 5, "color": Color(0.55, 0.3, 0.9)},
	&"litter_kick": {"name": "Litter Kick",     "kind": "behavior", "max": 5, "color": Color(0.75, 0.7, 0.6)},
	&"bap":         {"name": "Bap",             "kind": "behavior", "max": 5, "color": Color(1.0, 0.85, 0.3)},
	&"boomerang":   {"name": "Boomerang",       "kind": "behavior", "max": 3, "color": Color(0.95, 0.6, 0.8)},
	&"sine_wave":   {"name": "Sine Wave",       "kind": "behavior", "max": 3, "color": Color(0.4, 1.0, 0.9)},
	# Modifiers: scale every hairball along one axis.
	&"persistence": {"name": "Persistence",     "kind": "modifier", "max": 5, "color": Color(0.9, 0.9, 0.5)},
	&"angling":     {"name": "Angling",         "kind": "modifier", "max": 4, "color": Color(0.9, 0.9, 0.5)},
	&"depth":       {"name": "Depth",           "kind": "modifier", "max": 5, "color": Color(0.9, 0.9, 0.5)},
	&"breadth":     {"name": "Breadth",         "kind": "modifier", "max": 4, "color": Color(0.9, 0.9, 0.5)},
	# Stats
	&"rapid":       {"name": "Rapid Spit",      "kind": "stat",     "max": 6, "color": Color.WHITE},
	&"reach":       {"name": "Long Spit",       "kind": "stat",     "max": 5, "color": Color.WHITE},
	&"magnet":      {"name": "Catnip Magnet",   "kind": "stat",     "max": 5, "color": Color.WHITE},
	&"nine_lives":  {"name": "Nine Lives",      "kind": "stat",     "max": 3, "color": Color.WHITE},
}


# --- Per-level numbers ----------------------------------------------------------

## Status applied to a target on hit (see Player.apply_status).
static func status(id: StringName, lvl: int) -> Dictionary:
	match id:
		&"fire":
			return {"time": 0.75 + 0.75 * lvl, "damage": 1, "tick_interval": 0.75, "slow": 0.0, "color": INFO[id].color}
		&"poison":
			return {"time": 2.0 + 1.0 * lvl, "damage": 1, "tick_interval": 1.0, "slow": minf(0.2 + 0.05 * lvl, 0.5), "color": INFO[id].color}
		&"frost":
			return {"time": 1.5 + 0.5 * lvl, "damage": 0, "tick_interval": 1.0, "slow": minf(0.35 + 0.1 * lvl, 0.8), "color": INFO[id].color}
		&"bap":  # stun
			return {"time": 0.3 + 0.15 * lvl, "damage": 0, "tick_interval": 1.0, "slow": 1.0, "color": INFO[id].color}
	return {}


static func blackhole_chance(lvl: int) -> float:   return minf(0.2 + 0.15 * lvl, 0.8)
static func blackhole_duration(lvl: int) -> float: return 1.5 + 0.5 * lvl
static func blackhole_radius(lvl: int) -> float:   return 80.0 + 20.0 * lvl
static func litter_count(lvl: int) -> int:         return 2 + lvl
static func bap_knockback(lvl: int) -> float:      return 250.0 + 100.0 * lvl
static func boomerang_return_speed(lvl: int) -> float: return 1.0 + 0.2 * lvl
static func sine_amplitude(lvl: int) -> float:     return 14.0 + 10.0 * lvl
static func persistence_mult(lvl: int) -> float:   return 1.0 + 0.25 * lvl  ## effect durations
static func persistence_range(lvl: int) -> float:  return 1.0 + 0.15 * lvl  ## flight distance
static func angling_extra(lvl: int) -> int:        return lvl               ## extra hairballs per shot
static func angling_step_deg(_lvl: int) -> float:  return 11.0              ## fan spacing
static func depth_pierce(lvl: int) -> int:         return lvl               ## extra dogs passed through
static func breadth_scale(lvl: int) -> float:      return 1.0 + 0.3 * lvl   ## size / hitbox / AoE


static func describe(id: StringName, lvl: int) -> String:
	match id:
		&"fire":        return "Burns for %.1fs (1 dmg / 0.75s)" % status(id, lvl).time
		&"poison":      return "Poisons for %.0fs (1 dmg/s), slows %d%%" % [status(id, lvl).time, status(id, lvl).slow * 100]
		&"frost":       return "Slows %d%% for %.1fs" % [status(id, lvl).slow * 100, status(id, lvl).time]
		&"blackhole":   return "%d%% of hairballs collapse into a %.1fs vortex" % [blackhole_chance(lvl) * 100, blackhole_duration(lvl)]
		&"litter_kick": return "Each shot also kicks %d litter pellets" % litter_count(lvl)
		&"bap":         return "Hits knock dogs back hard and stun %.2fs" % status(id, lvl).time
		&"boomerang":   return "Hairballs return to you, piercing dogs both ways"
		&"sine_wave":   return "Hairballs weave in a %.0fpx sine wave" % sine_amplitude(lvl)
		&"persistence": return "Effects last %d%% longer, hairballs fly %d%% further" % [(persistence_mult(lvl) - 1) * 100, (persistence_range(lvl) - 1) * 100]
		&"angling":     return "+%d hairballs fanned out per shot" % angling_extra(lvl)
		&"depth":       return "Hairballs pierce %d extra dogs" % depth_pierce(lvl)
		&"breadth":     return "Hairballs and vortexes %d%% bigger" % ((breadth_scale(lvl) - 1) * 100)
		&"rapid":       return "+0.6 shots per second"
		&"reach":       return "+50 turret range"
		&"magnet":      return "+50 pickup magnet range"
		&"nine_lives":  return "+1 max health and full heal"
	return ""


# --- Rolling and applying -------------------------------------------------------

## Pick `count` distinct upgrades not yet maxed, always including at least one
## variation (element/behaviour) while any remain.
static func roll(levels: Dictionary, count := 3) -> Array[StringName]:
	var variations: Array[StringName] = []
	var others: Array[StringName] = []
	for id in INFO:
		if levels.get(id, 0) >= INFO[id].max:
			continue
		if INFO[id].kind in VARIATION_KINDS:
			variations.append(id)
		else:
			others.append(id)
	variations.shuffle()
	var picks: Array[StringName] = []
	if not variations.is_empty():
		picks.append(variations.pop_back())
	var pool := variations + others
	pool.shuffle()
	while picks.size() < count and not pool.is_empty():
		picks.append(pool.pop_back())
	return picks


static func is_variation(id: StringName) -> bool:
	return INFO[id].kind in VARIATION_KINDS


static func apply(id: StringName, lvl: int, turret: Turret, collector: Collector, player: Player) -> void:
	if is_variation(id):
		turret.mods[id] = lvl
		return
	match id:
		&"rapid":
			turret.fire_rate += 0.6
		&"reach":
			turret.fire_range += 50.0
		&"magnet":
			collector.magnet_range += 50.0
		&"nine_lives":
			player.max_health += 1
			player.health = player.max_health
			player.health_changed.emit(player.health, player.max_health)
