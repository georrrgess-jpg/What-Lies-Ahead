class_name KillTally
extends RefCounted
## The kill tally of Legendary and Mythic cosmetics (the Rarity Code: they
## remember your kills). Every kill counts once for each Legendary or Mythic
## item the player wore for it: the weapon's finish, cell, decal, charm and
## sight, and the gloves, operator, kill effect, tracer, banner and title.
##
## Saved in Profile.section("tallies"): { item id: kills } (JSON numbers;
## a save from before the tally simply starts at 0). Counted from
## Events.enemy_killed (connected by the Cosmetics autoload); the profile is
## saved with the run.

const SECTION := "tallies"
## The slots worn for every kill, whatever the weapon.
const GLOBAL_SLOTS := [&"gloves", &"avatar", &"kill_effect", &"tracer", &"banner", &"title"]
const WEAPON_KEYS := ["finish", "cell", "decal", "charm", "sight"]


## Kills made wearing `it` (0 for an item that keeps no tally).
static func kills(it: CosmeticItem) -> int:
	if it == null:
		return 0
	return int(Profile.section(SECTION).get(String(it.id), 0))


## Counts a kill with `weapon_id` for every tallied item worn for it.
static func on_kill(_enemy: Node, weapon_id: StringName, _headshot: bool, _points: int) -> void:
	var tally := Profile.section(SECTION)
	for it in worn_for(weapon_id):
		var key := String(it.id)
		tally[key] = int(tally.get(key, 0)) + 1


## The Legendary and Mythic items worn for a kill with `weapon_id`, each once.
static func worn_for(weapon_id: StringName) -> Array[CosmeticItem]:
	var out: Array[CosmeticItem] = []
	var loadout := Cosmetics.weapon_loadout(weapon_id)
	var worn: Array = []
	for key in WEAPON_KEYS:
		worn.append(loadout.get(key))
	for slot in GLOBAL_SLOTS:
		worn.append(Cosmetics.equipped_or_default(slot))
	for it in worn:
		if it is CosmeticItem and RarityCode.keeps_tally(it) and not out.has(it):
			out.append(it)
	return out
