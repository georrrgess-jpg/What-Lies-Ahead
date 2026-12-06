class_name Difficulty
extends RefCounted
## The difficulty the player picked on the Play page: how hard the zombies hit,
## how tough and how many they are, how often they use their special attacks,
## how far the pacing director may push or ease a wave, and how much a run
## pays. Saved in the settings. The table below is the single source of truth
## (docs/ROUNDS.md explains the choices).

const IDS: Array[StringName] = [&"casual", &"standard", &"hard", &"last_ride"]
const DEFAULT: StringName = &"standard"

const LABELS := {&"casual": "CASUAL", &"standard": "STANDARD", &"hard": "HARD", &"last_ride": "LAST RIDE"}
const DESCRIPTIONS := {
	&"casual": "Zombies hit softer and go down faster. Pays a little less.",
	&"standard": "The intended challenge.",
	&"hard": "Tougher, meaner hordes. Pays more.",
	&"last_ride": "The final ride: brutal hordes, no healing, no checkpoints, no mercy. Pays 2.5x.",
}
const COLORS := {
	&"casual": Color(0.45, 0.95, 0.6),
	&"standard": Color(0.5, 0.95, 0.91),
	&"hard": Color(1.0, 0.36, 0.5),
	&"last_ride": Color(0.74, 0.42, 1.0),
}

## Last Ride opens at this player level (until then its tab is dimmed and
## picking it explains why).
const UNLOCK_LEVEL := {&"last_ride": 20}

## Rewards of a run continued from a checkpoint are multiplied by this.
const CONTINUE_REWARD_SCALE := 0.75

## One row per tier.
##   health / damage / speed   multiply every enemy's stats (boss_health: alphas only)
##   max_alive / interval      multiply each wave's crowd cap and spawn interval
##   specials                  multiplies the cooldown of special attacks (leaps, volleys, charges)
##   pace_min / pace_max       bounds of the pacing director's spawn-rate multiplier
##                             (below 1 = it may ease off, above 1 = it may press)
##   relief                    seconds of spawn pause the director may grant a player in trouble, per wave
##   wave_heal                 health restored at every wave clear
##   tickets                   multiplies ticket income
##   reward                    multiplies account XP and Sparks (not the score)
##   checkpoints               1 = a fallen run may continue from its checkpoint, 0 = it may not
const TABLE := {
	&"casual": {
		"health": 0.8, "boss_health": 0.7, "damage": 0.6, "speed": 0.95,
		"max_alive": 0.8, "interval": 1.2, "specials": 1.45,
		"pace_min": 0.55, "pace_max": 1.0, "relief": 6.0,
		"wave_heal": 20.0, "tickets": 1.25, "reward": 0.8, "checkpoints": 1.0,
	},
	&"standard": {
		"health": 1.08, "boss_health": 1.05, "damage": 1.1, "speed": 1.03,
		"max_alive": 1.06, "interval": 0.95, "specials": 0.92,
		"pace_min": 0.75, "pace_max": 1.4, "relief": 2.5,
		"wave_heal": 0.0, "tickets": 1.0, "reward": 1.0, "checkpoints": 1.0,
	},
	&"hard": {
		"health": 1.28, "boss_health": 1.12, "damage": 1.2, "speed": 1.08,
		"max_alive": 1.12, "interval": 0.9, "specials": 0.82,
		"pace_min": 0.9, "pace_max": 1.45, "relief": 0.0,
		"wave_heal": 0.0, "tickets": 1.0, "reward": 1.4, "checkpoints": 1.0,
	},
	# Skill, not grind: every zombie is tougher, faster and hits harder, the
	# crowd is bigger and arrives sooner, specials come often, the pacing
	# director only ever presses and never grants relief, and a fallen run is
	# over. Two and a half times Standard's XP and Arcade Tokens.
	&"last_ride": {
		"health": 1.5, "boss_health": 1.25, "damage": 1.38, "speed": 1.12,
		"max_alive": 1.22, "interval": 0.85, "specials": 0.72,
		"pace_min": 0.95, "pace_max": 1.5, "relief": 0.0,
		"wave_heal": 0.0, "tickets": 1.0, "reward": 2.5, "checkpoints": 0.0,
	},
}

## Set by the run director for the run in progress: CONTINUE_REWARD_SCALE
## while a run continued from a checkpoint is being played, otherwise 1.
static var run_reward_scale := 1.0


## The saved choice (DEFAULT if unset, unknown or still locked).
static func current() -> StringName:
	var id := StringName(String(Profile.data["settings"].get("difficulty", DEFAULT)))
	return id if id in IDS and is_unlocked(id) else DEFAULT


## True when the player's level has opened tier `id`.
static func is_unlocked(id: StringName) -> bool:
	return Progression.level() >= int(UNLOCK_LEVEL.get(id, 0))


## Why a tier is still closed ("" when it is open).
static func lock_reason(id: StringName) -> String:
	return "" if is_unlocked(id) else "Reach player level %d to take the Last Ride." % int(UNLOCK_LEVEL[id])


static func set_current(id: StringName) -> void:
	if id in IDS and is_unlocked(id):
		Profile.data["settings"]["difficulty"] = String(id)
		Profile.save_profile()


static func label(id: StringName) -> String:
	return LABELS.get(id, String(id).to_upper())


static func description(id: StringName) -> String:
	return DESCRIPTIONS.get(id, "")


## Accent colour of a tier, for chips and banners.
static func color(id: StringName) -> Color:
	return COLORS.get(id, COLORS[DEFAULT])


