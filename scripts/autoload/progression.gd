extends Node
## Player account level (1-100) and everything that pays into it.
##
## Account XP lives in Profile.section("progression")["xp"]. Runs pay out
## through a RunTracker (scripts/progression/run_tracker.gd) created on
## Events.run_started: a share of the score and a bonus at every wave clear,
## then the level-clear and first-clear bonuses when the run is settled
## (Events.run_finished, abandoned runs included). Contracts
## (data/progression/contracts/, three active at a time) and milestones
## (data/progression/challenges/) pay XP and Sparks when completed. Tuning
## lives in data/progression/rules.tres.
##
## The reward track: every level pays Sparks (Wallet.rules.level_sparks) and
## gives a weapon (WeaponData.unlock), a cosmetic (a CosmeticItem that is not
## for sale and has a PLAYER_LEVEL requirement) or both. Every fifth level is
## a milestone with a showpiece and a bigger payout. The Career page shows
## the track in chapters of ten levels (LevelChapters).
##
## The level is a pure function of the XP in the save, and XP is never
## clamped: when the cap rises, a save moves up by what it banked past the
## old cap (CapRaise pays those levels' Sparks once).

signal xp_changed(xp: int)
signal level_up(new_level: int)
## XP banked at a wave clear (score share + wave bonus), for HUD popups.
signal xp_banked(amount: int, caption: String)
## Score XP earned in the current run that is not banked yet.
signal pending_changed(amount: int)
## A milestone (data/progression/challenges/) was completed.
signal challenge_completed(challenge: Challenge, weapon_id: StringName)
## A contract was completed; `entry` is its ContractBoard entry.
signal contract_completed(entry: Dictionary)
## Cosmetics unlocked by a level-up, a challenge or another account goal.
signal rewards_unlocked(items: Array[CosmeticItem])
## The current run was settled; `summary` is RunTracker.summary().
signal run_settled(summary: Dictionary)

const MAX_LEVEL := 100
const RULES_PATH := "res://data/progression/rules.tres"
## Settled runs kept in the profile's "runs" log.
const RUN_LOG_SIZE := 12

var rules: ProgressionRules
## The run in progress, or the last one (until the next run starts).
var tracker: RunTracker

var _level_xp := PackedInt32Array()
## Level -> the weapons and the cosmetics it gives (see _index_track).
var _track_weapons := {}
var _track_items := {}
var _track_indexed := false


func _ready() -> void:
	rules = load(RULES_PATH)
	_level_xp.resize(MAX_LEVEL + 1)
	for lvl in range(2, MAX_LEVEL + 1):
		_level_xp[lvl] = _level_xp[lvl - 1] + rules.level_cost(lvl - 1)
	Events.run_started.connect(_on_run_started)
	Events.enemy_killed.connect(_on_enemy_killed)
	Events.wave_cleared.connect(_on_wave_cleared)
	Events.run_finished.connect(settle)
	Mastery.rank_up.connect(_on_rank_up)
	Mastery.reward_unlocked.connect(_on_mastery_reward)


# --- level curve -------------------------------------------------------------------

func xp() -> int:
	return int(Profile.section("progression").get("xp", 0))


## Total XP needed to reach `lvl` (level 1 = 0 XP).
func xp_for_level(lvl: int) -> int:
	return _level_xp[clampi(lvl, 1, MAX_LEVEL)]


func level() -> int:
	return level_for_xp(xp())


func level_for_xp(amount: int) -> int:
	var lvl := 1
	while lvl < MAX_LEVEL and amount >= _level_xp[lvl + 1]:
		lvl += 1
	return lvl


## 0-1 progress through the current level.
func level_progress() -> float:
	return progress_for_xp(xp())


func progress_for_xp(amount: int) -> float:
	var lvl := level_for_xp(amount)
	if lvl >= MAX_LEVEL:
		return 1.0
	var a := xp_for_level(lvl)
	var b := xp_for_level(lvl + 1)
	return clampf(float(amount - a) / float(maxi(1, b - a)), 0.0, 1.0)


## XP still needed for the next level (0 at max level).
func xp_to_next() -> int:
	var lvl := level()
	return 0 if lvl >= MAX_LEVEL else xp_for_level(lvl + 1) - xp()


## Adds XP; emits level_up for every level gained. Caller saves the profile.
func add_xp(amount: int) -> int:
	if amount <= 0:
		return 0
	var before := level()
	Profile.section("progression")["xp"] = xp() + amount
	xp_changed.emit(xp())
	var after := level()
	for l in range(before + 1, after + 1):
		level_up.emit(l)
	return after - before


