extends SceneTree
## Headless checks of the Ascension rules (docs/ASCENSION.md), driving the
## game's real Profile, Mastery, Cosmetics and Wallet autoloads. Prints one
## PASS / FAIL line per claim and "[ascension] DONE <n> checks, <m> failed":
##
##   godot --headless --path . --script res://tools/ascension_probe.gd -- --profile=<a copy of a fixture>
##
## Run it on copies of tools/fixtures/profiles/fresh.json and level40.json
## (old saves: no ascension section) and mastered.json (stars already held);
## `python3 tools/dev/check.py ascension` does all three.
##
##   old save   loads unchanged, reads as no stars and gains no section
##   fixture    mastered.json reads as its stars say (two stars, ready, All-Time Great)
##   press      a star is added, nothing owned is lost, the Tokens are paid once
##   lap        the shown rank climbs on lap_rank_up (never rank_up) and pays the rank Tokens
##   carry      ranks the carried XP covers at the press pay nothing
##   save       the section survives a reload; a key inside a mastery entry does not
##   lost       without the section nothing owned is gone and the star can be claimed again
##   veteran    banked XP buys several stars in a row
##   clamp      bad data cannot make a lap negative
##   cap        five stars, then All-Time Great, Star Power per star, 0 = pure prestige
##   kinds      Requirement kinds 24 and 25, the billing titles, star rewards reported once
##
## Script mode compiles this file before the autoloads exist, so it only uses
## untyped references to game classes. Always run it on a copy of a profile.

## Weapons the flow is played on (neither has XP or stars in any fixture).
const W := &"drum_popper"
const V := &"dunk_tank"
const KIND_WEAPON_ASCENSION := 24
const KIND_TOTAL_ASCENSIONS := 25

var _failed := 0
var _checks := 0
var profile
var mastery
var cosmetics
var wallet
var game_data
var _rank_ups := 0
var _lap_ups: Array = []
var _lap_mastered: Array = []
var _ascended: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print("[ascension] %s  %s%s" % ["PASS" if ok else "FAIL", name, ("  (" + detail + ")") if detail != "" else ""])


## Ids of every cosmetic owned: weapon cosmetics as worn on `weapon_id`,
## the rest (titles, banners, ...) account-wide, as the Locker asks.
func _owned(weapon_id: StringName) -> Array:
	var out := []
	for it in game_data.cosmetics():
		if cosmetics.is_owned(it, weapon_id if it.is_weapon_slot() else &""):
			out.append(it.id)
	return out


## Ids of the free items gated on a mastery rank that `weapon_id` owns.
func _rank_owned(weapon_id: StringName) -> Array:
	var out := []
	for it in game_data.cosmetics():
		if it.requirement != null and int(it.requirement.kind) == 3 and it.price == 0 and cosmetics.is_owned(it, weapon_id):
			out.append(it.id)
	return out


## `a` with nothing from `b`.
static func _minus(a: Array, b: Array) -> Array:
	return a.filter(func(x): return not b.has(x))


func _reset_signals() -> void:
	_rank_ups = 0
	_lap_ups.clear()
	_lap_mastered.clear()
	_ascended.clear()


