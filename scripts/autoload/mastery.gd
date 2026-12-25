extends Node
## Per-weapon lifetime mastery: XP, rank, kill counter and cosmetic rewards.
## Unlocks are derived from rank, never stored, so they cannot be granted twice.
## Every rank also pays Sparks (Wallet listens to `rank_up`).
##
## Every weapon shares one curve (data/progression/mastery_curve.tres): ten
## ranks grouped into tiers (Bronze, Silver, Gold, Diamond, Prismatic). New
## weapons need no mastery data. At startup the curve is copied into each
## WeaponData.rank_xp so code that asks the weapon directly (max_rank(),
## xp_ceiling()) agrees with this autoload.
##
## Ascension (docs/ASCENSION.md): a weapon at rank 10 can be ascended, up to
## max_stars() times. A star costs one lap of the curve (lap_length() XP) and
## nothing owned: lifetime XP never goes down and rank() stays 10, so every
## rank reward stays owned and `rank_up` never fires again. Only what is
## *shown* restarts: lap_rank() and lap_progress() count the XP past the laps
## the stars have used. Stars live in Profile.section("ascension"), which is
## only created by the first ASCEND press.

signal xp_changed(weapon_id: StringName)
signal rank_up(weapon: WeaponData, rank: int)
signal reward_unlocked(weapon: WeaponData, reward: CosmeticItem)
## A shown rank reached in play on a weapon that holds `stars` (its lifetime
## rank is already 10, so `rank_up` stays quiet). Pays the rank's Sparks.
signal lap_rank_up(weapon: WeaponData, rank: int, stars: int)
## The shown rank reached the top in play: the weapon can be ascended (or, at
## max_stars(), became an All-Time Great). `stars` is what it holds.
signal lap_mastered(weapon: WeaponData, stars: int)
## ASCEND was pressed: the weapon now holds `stars`. Wallet pays the star.
signal ascended(weapon: WeaponData, stars: int)

const CURVE_PATH := "res://data/progression/mastery_curve.tres"
## The profile section Ascension is saved in: { "stars": { id: n }, "log": [...] }.
const SECTION := "ascension"
## Entries kept in the section's log of presses (the newest last).
const LOG_MAX := 60
## What a weapon is called once it holds every star and mastered the lap after.
const ALL_TIME_GREAT := "All-Time Great"
## Star numbers as they are written ("STAR II"), by star.
const STAR_NUMBERS: PackedStringArray = ["", "I", "II", "III", "IV", "V"]

var curve: MasteryCurve
## What the last ascend() unlocked (the ceremony's reward cards).
var last_rewards: Array[CosmeticItem] = []


func _ready() -> void:
	curve = load(CURVE_PATH)
	for w in GameData.weapons():
		w.rank_xp = curve.rank_xp


func _entry(weapon_id: StringName) -> Dictionary:
	var m: Dictionary = Profile.data["mastery"]
	var key := String(weapon_id)
	if not m.has(key):
		m[key] = {"xp": 0, "kills": 0}
	return m[key]


func xp(weapon_id: StringName) -> int:
	return int(_entry(weapon_id)["xp"])


func kills(weapon_id: StringName) -> int:
	return int(_entry(weapon_id)["kills"])


## Lifetime kills across every weapon.
func total_kills() -> int:
	var total := 0
	for key in Profile.data["mastery"]:
		total += int(Profile.data["mastery"][key].get("kills", 0))
	return total


func max_rank() -> int:
	return curve.max_rank()


func rank(weapon_id: StringName) -> int:
	return curve.rank_for_xp(xp(weapon_id)) if GameData.weapon(weapon_id) else 0


## Progress through the current rank, 0-1 (1 at max rank).
func rank_progress(weapon_id: StringName) -> float:
	if GameData.weapon(weapon_id) == null:
		return 0.0
	var current := xp(weapon_id)
	var r := curve.rank_for_xp(current)
	var ceiling := curve.xp_ceiling(r)
	if ceiling < 0:
		return 1.0
	var floor_xp := curve.xp_floor(r)
	return clampf(float(current - floor_xp) / float(maxi(1, ceiling - floor_xp)), 0.0, 1.0)


## XP at which `rank` begins.
func rank_floor(rank_number: int) -> int:
	return curve.xp_floor(rank_number)


## XP needed for the rank after `rank_number`, or -1 at max rank.
func rank_ceiling(rank_number: int) -> int:
	return curve.xp_ceiling(rank_number)