## What a tier changes, as short lines for a menu ("Enemy damage -40%", ...).
static func effects(id: StringName) -> PackedStringArray:
	var row: Dictionary = TABLE.get(id, TABLE[DEFAULT])
	var out := PackedStringArray()
	for item in [["damage", "Enemy damage"], ["health", "Enemy health"], ["max_alive", "Horde size"], ["reward", "XP & Tokens"]]:
		var percent := int(round((float(row[item[0]]) - 1.0) * 100.0))
		if percent != 0:
			out.append("%s %+d%%" % [item[1], percent])
	if float(row["wave_heal"]) > 0.0:
		out.append("+%d health every wave" % int(row["wave_heal"]))
	if float(row["checkpoints"]) <= 0.0:
		out.append("No checkpoints")
	return out


## Endless overrides per tier: a run that never ends compounds every
## multiplier, so these rows are set on their own. Raised in update 27 at
## every tier (Casual included): tougher, harder-hitting and bigger crowds,
## specials more often and less relief than the rows above give a level.
const ENDLESS_TABLE := {
	&"casual": {
		"health": 0.9, "boss_health": 0.8, "damage": 0.72, "speed": 0.98,
		"max_alive": 0.9, "interval": 1.1, "specials": 1.3,
		"pace_max": 1.1, "relief": 4.0, "wave_heal": 12.0,
	},
	&"standard": {
		"health": 1.2, "boss_health": 1.15, "damage": 1.22, "speed": 1.05,
		"max_alive": 1.14, "interval": 0.9, "specials": 0.85,
		"pace_min": 0.8, "pace_max": 1.45, "relief": 1.5,
	},
	&"hard": {
		"health": 1.36, "boss_health": 1.25, "damage": 1.32, "speed": 1.1,
		"max_alive": 1.2, "interval": 0.86, "specials": 0.76,
		"pace_max": 1.48, "relief": 0.5,
	},
	&"last_ride": {
		"health": 1.68, "boss_health": 1.4, "damage": 1.7, "speed": 1.15,
		"max_alive": 1.3, "interval": 0.8, "specials": 0.66,
		"pace_min": 1.0, "pace_max": 1.6,
	},
}

## Worlds 5-15 (update 27): on top of the tier, every tier, a level's
## multipliers. They climb world by world so the last of the classic worlds
## leads into the Nightmare Midway (16-20), whose waves are already built
## hard. health, boss_health, damage, speed and max_alive multiply the tier's
## value; interval and specials (below 1 = sooner, more often) too.
const LEVEL_TABLE := {
	&"summit_lodge":  {"health": 1.10, "boss_health": 1.08, "damage": 1.08, "speed": 1.02, "max_alive": 1.06, "interval": 0.96, "specials": 0.95},
	&"midnight_mall": {"health": 1.12, "boss_health": 1.09, "damage": 1.09, "speed": 1.02, "max_alive": 1.07, "interval": 0.95, "specials": 0.94},
	&"lost_temple":   {"health": 1.13, "boss_health": 1.10, "damage": 1.10, "speed": 1.02, "max_alive": 1.08, "interval": 0.95, "specials": 0.94},
	&"candy_works":   {"health": 1.15, "boss_health": 1.11, "damage": 1.11, "speed": 1.03, "max_alive": 1.08, "interval": 0.94, "specials": 0.93},
	&"lava_lagoon":   {"health": 1.16, "boss_health": 1.12, "damage": 1.12, "speed": 1.03, "max_alive": 1.09, "interval": 0.94, "specials": 0.92},
	&"sky_harbor":    {"health": 1.18, "boss_health": 1.13, "damage": 1.13, "speed": 1.03, "max_alive": 1.10, "interval": 0.93, "specials": 0.92},
	&"ghost_train":   {"health": 1.19, "boss_health": 1.14, "damage": 1.14, "speed": 1.04, "max_alive": 1.11, "interval": 0.93, "specials": 0.91},
	&"boomtown":      {"health": 1.21, "boss_health": 1.15, "damage": 1.15, "speed": 1.04, "max_alive": 1.12, "interval": 0.92, "specials": 0.90},
	&"skull_harbor":  {"health": 1.22, "boss_health": 1.16, "damage": 1.16, "speed": 1.04, "max_alive": 1.12, "interval": 0.92, "specials": 0.90},
	&"royal_faire":   {"health": 1.24, "boss_health": 1.17, "damage": 1.17, "speed": 1.05, "max_alive": 1.13, "interval": 0.91, "specials": 0.89},
	&"toy_shop":      {"health": 1.25, "boss_health": 1.18, "damage": 1.18, "speed": 1.05, "max_alive": 1.14, "interval": 0.90, "specials": 0.88},
}


## One value of the current tier's row (see TABLE), with the Endless
## override when an endless level is being played and the level's own
## multiplier (LEVEL_TABLE) when it has one.
static func value(key: String) -> float:
	var tier := current()
	var level := Game.level
	if level and level.is_endless() and ENDLESS_TABLE[tier].has(key):
		return float(ENDLESS_TABLE[tier][key])
	var v := float(TABLE[tier][key])
	if level and LEVEL_TABLE.has(level.id):
		v *= float(LEVEL_TABLE[level.id].get(key, 1.0))
	return v


## Multiplies enemy health.
static func enemy_health_scale() -> float:
	return value("health")


## Multiplies the health of a finale alpha (on top of nothing else).
static func boss_health_scale() -> float:
	return value("boss_health")


## Multiplies the damage enemies deal.
static func enemy_damage_scale() -> float:
	return value("damage")


## Multiplies enemy move speed.
static func enemy_speed_scale() -> float:
	return value("speed")


## Multiplies the cooldown of enemy special attacks (above 1 = rarer).
static func special_cooldown_scale() -> float:
	return value("specials")


## Multiplies score, account XP and Sparks earned in a run (the tier's pay,
## less the continue penalty while a checkpoint run is being played).
static func reward_scale() -> float:
	return value("reward") * run_reward_scale