func _run() -> void:
	await process_frame
	await process_frame
	profile = root.get_node("Profile")
	mastery = root.get_node("Mastery")
	cosmetics = root.get_node("Cosmetics")
	wallet = root.get_node("Wallet")
	game_data = root.get_node("GameData")
	mastery.rank_up.connect(func(_w, _r): _rank_ups += 1)
	mastery.lap_rank_up.connect(func(w, r, s): _lap_ups.append([w.id, r, s]))
	mastery.lap_mastered.connect(func(w, s): _lap_mastered.append([w.id, s]))
	mastery.ascended.connect(func(w, s): _ascended.append([w.id, s]))
	var lap: int = mastery.lap_length()
	var top: int = mastery.max_rank()
	var had_section: bool = profile.data["sections"].has("ascension")
	print("[ascension] profile=%s lap=%d max_stars=%d star_damage=%.3f weapons=%d section=%s" % [
		profile.save_path, lap, mastery.max_stars(), mastery.curve.star_damage, game_data.weapons().size(), had_section])
	_check("numbers: a lap is the ten-rank curve (28,000 XP) and a weapon holds five stars", lap == 28000 and top == 10 and mastery.max_stars() == 5)
	if had_section:
		_fixture()
	else:
		_old_save()
	var stars_at_start: int = mastery.total_stars()
	var best_at_start: int = mastery.best_stars()

	# --- press: master a weapon, then ascend ------------------------------------
	_reset_signals()
	mastery.grant(W, lap - mastery.xp(W), 0)
	_check("ready: rank 10 at %d XP can be ascended, and says so once" % lap,
		mastery.rank(W) == top and mastery.xp(W) == lap and mastery.can_ascend(W) and _lap_mastered == [[W, 0]] and _lap_ups.is_empty(), str(_lap_mastered))
	_check("ready: standing reads Mastered", mastery.standing(W) == "Mastered", mastery.standing(W))
	var owned_before := _owned(W)
	var rank_owned_before := _rank_owned(W)
	var expected_rewards: Array = mastery.star_rewards(W, 1).map(func(it): return it.id)
	var balance: int = wallet.balance()
	_reset_signals()
	var pressed: bool = mastery.ascend(W)
	_check("press: star 1, shown rank back to 0", pressed and mastery.stars(W) == 1 and mastery.lap_rank(W) == 0 and mastery.lap_xp(W) == 0 and is_zero_approx(mastery.lap_progress(W)))
	_check("press: Mastery.rank stays 10 and lifetime XP is kept", mastery.rank(W) == top and mastery.xp(W) == lap)
	var owned_after := _owned(W)
	_check("press: every owned cosmetic is still owned (%d, of which %d rank rewards)" % [owned_before.size(), rank_owned_before.size()],
		_minus(owned_before, owned_after).is_empty() and _rank_owned(W) == rank_owned_before and rank_owned_before.size() > 0, str(_minus(owned_before, owned_after)))
	var gained := _minus(owned_after, owned_before)
	gained.sort()
	expected_rewards.sort()
	_check("press: what it adds is exactly the star's rewards", gained == expected_rewards, "%s vs %s" % [gained, expected_rewards])
	var reported: Array = mastery.last_rewards.map(func(it): return it.id)
	reported.sort()
	_check("press: the new rewards are reported once", reported == expected_rewards and cosmetics.check_new_unlocks().is_empty(), str(reported))
	if best_at_start < 1:
		_check("press: the first star on any weapon unlocks the title Opening Act", expected_rewards.has(&"title_opening_act"), str(expected_rewards))
	_check("press: pays the star's Tokens once (250)", wallet.balance() - balance == 250 and wallet.rules.star_sparks_for(1) == 250, str(wallet.balance() - balance))
	_check("press: `ascended` fired once; rank_up and lap_rank_up did not", _ascended == [[W, 1]] and _rank_ups == 0 and _lap_ups.is_empty(), "%s %d %s" % [_ascended, _rank_ups, _lap_ups])
	_check("press: cannot ascend again at shown rank 0", not mastery.can_ascend(W) and not mastery.ascend(W) and mastery.stars(W) == 1)
	_check("press: standing reads Opening Act · Unranked, total stars +1",
		mastery.standing(W) == "Opening Act · Unranked" and mastery.total_stars() == stars_at_start + 1, mastery.standing(W))
	_check("press: the section holds the star and a log entry",
		int(profile.data["sections"]["ascension"]["stars"][String(W)]) == 1 and (profile.data["sections"]["ascension"]["log"] as Array).back()["weapon"] == String(W))

	# --- lap: the shown rank climbs on its own signal ----------------------------
	_reset_signals()
	balance = wallet.balance()
	mastery.grant(W, mastery.rank_floor(2), 0)
	_check("lap: 1,200 XP later the shown rank is 2 (lifetime rank still 10)", mastery.lap_rank(W) == 2 and mastery.rank(W) == top)
	_check("lap: lap_rank_up fired for ranks 1 and 2 with one star; rank_up did not", _lap_ups == [[W, 1, 1], [W, 2, 1]] and _rank_ups == 0, str(_lap_ups))
	var want: int = wallet.rules.rank_sparks(1) + wallet.rules.rank_sparks(2)
	_check("lap: the two ranks pay the normal rank Tokens (50)", wallet.balance() - balance == want and want == 50, str(wallet.balance() - balance))
	_check("lap: standing reads Opening Act · Rank 2", mastery.standing(W) == "Opening Act · Rank 2", mastery.standing(W))
	_reset_signals()
	balance = wallet.balance()
	mastery.grant(W, lap - mastery.lap_xp(W), 0)
	var lap_pay := 0
	for r in range(1, top + 1):
		lap_pay += wallet.rules.rank_sparks(r)
	_check("lap: a whole lap pays 650 in rank Tokens", lap_pay == 650 and wallet.balance() - balance == lap_pay - want, str(wallet.balance() - balance))
	_check("lap: mastering it says so once, with the stars held", _lap_mastered == [[W, 1]] and mastery.can_ascend(W), str(_lap_mastered))
	_reset_signals()
	balance = wallet.balance()
	mastery.grant(W, 6000, 0)
	_check("lap: XP past the top of the lap fires nothing and pays nothing", _lap_mastered.is_empty() and _lap_ups.is_empty() and wallet.balance() == balance)

	# --- carry: the press with XP banked past the lap ----------------------------
	_reset_signals()
	balance = wallet.balance()
	pressed = mastery.ascend(W)
	_check("carry: star 2, the lap starts at the 6,000 XP carried (rank 5)", pressed and mastery.stars(W) == 2 and mastery.lap_xp(W) == 6000 and mastery.lap_rank(W) == 5)
	_check("carry: the press pays the star (500) and nothing for the five ranks carried", wallet.balance() - balance == 500 and _lap_ups.is_empty(), str(wallet.balance() - balance))

	# --- save and reload -----------------------------------------------------------
	profile.data["mastery"][String(W)]["stars"] = 3
	profile.save_profile()
	profile.data = {}
	profile.load_profile()
	_check("reload: the ascension section survives", mastery.stars(W) == 2 and mastery.lap_rank(W) == 5)
	_check("reload: a key put inside a mastery entry is dropped (why a section is used)", not profile.data["mastery"][String(W)].has("stars"))
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(profile.save_path))
	_check("on disk: sections.ascension.stars.%s is a JSON number" % W, typeof(parsed["sections"]["ascension"]["stars"][String(W)]) == TYPE_FLOAT and int(parsed["sections"]["ascension"]["stars"][String(W)]) == 2)
	_check("on disk: save version unchanged", int(parsed["version"]) == profile.SAVE_VERSION)

	# --- the section is lost: nothing owned goes with it ---------------------------
	var kept: Dictionary = profile.data["sections"]["ascension"]
	profile.data["sections"].erase("ascension")
	_check("section lost: rank, XP and rank cosmetics intact", mastery.rank(W) == top and mastery.xp(W) == 2 * lap + 6000 and _rank_owned(W) == rank_owned_before)
	_check("section lost: the star can be claimed again", mastery.stars(W) == 0 and mastery.can_ascend(W))
	profile.data["sections"]["ascension"] = kept

	# --- a veteran's banked XP -----------------------------------------------------
	mastery.grant(V, 90000 - mastery.xp(V), 0)
	var presses := 0
	while mastery.ascend(V):
		presses += 1
	_check("veteran: 90,000 XP buys three stars in a row, then stops", presses == 3 and mastery.stars(V) == 3, "pressed %d" % presses)
	_check("veteran: the lap continues from the 6,000 XP left over (rank 5)", mastery.lap_xp(V) == 6000 and mastery.lap_rank(V) == 5)
	_check("veteran: standing reads Main Attraction · Rank 5", mastery.standing(V) == "Main Attraction · Rank 5", mastery.standing(V))

	# --- bad data cannot break the lap ----------------------------------------------
	var saved: Dictionary = profile.section("ascension")["stars"]
	saved[String(W)] = 5
	_check("clamp: five saved stars on 62,000 XP read as two", mastery.stars(W) == 2 and mastery.lap_xp(W) >= 0)
	saved["not_a_weapon"] = 2
	_check("clamp: a star on an unknown id counts for nothing", mastery.total_stars() == stars_at_start + 5 and mastery.stars(&"not_a_weapon") == 0, str(mastery.total_stars() - stars_at_start))
	saved.erase("not_a_weapon")
	saved[String(W)] = 2

	# --- five stars and the All-Time Great ------------------------------------------
	mastery.grant(W, 6 * lap - mastery.xp(W), 0)
	balance = wallet.balance()
	presses = 0
	while mastery.ascend(W):
		presses += 1
	_check("cap: three more presses reach five stars, a sixth is refused", presses == 3 and mastery.stars(W) == 5 and not mastery.can_ascend(W) and not mastery.ascend(W))
	_check("cap: stars 3, 4 and 5 pay 750 + 1,000 + 1,250", wallet.balance() - balance == 3000, str(wallet.balance() - balance))
	_check("cap: 168,000 XP at five stars is an All-Time Great", mastery.is_all_time_great(W) and mastery.standing(W) == "All-Time Great", mastery.standing(W))
	_check("cap: an All-Time Great still has rank 10 and its lifetime XP", mastery.rank(W) == top and mastery.xp(W) == 6 * lap)
	var per_star: float = mastery.curve.star_damage
	_check("star power: five stars deal x%.2f, two deal x%.2f, none x1" % [1.0 + 5.0 * per_star, 1.0 + 2.0 * per_star],
		is_equal_approx(mastery.damage_scale(W), 1.0 + 5.0 * per_star) and is_equal_approx(mastery.damage_scale(V), 1.0 + 3.0 * per_star) and mastery.damage_scale(&"comet_cannon") == 1.0)
	mastery.curve.star_damage = 0.0
	_check("star power: star_damage = 0 is pure prestige (x1 at five stars)", mastery.damage_scale(W) == 1.0 and mastery.star_power_percent(5) == 0)
	mastery.curve.star_damage = per_star
	var star_total := 0
	for s in range(1, 6):
		star_total += wallet.rules.star_sparks_for(s)
	_check("tokens: the five presses pay 250, 500, 750, 1,000, 1,250 (3,750)", star_total == 3750 and wallet.rules.star_sparks_for(5) == 1250 and wallet.rules.star_sparks_for(0) == 0)
	print("[ascension] Last Ride health 1.50 at x%.2f feels like %.3f (Hard is 1.28); Standard 1.08 feels like %.3f" % [
		1.0 + 5.0 * per_star, 1.5 / (1.0 + 5.0 * per_star), 1.08 / (1.0 + 5.0 * per_star)])

	_kinds()
	print("[ascension] DONE %d checks, %d failed" % [_checks, _failed])
	quit(1 if _failed > 0 else 0)


