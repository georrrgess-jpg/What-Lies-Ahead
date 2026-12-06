class_name ThrowableCatalog
extends RefCounted
## Every throwable (data/throwables/*.tres), found by folder scan the way
## GameData finds weapons, sorted by sort_order; and the one in the loadout,
## saved in Profile.section("loadout") under "throwable" next to the weapon
## slots (older saves have none: they get STARTER). A saved throwable that is
## locked or gone gives way to the starter, so a save can never break a run.

const DIR := "res://data/throwables"
const KEY := "throwable"
## What every profile carries until it picks another.
const STARTER := &"cherry_bomb"

static var _all: Array[ThrowableData] = []
static var _by_id := {}


## Every throwable, in menu order.
static func all() -> Array[ThrowableData]:
	if _all.is_empty():
		for r in GameData.scan(DIR, false):
			if r is ThrowableData:
				_all.append(r)
				_by_id[r.id] = r
		_all.sort_custom(func(a, b): return a.sort_order < b.sort_order if a.sort_order != b.sort_order else String(a.id) < String(b.id))
	return _all


## The throwable `id` (null if there is none).
static func find(id: StringName) -> ThrowableData:
	all()
	return _by_id.get(id)


## The throwables the player may carry now.
static func available() -> Array[ThrowableData]:
	var out: Array[ThrowableData] = []
	for t in all():
		if GameData.is_weapon_unlocked(t):
			out.append(t)
	return out


## The throwable in the loadout (repaired to the starter, else the first one available).
static func equipped() -> ThrowableData:
	var t := find(StringName(str(Profile.section(Loadout.SECTION).get(KEY, ""))))
	if t != null and GameData.is_weapon_unlocked(t):
		return t
	var starter := find(STARTER)
	if starter != null and GameData.is_weapon_unlocked(starter):
		return starter
	var options := available()
	return options[0] if not options.is_empty() else null


## True when `w` is the throwable in the loadout.
static func is_equipped(w: WeaponData) -> bool:
	var t := equipped()
	return t != null and w != null and t.id == w.id


## Puts throwable `id` in the loadout and saves; false if it is locked or unknown.
static func equip(id: StringName) -> bool:
	var t := find(id)
	if t == null or not GameData.is_weapon_unlocked(t):
		return false
	Profile.section(Loadout.SECTION)[KEY] = String(id)
	Profile.save_profile()
	return true


## True when `w` is in the loadout: a throwable in the throwable slot, a weapon in its slot (the Arsenal's tags).
static func in_loadout(w: WeaponData) -> bool:
	if w is ThrowableData:
		return is_equipped(w)
	return w != null and Loadout.slot_of(w.id) >= 0


## Every throwable as a weapon list (the Arsenal's dock).
static func as_weapons() -> Array[WeaponData]:
	var out: Array[WeaponData] = []
	out.assign(all())
	return out