## The tier a rank belongs to (null for rank 0).
func tier(rank_number: int) -> MasteryTier:
	return curve.tier_for_rank(rank_number)


## "RANK 4 · SILVER", "UNRANKED", "PRISMATIC · MASTERED".
func rank_label(rank_number: int) -> String:
	var t := tier(rank_number)
	if t == null:
		return "UNRANKED"
	if rank_number >= max_rank():
		return "%s · MASTERED" % t.display_name.to_upper()
	return "RANK %d · %s" % [rank_number, t.display_name.to_upper()]


## Mastery reward items made for this weapon (cosmetics gated on its rank).
func rewards(weapon_id: StringName) -> Array[CosmeticItem]:
	return _rank_items(weapon_id, false)


## Everything a weapon unlocks by rank: its own rewards plus the
## weapon-agnostic mastery camos (WEAPON_RANK with an empty target).
func rank_track(weapon_id: StringName) -> Array[CosmeticItem]:
	return _rank_items(weapon_id, true)


## Rewards that unlock exactly at `rank_number` on this weapon.
func rewards_at(weapon_id: StringName, rank_number: int) -> Array[CosmeticItem]:
	return rank_track(weapon_id).filter(func(it): return it.requirement.amount == rank_number)


func _rank_items(weapon_id: StringName, include_shared: bool) -> Array[CosmeticItem]:
	var out: Array[CosmeticItem] = []
	for it in GameData.cosmetics():
		var req := it.requirement
		# Items for sale are not rank rewards (their rank only opens them in the shop).
		if req == null or req.kind != Requirement.Kind.WEAPON_RANK or it.price > 0:
			continue
		if req.target == weapon_id or include_shared and req.target == &"" and it.fits_weapon(weapon_id):
			out.append(it)
	out.sort_custom(func(a, b): return a.requirement.amount < b.requirement.amount if a.requirement.amount != b.requirement.amount else a.sort_order < b.sort_order)
	return out


## Adds XP (and optionally kills) to a weapon. Changes are in memory until the
## run director commits the profile at a wave boundary, defeat or extraction.
## Returns the cosmetics this grant unlocked.
func grant(weapon_id: StringName, amount: int, kill_count := 0) -> Array[CosmeticItem]:
	var unlocked: Array[CosmeticItem] = []
	var w := GameData.weapon(weapon_id)
	if w == null or (amount <= 0 and kill_count <= 0):
		return unlocked
	var entry := _entry(weapon_id)
	var old_rank := curve.rank_for_xp(int(entry["xp"]))
	var held := stars(weapon_id)
	var used := held * lap_length()
	var old_lap := curve.rank_for_xp(int(entry["xp"]) - used)
	entry["xp"] = int(entry["xp"]) + maxi(0, amount)
	entry["kills"] = int(entry["kills"]) + maxi(0, kill_count)
	var new_rank := curve.rank_for_xp(int(entry["xp"]))
	var new_lap := curve.rank_for_xp(int(entry["xp"]) - used)
	xp_changed.emit(weapon_id)
	for r in range(old_rank + 1, new_rank + 1):
		rank_up.emit(w, r)
	# A lap after a star climbs on its own signal: the lifetime rank is 10 already.
	if held > 0:
		for r in range(old_lap + 1, new_lap + 1):
			lap_rank_up.emit(w, r, held)
	if new_lap >= max_rank() and old_lap < max_rank():
		lap_mastered.emit(w, held)
	# Rank rewards are reported as soon as the rank is reached; other unlocks
	# (total kills, ...) are account rewards, collected by Progression at wave
	# clears and the end of the run (or here, if a rank-up noticed them first).
	if new_rank <= old_rank:
		return unlocked
	for it in Cosmetics.check_new_unlocks():
		if _is_rank_reward_for(it, weapon_id):
			unlocked.append(it)
			reward_unlocked.emit(w, it)
		else:
			Progression.credit_account_reward(it)
	return unlocked


static func _is_rank_reward_for(it: CosmeticItem, weapon_id: StringName) -> bool:
	var req := it.requirement
	return req != null and req.kind == Requirement.Kind.WEAPON_RANK and (req.target == &"" or req.target == weapon_id)


# --- ascension ------------------------------------------------------------------

## The most stars a weapon can hold (5).
func max_stars() -> int:
	return curve.max_stars()