## An old save (no ascension section): nothing changes by loading or reading it.
func _old_save() -> void:
	var sections_before := JSON.stringify(profile.data["sections"])
	var known: Array = profile.data["mastery"].keys()
	var mastery_before := JSON.stringify(profile.data["mastery"])
	var any_star := false
	var lap_differs := false
	var any_ready := false
	for key in known:
		var id := StringName(key)
		if game_data.weapon(id) == null:
			continue
		any_star = any_star or mastery.stars(id) != 0 or mastery.damage_scale(id) != 1.0
		lap_differs = lap_differs or mastery.lap_rank(id) != mastery.rank(id) or not is_equal_approx(mastery.lap_progress(id), mastery.rank_progress(id))
		any_ready = any_ready or mastery.can_ascend(id)
		mastery.standing(id)
		mastery.star_rewards(id, 1)
	_check("old save: no weapon has a star or a damage bonus; the shown rank equals the rank", not any_star and not lap_differs)
	_check("old save: no weapon below rank 10 can ascend", not any_ready)
	_check("old save: total and best stars are 0", mastery.total_stars() == 0 and mastery.best_stars() == 0 and mastery.ready_count() == 0)
	_check("old save: reading creates no section and changes no mastery data",
		not profile.data["sections"].has("ascension") and JSON.stringify(profile.data["sections"]) == sections_before and JSON.stringify(profile.data["mastery"]) == mastery_before)
	profile.save_profile()
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(profile.save_path))
	_check("old save: saved again it still has no ascension section", not (parsed["sections"] as Dictionary).has("ascension"))
	for star in range(1, 6):
		var title = cosmetics.item(StringName(["title_opening_act", "title_crowd_favourite", "title_main_attraction", "title_showstopper", "title_five_star_act"][star - 1]))
		if title == null or cosmetics.is_owned(title):
			_check("old save: the billing title of star %d exists and is not owned" % star, false)
			return
	_check("old save: the five billing titles exist and none is owned", true)