## Level-clear XP for `level_id` (rises with the world's position).
func clear_xp(level_id: StringName) -> int:
	var level_data := GameData.level(level_id)
	var world_index := GameData.worlds().find(level_data.world) if level_data else 0
	return rules.clear_xp_for(world_index)


# --- reward track -------------------------------------------------------------------

## Cosmetics unlocked exactly at `lvl` (items for sale are not rewards).
func level_rewards(lvl: int) -> Array[CosmeticItem]:
	_index_track()
	var out: Array[CosmeticItem] = []
	out.assign(_track_items.get(lvl, []))
	return out


## Weapons unlocked exactly at `lvl`.
func level_weapons(lvl: int) -> Array[WeaponData]:
	_index_track()
	var out: Array[WeaponData] = []
	out.assign(_track_weapons.get(lvl, []))
	return out


## Sorts the track's weapons and cosmetics by level, once: the data does not
## change while the game runs, and the Career road asks for every level.
func _index_track() -> void:
	if _track_indexed:
		return
	_track_indexed = true
	for w in GameData.weapons():
		if w.unlock and w.unlock.kind == Requirement.Kind.PLAYER_LEVEL:
			if not _track_weapons.has(w.unlock.amount):
				_track_weapons[w.unlock.amount] = []
			_track_weapons[w.unlock.amount].append(w)
	for it in GameData.cosmetics():
		if it.price == 0 and it.requirement and it.requirement.kind == Requirement.Kind.PLAYER_LEVEL:
			if not _track_items.has(it.requirement.amount):
				_track_items[it.requirement.amount] = []
			_track_items[it.requirement.amount].append(it)


func _weapon_names(weapons: Array[WeaponData]) -> PackedStringArray:
	var out := PackedStringArray()
	for w in weapons:
		out.append(w.display_name)
	return out


func _weapon_categories(weapons: Array[WeaponData]) -> PackedStringArray:
	var out := PackedStringArray()
	for w in weapons:
		out.append(String(w.category))
	return out


## True when the save already holds `w` before its level: kept when it moved
## to a later level (CapRaise, MovedRewards), so reaching it is not news.
func is_weapon_kept(w: WeaponData) -> bool:
	return Unlocks.is_granted(StringName("weapon:" + String(w.id)))


## Sparks paid for reaching `lvl`.
func level_sparks(lvl: int) -> int:
	return Wallet.rules.level_sparks(lvl)


## Every fifth level: a showpiece reward and a bigger Sparks payout.
func is_milestone_level(lvl: int) -> bool:
	return Wallet.rules.is_milestone(lvl)


## [name, description] for a level whose reward is not a cosmetic: the weapon
## it unlocks, or a stamp from the rules. [] if it has neither.
func stamp(lvl: int) -> PackedStringArray:
	var weapons := level_weapons(lvl)
	if weapons.size() == 1:
		var kept := is_weapon_kept(weapons[0])
		return PackedStringArray([weapons[0].display_name, ("Already yours: %s" if kept else "New weapon: %s") % weapons[0].category])
	if weapons.size() > 1:
		return PackedStringArray([" + ".join(_weapon_names(weapons)), "New weapons: %s" % " + ".join(_weapon_categories(weapons))])
	return rules.stamp(lvl)


## What a level's non-cosmetic reward is called ("New weapon", "Pier Pass stamp").
func stamp_kind(lvl: int) -> String:
	return "New weapon" if not level_weapons(lvl).is_empty() else "Pier Pass stamp"


## One line naming what `lvl` gives: "New weapon: Arc Coil", "Title: Pier
## Rat", both for a weapon level that also has a cosmetic ("New weapon: Dunk
## Tank + Title: Pier Rat"), "+ 2 more" when it gives several cosmetics.
## "" for a level that gives nothing but its Sparks.
func reward_text(lvl: int) -> String:
	var parts := PackedStringArray()
	var weapons := level_weapons(lvl)
	if weapons.size() == 1:
		parts.append(("%s: already yours" if is_weapon_kept(weapons[0]) else "New weapon: %s") % weapons[0].display_name)
	elif weapons.size() > 1:
		parts.append("New weapons: %s" % ", ".join(_weapon_names(weapons)))
	var items := level_rewards(lvl)
	if not items.is_empty():
		parts.append("%s: %s" % [items[0].slot_label(), items[0].display_name])
		if items.size() > 1:
			parts.append("%d more" % (items.size() - 1))
	if parts.is_empty():
		var s := stamp(lvl)
		return "Pier Pass stamp: %s" % s[0] if not s.is_empty() else ""
	return " + ".join(parts)


# --- challenges -------------------------------------------------------------------