## Lifetime XP of one lap of the curve: what each star costs (28,000).
func lap_length() -> int:
	return curve.lap_length()


## Stars the weapon holds: the presses saved, never more than its lifetime XP
## pays for (so bad data cannot make a lap negative). Reading creates nothing.
func stars(weapon_id: StringName) -> int:
	var saved := _saved_stars()
	if saved.is_empty() or GameData.weapon(weapon_id) == null:
		return 0
	var lap := maxi(1, lap_length())
	return clampi(int(saved.get(String(weapon_id), 0)), 0, mini(max_stars(), xp(weapon_id) / lap))


## Stars across every weapon.
func total_stars() -> int:
	var total := 0
	if not _saved_stars().is_empty():
		for w in GameData.weapons():
			total += stars(w.id)
	return total


## The most stars any one weapon holds (leaving `except` out).
func best_stars(except: StringName = &"") -> int:
	var best := 0
	if not _saved_stars().is_empty():
		for w in GameData.weapons():
			if w.id != except:
				best = maxi(best, stars(w.id))
	return best


## XP into the current lap: lifetime XP less one lap per star.
func lap_xp(weapon_id: StringName) -> int:
	return xp(weapon_id) - stars(weapon_id) * lap_length()


## The rank every screen shows: the lap's rank. Equals rank() until the
## first star.
func lap_rank(weapon_id: StringName) -> int:
	return curve.rank_for_xp(lap_xp(weapon_id)) if GameData.weapon(weapon_id) else 0


## Progress through the shown rank, 0-1 (1 at the top of the lap).
func lap_progress(weapon_id: StringName) -> float:
	if GameData.weapon(weapon_id) == null:
		return 0.0
	var current := lap_xp(weapon_id)
	var r := curve.rank_for_xp(current)
	var ceiling := curve.xp_ceiling(r)
	if ceiling < 0:
		return 1.0
	var floor_xp := curve.xp_floor(r)
	return clampf(float(current - floor_xp) / float(maxi(1, ceiling - floor_xp)), 0.0, 1.0)


## The shown rank is at the top and a star is left to earn.
func can_ascend(weapon_id: StringName) -> bool:
	return stars(weapon_id) < max_stars() and lap_rank(weapon_id) >= max_rank()


## Weapons that can be ascended right now (the home tile's badge).
func ready_count() -> int:
	var n := 0
	for w in GameData.weapons():
		if can_ascend(w.id):
			n += 1
	return n


## Every star held and the lap after them mastered too: the stars turn prismatic.
func is_all_time_great(weapon_id: StringName) -> bool:
	return max_stars() > 0 and stars(weapon_id) >= max_stars() and lap_rank(weapon_id) >= max_rank()


## Star Power: the damage factor of `weapon_id` (1 + star_damage per star).
func damage_scale(weapon_id: StringName) -> float:
	return 1.0 + curve.star_damage * stars(weapon_id)


## Star Power as a whole percentage for the UI (4 for two stars at 2%).
func star_power_percent(star_count: int) -> int:
	return roundi(curve.star_damage * star_count * 100.0)


## Star `star` as its number in capital letters ("II"): the game's fonts have
## no numerals of their own. "" outside 1 to STAR_NUMBERS' end.
func star_number(star: int) -> String:
	return STAR_NUMBERS[star] if star > 0 and star < STAR_NUMBERS.size() else ""


## The billing of star `star`: "Opening Act" ... "Five-Star Act" ("" for 0).
func billing(star: int) -> String:
	return curve.star_name(star)


## Where the weapon stands, for plates and tiles: "Rank 4", "Mastered",
## "Crowd Favourite · Rank 4", "Crowd Favourite · Mastered", "All-Time Great".
func standing(weapon_id: StringName) -> String:
	var held := stars(weapon_id)
	var shown := lap_rank(weapon_id)
	var top := shown >= max_rank()
	var rank_text := "Mastered" if top else ("Rank %d" % shown if shown > 0 else "Unranked")
	if held <= 0:
		return rank_text
	if top and held >= max_stars():
		return ALL_TIME_GREAT
	return "%s · %s" % [billing(held), rank_text]