## tools/fixtures/profiles/mastered.json: stars already held read as saved.
func _fixture() -> void:
	var lap: int = mastery.lap_length()
	_check("fixture: Ion Carbine holds two stars at shown rank 7 (Crowd Favourite · Rank 7)",
		mastery.stars(&"ion_carbine") == 2 and mastery.lap_rank(&"ion_carbine") == 7 and mastery.rank(&"ion_carbine") == 10
		and mastery.standing(&"ion_carbine") == "Crowd Favourite · Rank 7", mastery.standing(&"ion_carbine"))
	_check("fixture: Ion Carbine's lap is its XP past two laps", mastery.lap_xp(&"ion_carbine") == mastery.xp(&"ion_carbine") - 2 * lap)
	_check("fixture: Scatter Blaster is ready (no stars, rank 10)", mastery.can_ascend(&"scatter_blaster") and mastery.stars(&"scatter_blaster") == 0)
	_check("fixture: Bumper Lobber is ready for its second star", mastery.can_ascend(&"bumper_lobber") and mastery.stars(&"bumper_lobber") == 1)
	_check("fixture: Pulse Pistol is an All-Time Great", mastery.is_all_time_great(&"pulse_pistol") and not mastery.can_ascend(&"pulse_pistol"))
	_check("fixture: Arc Coil holds five stars and is not yet an All-Time Great", mastery.stars(&"arc_coil") == 5 and not mastery.is_all_time_great(&"arc_coil"))
	_check("fixture: 18 stars in all, 3 weapons ready, the best holds 5", mastery.total_stars() == 18 and mastery.ready_count() == 3 and mastery.best_stars() == 5,
		"%d stars, %d ready" % [mastery.total_stars(), mastery.ready_count()])
	_check("fixture: Star Power x1.04 on the Ion Carbine, x1 on a weapon with no star",
		is_equal_approx(mastery.damage_scale(&"ion_carbine"), 1.0 + 2.0 * mastery.curve.star_damage) and mastery.damage_scale(&"scatter_blaster") == 1.0)
	var titles_owned := true
	for id in [&"title_opening_act", &"title_crowd_favourite", &"title_main_attraction", &"title_showstopper", &"title_five_star_act"]:
		titles_owned = titles_owned and cosmetics.is_owned(cosmetics.item(id))
	_check("fixture: a five-star weapon owns all five billing titles", titles_owned)