## For Requirement.Kind.CHALLENGE. Weapon challenges: on `weapon_ctx`, or on any weapon.
func is_challenge_complete(id: StringName, weapon_ctx: StringName = &"") -> bool:
	var ch := ChallengeBook.find(id)
	if ch == null:
		return false
	if ch.scope == Challenge.Scope.ACCOUNT or weapon_ctx != &"":
		return ChallengeBook.is_complete(ch, weapon_ctx)
	for w in GameData.weapons():
		if ChallengeBook.is_complete(ch, w.id):
			return true
	return false


func challenge_name(id: StringName) -> String:
	var ch := ChallengeBook.find(id)
	return ch.display_name if ch else String(id)


# --- runs -------------------------------------------------------------------

## Settles the current run once (normally on Events.run_finished) and returns
## its summary; later calls return the same summary without paying again.
func settle(result: Dictionary) -> Dictionary:
	if tracker == null:
		return {}
	if not tracker.finished:
		tracker.finish(result)
		_log_run(result)
		Profile.save_profile()
		run_settled.emit(tracker.summary())
	return tracker.summary()


## Marks cosmetics that just became owned as seen and credits them to the run.
func collect_rewards(run: RunTracker) -> void:
	var fresh := Cosmetics.check_new_unlocks()
	if fresh.is_empty():
		return
	for it in fresh:
		run.rewards.append([it, &""])
	rewards_unlocked.emit(fresh)


## Credits an account reward that became owned outside collect_rewards (for
## example a total-kills item noticed while Mastery granted XP mid-run).
func credit_account_reward(it: CosmeticItem) -> void:
	if tracker and not tracker.finished:
		tracker.rewards.append([it, &""])
	var items: Array[CosmeticItem] = [it]
	rewards_unlocked.emit(items)


func _on_run_started(director: Node) -> void:
	# Whatever is owned before the run is not a reward of this run.
	Cosmetics.check_new_unlocks()
	tracker = RunTracker.new(director) if director is RunDirector else null
	# Rank-based challenges a returning save already meets count from the start.
	if tracker:
		tracker.complete(ChallengeBook.refresh_computed())


func _on_enemy_killed(enemy: Node, weapon_id: StringName, headshot: bool, _points: int) -> void:
	if tracker:
		tracker.on_kill(enemy, weapon_id, headshot)
	_count_melee_kill(weapon_id)


func _on_wave_cleared(wave_number: int, _total: int) -> void:
	if tracker and not tracker.finished:
		tracker.on_wave_cleared(wave_number)
		Profile.save_profile()


func _on_rank_up(weapon: WeaponData, rank: int) -> void:
	if tracker and not tracker.finished:
		tracker.rank_ups.append([weapon.id, rank])
		# After Mastery.grant has reported its own unlocks.
		_refresh_rank_challenges.call_deferred()


func _refresh_rank_challenges() -> void:
	if tracker:
		tracker.complete(ChallengeBook.refresh_computed())


func _on_mastery_reward(weapon: WeaponData, item: CosmeticItem) -> void:
	if tracker and not tracker.finished:
		tracker.rewards.append([item, weapon.id])


func _log_run(result: Dictionary) -> void:
	var sec := Profile.section("progression")
	var runs: Array = sec.get("runs", [])
	runs.append({
		"id": tracker.id,
		"level": String(tracker.level_id),
		"victory": tracker.victory,
		"abandoned": tracker.abandoned,
		"score": int(result.get("score", 0)),
		"xp": tracker.total_xp(),
		"player_level": level(),
	})
	while runs.size() > RUN_LOG_SIZE:
		runs.pop_front()
	sec["runs"] = runs
	sec["runs_played"] = int(sec.get("runs_played", 0)) + 1


# --- lifetime melee kills ------------------------------------------------------------
# Kills made with any melee-slot weapon (the quick swing with a gun included),
# counted since update 23 in Profile.section("progression")["melee_kills"].
# Requirement.Kind.MELEE_KILLS reads it; a weapon it unlocks is announced.

## Lifetime melee kills.
func melee_kills() -> int:
	return int(Profile.section("progression").get("melee_kills", 0))


func _count_melee_kill(weapon_id: StringName) -> void:
	var w := GameData.weapon(weapon_id)
	if w == null or w.slot_class != "melee":
		return
	var count := melee_kills() + 1
	Profile.section("progression")["melee_kills"] = count
	for other in GameData.weapons():
		var req := other.unlock
		if req and req.kind == Requirement.Kind.MELEE_KILLS and req.amount == count and req.all_of.is_empty():
			UiKit.toast("%s unlocked! %s melee kills" % [other.display_name, Wallet.format(count)], other.tracer_color)