## The weapon's rank for a narrow plate: "Rank 4 · Silver", "Prismatic ·
## Mastered"; with stars "2 stars · Rank 4", "5 stars · Mastered",
## "All-Time Great".
func plate_note(weapon_id: StringName) -> String:
	var held := stars(weapon_id)
	if held <= 0:
		return rank_label(rank(weapon_id)).capitalize()
	if is_all_time_great(weapon_id):
		return ALL_TIME_GREAT
	var shown := lap_rank(weapon_id)
	var rank_text := "Mastered" if shown >= max_rank() else ("Rank %d" % shown if shown > 0 else "Unranked")
	return "%d star%s  ·  %s" % [held, "" if held == 1 else "s", rank_text]


## What star `star` of this weapon unlocks: the weapon's own star cosmetics,
## plus the account items that star opens (a billing title the first time any
## weapon reaches it, a total-stars reward the press lands on). Free items only.
func star_rewards(weapon_id: StringName, star: int) -> Array[CosmeticItem]:
	var out: Array[CosmeticItem] = []
	var total_then := total_stars() + star - stars(weapon_id)
	var first_to_reach := best_stars(weapon_id) < star
	for it in GameData.cosmetics():
		var req := it.requirement
		if req == null or it.price > 0:
			continue
		if req.kind == Requirement.Kind.TOTAL_ASCENSIONS:
			if req.amount == total_then:
				out.append(it)
		elif req.kind == Requirement.Kind.WEAPON_ASCENSION and req.amount == star:
			if req.target == weapon_id or (req.target == &"" and it.is_weapon_slot() and it.fits_weapon(weapon_id)):
				out.append(it)
			elif req.target == &"" and not it.is_weapon_slot() and first_to_reach:
				out.append(it)
	out.sort_custom(func(a, b): return a.sort_order < b.sort_order)
	return out


## The ASCEND press: adds a star if can_ascend(). Nothing is taken: lifetime
## XP, rank() and every reward stay; the shown rank restarts from the XP the
## weapon carried past the lap (those ranks pay nothing). Emits `ascended`
## (Wallet pays the star), collects the new cosmetics in `last_rewards` and
## saves the profile. Returns false, changing nothing, if it cannot ascend.
func ascend(weapon_id: StringName) -> bool:
	if not can_ascend(weapon_id):
		return false
	var w := GameData.weapon(weapon_id)
	var star := stars(weapon_id) + 1
	var sec := Profile.section(SECTION)
	if typeof(sec.get("stars")) != TYPE_DICTIONARY:
		sec["stars"] = {}
	sec["stars"][String(weapon_id)] = star
	var presses: Array = sec["log"] if typeof(sec.get("log")) == TYPE_ARRAY else []
	presses.append({"weapon": String(weapon_id), "star": star, "date": Time.get_date_string_from_system(), "kills": kills(weapon_id)})
	sec["log"] = presses.slice(maxi(0, presses.size() - LOG_MAX))
	ascended.emit(w, star)
	last_rewards.clear()
	for it in Cosmetics.check_new_unlocks():
		var req := it.requirement
		if req.kind == Requirement.Kind.WEAPON_ASCENSION or req.kind == Requirement.Kind.TOTAL_ASCENSIONS:
			last_rewards.append(it)
		else:
			Progression.credit_account_reward(it)
	xp_changed.emit(weapon_id)
	Profile.save_profile()
	return true


## Developer tools only (DevTools.set_stars, the bot's --ascension flag):
## writes a star count as saved, without the press: no Tokens, no log entry,
## no ceremony. stars() still clamps it to what the weapon's XP pays for.
func set_saved_stars(weapon_id: StringName, count: int) -> void:
	if GameData.weapon(weapon_id) == null or (count <= 0 and _saved_stars().is_empty()):
		return
	var sec := Profile.section(SECTION)
	if typeof(sec.get("stars")) != TYPE_DICTIONARY:
		sec["stars"] = {}
	if typeof(sec.get("log")) != TYPE_ARRAY:
		sec["log"] = []
	if count > 0:
		sec["stars"][String(weapon_id)] = mini(count, max_stars())
	else:
		sec["stars"].erase(String(weapon_id))
	xp_changed.emit(weapon_id)


## The saved star counts ({} when the player never ascended): never creates
## the section, so an old save stays exactly as it was.
func _saved_stars() -> Dictionary:
	var sec = Profile.data["sections"].get(SECTION)
	if typeof(sec) != TYPE_DICTIONARY or typeof(sec.get("stars")) != TYPE_DICTIONARY:
		return {}
	return sec["stars"]
