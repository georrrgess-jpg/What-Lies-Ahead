class_name CapRaise
extends RefCounted
## One-time carry-over for a save from before a rise of the level cap. The
## cap has risen twice: 40 to 50 (update 12) and 50 to 100 (update 30). Runs
## when the game data is loaded, once per profile:
##
##   1. XP is kept, and XP banked past the old cap counts in full: the curve
##      below the old cap never changes, so a save stays where it was or
##      moves up by the XP it kept earning at the cap. The Sparks of every
##      level above the cap the save last saw are paid now (source
##      "level_up"), once; the weapons and cosmetics of those levels unlock
##      through their own requirements.
##   2. A weapon that moved to a later level in a step stays with a save that
##      had it (granted "weapon:<id>", see GameData.is_weapon_unlocked).
##
## "level_cap" in the progression section is the cap the save was last
## carried over to. apply() reads it and writes it together with the
## payment, so a second apply() pays nothing; a new profile gets it on its
## first load without being paid or granted anything.
##
## What the carry-over to the present cap did is kept under RECORD in the
## progression section (the "cap_raise" record of update 12 stays as that
## update wrote it):
##   { "from": the cap the save came from, "level_before", "level",
##     "sparks": Sparks paid, "weapons": [ids the levels gained unlocked],
##     "items": [cosmetic ids those levels gave], "kept": [weapons kept],
##     "card": true until the LEVEL CAP 100 card (CapCard) has been shown }
## A pre-economy save is carried over by LegacyGrant, whose back pay covers
## every level the save holds: its record is { "sparks": 0, "card": true }.

## The cap before the first rise: a save without "level_cap" last saw this one.
const FIRST_CAP := 40
## Every rise in order: the cap it raised to, and the weapons that moved to a
## later level with it (id -> the level that used to give it).
const STEPS := [
	{"cap": 50, "moved": {&"teacup_twister": 12}},
	{"cap": 100, "moved": {}},
]
## Where the carry-over to the present cap is recorded.
const RECORD := "cap_raise_100"


## Carries the save over if it has not seen the present cap yet, and saves.
static func apply_if_pending() -> void:
	if last_cap() >= Progression.MAX_LEVEL:
		return
	apply()
	Profile.save_profile()


## The cap this save was last carried over to (0: never).
static func last_cap() -> int:
	return int(Profile.section("progression").get("level_cap", 0))


## What the carry-over to the present cap did ({} if there was nothing to carry).
static func record() -> Dictionary:
	var rec = Profile.section("progression").get(RECORD)
	return rec if rec is Dictionary else {}


## Carries the save over to the present cap and returns the record. Safe to
## call again: a save that has seen the cap is paid nothing more.
static func apply() -> Dictionary:
	var sec := Profile.section("progression")
	var seen := last_cap()
	if seen >= Progression.MAX_LEVEL:
		return record()
	sec["level_cap"] = Progression.MAX_LEVEL
	# A new profile holds no XP: it has nothing to carry and is told nothing.
	if Progression.xp() <= 0:
		return {}
	if Profile.section("economy").has("legacy_pending"):
		sec[RECORD] = {"sparks": 0, "card": true}
		return sec[RECORD]
	var from := seen if seen > 0 else FIRST_CAP
	var kept: Array[String] = []
	for step: Dictionary in STEPS:
		if int(step["cap"]) <= from:
			continue
		var moved: Dictionary = step["moved"]
		for id in moved:
			if Progression.xp() >= Progression.xp_for_level(int(moved[id])):
				Unlocks.grant(StringName("weapon:" + String(id)))
				kept.append(String(id))
	var level := Progression.level()
	var sparks := 0
	var weapons: Array[String] = []
	var items: Array[String] = []
	for l in range(from + 1, level + 1):
		sparks += Wallet.rules.level_sparks(l)
		for w in Progression.level_weapons(l):
			if not kept.has(String(w.id)):
				weapons.append(String(w.id))
		for it in Progression.level_rewards(l):
			items.append(String(it.id))
	Wallet.earn(sparks, &"level_up")
	var rec := {"from": from, "level_before": mini(level, from), "level": level, "sparks": sparks,
		"weapons": weapons, "items": items, "kept": kept, "card": true}
	sec[RECORD] = rec
	return rec


## True while a save that was carried over has not seen the LEVEL CAP 100 card.
static func wants_card() -> bool:
	return bool(record().get("card", false))


## The card was shown: it is never offered again. Saves.
static func mark_card_shown() -> void:
	var rec := record()
	if rec.is_empty():
		return
	rec["card"] = false
	Profile.save_profile()