## Requirement kinds 24 and 25.
func _kinds() -> void:
	var req_script = load("res://scripts/data/requirement.gd")
	var kinds: Dictionary = req_script.Kind
	_check("kinds: WEAPON_ASCENSION = 24 and TOTAL_ASCENSIONS = 25 (saved as numbers in .tres files)",
		int(kinds["WEAPON_ASCENSION"]) == KIND_WEAPON_ASCENSION and int(kinds["TOTAL_ASCENSIONS"]) == KIND_TOTAL_ASCENSIONS)
	var on_w = req_script.weapon_ascension(W, 5)
	var on_v = req_script.weapon_ascension(V, 4)
	_check("kinds: 24 with a target counts that weapon's stars", on_w.is_met() and not on_v.is_met() and req_script.weapon_ascension(V, 3).is_met())
	var in_context = req_script.weapon_ascension(&"", 4)
	_check("kinds: 24 with no target counts the weapon in context", in_context.is_met(W) and not in_context.is_met(V))
	_check("kinds: 24 with no target and no context counts the best weapon", req_script.weapon_ascension(&"", 5).is_met() and in_context.is_met())
	var total: int = mastery.total_stars()
	_check("kinds: 25 counts stars across all weapons", req_script.total_ascensions(total).is_met() and not req_script.total_ascensions(total + 1).is_met())
	_check("kinds: both describe themselves", on_w.describe().contains("star 5") and req_script.total_ascensions(3).describe().contains("3"), on_w.describe())
	var titles := 0
	for it in game_data.cosmetics():
		if it.requirement != null and int(it.requirement.kind) == KIND_WEAPON_ASCENSION and it.slot == &"title" and cosmetics.is_owned(it):
			titles += 1
	_check("kinds: with a five-star weapon all five billing titles are owned", titles == 5, str(titles))
	_check("kinds: names of the stars", mastery.billing(1) == "Opening Act" and mastery.billing(2) == "Crowd Favourite" and mastery.billing(3) == "Main Attraction"
		and mastery.billing(4) == "Showstopper" and mastery.billing(5) == "Five-Star Act" and mastery.billing(0) == "")
