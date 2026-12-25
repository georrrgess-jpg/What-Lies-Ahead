extends SceneTree
## Headless checks of the Sparks economy (developer tool). Prints one line per
## check and exits with 1 if any failed:
##
##   godot --headless --path . --script res://tools/economy_probe.gd
##
##   rules      what kills, levels and ranks pay; the price ladder; the level track
##   earning    Wallet.earn / spend, Sparks for level-ups and mastery ranks
##   buying     Cosmetics.can_buy / buy on a fresh profile
##   featured   the daily selection: deterministic, mixed, discounted, stable
##   contracts  three at a time, completion and roll-over
##   gear       the update 24 cosmetics: shop items on the price rule, earned ones
##              never sold nor owned by a new or a top-level profile, every look
##              known to its renderer
##   cap        the level cap of 100: the curve (no cost below level 50 moved),
##              and old saves paid the levels above the cap they last saw
##              exactly once (CapRaise), a new profile nothing
##   migration  old saves (tools/fixtures/economy/*.json, written in the old
##              format) keep everything the pre-economy game said they owned
##              (*.expected.json, produced by that version of the game)
##
## Script mode compiles this file before the autoloads exist, so it only uses
## untyped references to game classes. It never touches the real save.

## The last level whose reward (a weapon or a cosmetic) is in the game.
const REWARD_TRACK_END := 50
const FIXTURES := "res://tools/fixtures/economy"
const SCRATCH := "user://economy_probe.json"
## The dearest shop items that must each have their own price.
const TOP_DISTINCT := 15
## The update 24 gear cosmetics: bought in the Shop, and earned (never sold).
const GEAR_SHOP := [
	&"fin_fizzy_pop", &"fin_firefly_meadow", &"fin_hypno_spin", &"fin_carnival_glass", &"fin_prize_plush", &"fin_card_shark",
	&"fin_bumper_car", &"fin_popcorn_box", &"fin_strongman",
	&"sightx_royal_crown", &"sightx_firefly_jar", &"sightx_saturn_ring", &"sightx_hypnotist", &"sightx_admit_one",
	&"sightx_bone_sight", &"sightx_pro_circuit", &"sightx_thunderclap", &"sightx_lock_on",
	&"charmx_carousel", &"charmx_paper_lantern", &"charmx_fortune_cookie", &"charmx_lollipop", &"charmx_pretzel",
	&"charmx_corn_dog", &"charmx_eight_ball", &"charmx_top_hat", &"charmx_squeaky_horn",
	&"kfx_magic_trick", &"kfx_gumballs", &"kfx_fireflies", &"kfx_card_burst", &"kfx_ring_toss", &"kfx_soda_fizz",
	&"tracer_film_reel", &"tracer_zigzag", &"tracer_synthwave", &"tracer_star_chain", &"tracer_firefly_trail", &"tracer_bunting",
	&"glove_lovestruck", &"glove_strongman", &"glove_argyle", &"glove_card_shark", &"glove_firefly", &"glove_big_top",
	&"banner_big_top", &"banner_firefly_field", &"banner_soda_fizz", &"banner_card_shark", &"banner_bumper_cars",
	&"banner_plasma_globe", &"banner_lantern_festival",
	&"title_sideshow_superstar", &"title_card_shark", &"title_fizz_whiz", &"title_lights_camera_carnage",
	&"title_firefly_catcher", &"title_hat_trick",
	&"decalx_big_top", &"decalx_ace_of_spades", &"decalx_bottle_cap", &"decalx_firefly_jar", &"decalx_magic_hat",
	&"cellx_firefly", &"cellx_hypno", &"cellx_atomic", &"cellx_cotton_candy",
]
const GEAR_EARNED := [
	&"fin_plasma_globe", &"fin_cotton_candy", &"fin_gallery_wood", &"sightx_lucky_horseshoe", &"charmx_barbell",
	&"banner_carousel", &"title_strongman", &"title_plasma_brain", &"title_center_ring", &"title_big_top_legend",
	&"decalx_lucky_horseshoe",
]

var _failed := 0
var Shop
var Board
var Legacy
var profile
var wallet
var cosmetics
var progression
var mastery
var game_data


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	await process_frame
	profile = root.get_node("Profile")
	wallet = root.get_node("Wallet")
	cosmetics = root.get_node("Cosmetics")
	progression = root.get_node("Progression")
	mastery = root.get_node("Mastery")
	game_data = root.get_node("GameData")
	Shop = load("res://scripts/economy/shop_catalog.gd")
	Board = load("res://scripts/progression/contract_board.gd")
	Legacy = load("res://scripts/economy/legacy_grant.gd")
	_rules()
	_fresh_profile()
	_earning()
	_buying()
	_featured()
	_contracts()
	_prints()
	_gear()
	_migration()
	_moved_rewards()
	_cap()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SCRATCH))
	print("[probe] %s" % ("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed > 0 else 0)


func _check(name: String, ok: bool, detail := "") -> void:
	if not ok:
		_failed += 1
	print("[probe] %s  %s%s" % ["ok  " if ok else "FAIL", name, ("  (" + detail + ")") if detail != "" else ""])


func _fresh_profile() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SCRATCH))
	profile.save_path = SCRATCH
	profile.load_profile()


# --- Prize Prints (the full checks: tools/print_probe.gd) -----------------------------

func _prints() -> void:
	var rules = wallet.rules
	var all: Array = load("res://scripts/economy/prints/prize_prints.gd").all_series()
	for s in all:
		_check("prints: series %d: a capsule costs a multiple of %d Sparks, at least a common" % [s.number, rules.price_step],
			s.capsule_price % rules.price_step == 0 and s.capsule_price >= rules.prices[0], str(s.capsule_price))
		var rising := true
		for i in range(1, 4):
			rising = rising and s.token_value[i] > s.token_value[i - 1] and s.counter_price[i] > s.counter_price[i - 1]
			rising = rising and s.counter_price[i] > s.token_value[i] * 3
		_check("prints: series %d: tokens and Token Counter prices rise with rarity; a print costs more than 3 recycled" % s.number, rising)
		var only_finishes := true
		for fid in s.finishes:
			var it = cosmetics.item(fid)
			only_finishes = only_finishes and it != null and it.slot == &"weapon_finish" and int(it.rarity) <= 3
		_check("prints: series %d holds weapon finishes only (no mastery camos)" % s.number, only_finishes)
		if s.exclusive:
			# Capsule-only: never sold, never a reward, so no price, and a
			# GRANTED (kind 6) requirement nothing grants; the first print grants
			# the item itself.
			var exclusive := true
			for fid in s.finishes:
				var it = cosmetics.item(fid)
				exclusive = exclusive and it.price == 0 and it.requirement != null and it.requirement.kind == 6 and not it.requirement.is_met()
			_check("prints: series %d (%d finishes) is capsule-only: no price, no reward" % [s.number, s.finishes.size()], exclusive)


# --- rules -------------------------------------------------------------------------

func _rules() -> void:
	var rules = wallet.rules
	var kill := []
	for id in [&"tourist_shambler", &"lifeguard_runner", &"deep_diver", &"boardwalk_bruiser"]:
		kill.append(rules.kill_sparks(game_data.enemy(id).tickets))
	_check("rules: a tourist, a runner, a diver and a bruiser drop 1, 1, 2 and 5 Sparks", kill == [1, 1, 2, 5], str(kill))
	_check("rules: level 2 pays 60 Sparks, level 5 (milestone) 175, level 40 350, level 50 400",
		[rules.level_sparks(2), rules.level_sparks(5), rules.level_sparks(40), rules.level_sparks(50)] == [60, 175, 350, 400])
	var empty := []
	# Levels 51-100 pay Sparks and four of them unlock weapons; their cosmetic rewards arrive
	# with the second part of update 30, and this rule then covers every level again.
	for lvl in range(2, REWARD_TRACK_END + 1):
		if progression.level_weapons(lvl).is_empty() and progression.level_rewards(lvl).is_empty():
			empty.append(lvl)
	_check("rules: every level from 2 to %d gives a weapon or a cosmetic" % REWARD_TRACK_END, empty.is_empty(), str(empty))
	_check_prices(rules)
	var sections := []
	for section in Shop.sections():
		sections.append("%s %d" % [section["title"], section["items"].size()])
	print("[probe]       shop sections: ", ", ".join(sections))


## The price rule: every price on the 250 step and at least its rarity's ladder
## price, rarities that do not overlap, a featured price that is exactly the
## advertised discount and a round number, and the best items each on their own price.
func _check_prices(rules) -> void:
	var off_rule := []
	var uneven := []
	var total := 0
	var lo := {}
	var hi := {}
	for it in Shop.items():
		total += it.price
		if not rules.is_clean_price(it.price) or it.price < rules.price_for(it.rarity):
			off_rule.append("%s %d" % [it.id, it.price])
		var cut: int = rules.discounted(it.price, rules.featured_discount)
		if cut != roundi(it.price * (1.0 - rules.featured_discount)) or cut % (50 if cut < 1000 else 100) != 0:
			uneven.append("%s %d" % [it.id, cut])
		var r := int(it.rarity)
		lo[r] = mini(int(lo.get(r, it.price)), it.price)
		hi[r] = maxi(int(hi.get(r, 0)), it.price)
	_check("rules: %d items for sale (%d Sparks), every price a multiple of %d and at least its rarity's ladder price" % [Shop.items().size(), total, rules.price_step], off_rule.is_empty(), str(off_rule))
	_check("rules: a featured price is exactly %d%% off and a round number" % roundi(rules.featured_discount * 100.0), uneven.is_empty(), str(uneven))
	var overlap := []
	for r in range(1, 4):
		if lo.has(r) and hi.has(r - 1) and lo[r] <= hi[r - 1]:
			overlap.append("rarity %d from %d, rarity %d up to %d" % [r, lo[r], r - 1, hi[r - 1]])
	_check("rules: every item costs more than any item of a lower rarity", overlap.is_empty(), str(overlap))
	var by_price: Array = Shop.items()
	by_price.sort_custom(func(a, b): return a.price > b.price)
	var top := {}
	for it in by_price.slice(0, TOP_DISTINCT):
		top[it.price] = true
	_check("rules: the %d dearest items each have their own price (top: %s, %d)" % [TOP_DISTINCT, by_price[0].display_name, by_price[0].price], top.size() == TOP_DISTINCT, str(top.keys()))
	_check("rules: the dearest item is an operator", by_price[0].slot == &"avatar")


# --- earning -----------------------------------------------------------------------

func _earning() -> void:
	_check("earning: a new profile starts with 0 Sparks", wallet.balance() == 0)
	wallet.earn(500, &"test")
	_check("earning: earn adds to the balance and the lifetime total", wallet.balance() == 500 and wallet.lifetime_earned() == 500)
	_check("earning: spending more than the balance is refused", not wallet.spend(501, &"test") and wallet.balance() == 500)
	_check("earning: spend takes Sparks and keeps the lifetime total", wallet.spend(200, &"test") and wallet.balance() == 300 and wallet.lifetime_earned() == 500)
	var before: int = wallet.balance()
	progression.add_xp(progression.xp_for_level(4))
	var expected: int = wallet.rules.level_sparks(2) + wallet.rules.level_sparks(3) + wallet.rules.level_sparks(4)
	_check("earning: reaching level 4 pays the Sparks of levels 2, 3 and 4", progression.level() == 4 and wallet.balance() - before == expected, "%d of %d" % [wallet.balance() - before, expected])
	before = wallet.balance()
	mastery.grant(&"ion_carbine", mastery.rank_floor(2), 0)
	expected = wallet.rules.rank_sparks(1) + wallet.rules.rank_sparks(2)
	_check("earning: mastery ranks 1 and 2 pay their Sparks", mastery.rank(&"ion_carbine") == 2 and wallet.balance() - before == expected, "%d of %d" % [wallet.balance() - before, expected])
	_check("earning: Wallet.format adds thousands separators", wallet.format(1234567) == "1,234,567" and wallet.format(950) == "950")


# --- buying ------------------------------------------------------------------------

func _buying() -> void:
	_fresh_profile()
	var it = cosmetics.item(&"fin_synthwave")
	var cost: int = cosmetics.price_of(it)
	_check("buying: a shop item is for sale and not owned", cosmetics.is_for_sale(it) and not cosmetics.is_owned(it, &"ion_carbine"))
	_check("buying: it cannot be equipped or bought without Sparks", not cosmetics.can_buy(it, &"ion_carbine") and not cosmetics.buy(it, &"ion_carbine") and not cosmetics.equip(&"weapon_finish", it, &"ion_carbine"))
	wallet.earn(cost + 40, &"test")
	_check("buying: buy charges price_of and grants the item", cosmetics.buy(it, &"ion_carbine") and wallet.balance() == 40 and cosmetics.is_owned(it, &"ion_carbine"))
	_check("buying: it is no longer for sale and cannot be bought twice", not cosmetics.is_for_sale(it) and not cosmetics.buy(it, &"ion_carbine") and wallet.balance() == 40)
	_check("buying: it equips, on any weapon it fits", cosmetics.equip(&"weapon_finish", it, &"pulse_pistol") and cosmetics.equipped(&"weapon_finish", &"pulse_pistol") == it)
	profile.load_profile()
	_check("buying: the purchase is saved", cosmetics.is_owned(it) and wallet.balance() == 40)
	var earned_reward = cosmetics.item(&"kfx_pixel")
	_check("buying: an earned reward is not for sale", not cosmetics.is_for_sale(earned_reward) and not cosmetics.buy(earned_reward))
	var p: Vector2i = Shop.progress()
	_check("buying: ShopCatalog.progress counts it", p.x == 1 and p.y == Shop.items().size(), str(p))


# --- featured ----------------------------------------------------------------------

func _featured() -> void:
	_fresh_profile()
	var today: int = Shop.day()
	var first := _ids(Shop.pick_featured(today))
	_check("featured: %d items, the same every time for one day" % wallet.rules.featured_count,
		first.size() == wallet.rules.featured_count and first == _ids(Shop.pick_featured(today)) and first == _ids(Shop.featured()), str(first))
	var rarities := []
	for it in Shop.featured():
		rarities.append(int(it.rarity))
	rarities.sort()
	_check("featured: one item of every rarity (common to legendary)", rarities == [0, 1, 2, 3], str(rarities))
	var changes := 0
	var seen := {}
	for d in range(today, today + 14):
		var ids := _ids(Shop.pick_featured(d))
		if ids != _ids(Shop.pick_featured(d + 1)):
			changes += 1
		for id in ids:
			seen[id] = true
	_check("featured: the selection rotates every day (14 of 14 days differ, %d different items in two weeks)" % seen.size(), changes == 14 and seen.size() >= 20)
	var mythic = Shop.spotlight()
	_check("featured: the Mythic spotlight (%s, %d) is never among the picks" % [mythic.display_name, mythic.price],
		mythic.price == 20000 and not seen.has(String(mythic.id)) and Shop.discount(mythic) == 0.0)
	var it = Shop.featured()[0]
	var cut: int = roundi(it.price * (1.0 - wallet.rules.featured_discount))
	_check("featured: %s costs %d instead of %d" % [it.display_name, cut, it.price], Shop.price(it) == cut and cosmetics.price_of(it) == cut and Shop.discount(it) > 0.0 and Shop.base_price(it) == it.price)
	var other = null
	for candidate in Shop.items():
		if not Shop.is_featured(candidate):
			other = candidate
			break
	_check("featured: other items cost their full price", Shop.price(other) == other.price and Shop.discount(other) == 0.0)
	wallet.earn(cut, &"test")
	_check("featured: buying it charges the discounted price", Shop.can_buy(it) and Shop.buy(it) and wallet.balance() == 0 and not Shop.can_buy(it))
	_check("featured: the day's selection does not refill after a purchase", _ids(Shop.featured()) == first)
	profile.load_profile()
	_check("featured: and is the same after a restart", _ids(Shop.featured()) == first)


func _ids(items: Array) -> Array:
	var out := []
	for it in items:
		out.append(String(it.id))
	return out


# --- contracts ---------------------------------------------------------------------

func _contracts() -> void:
	_fresh_profile()
	var hand: Array = Board.active()
	var ids := []
	for entry in hand:
		ids.append(String(entry["id"]))
	_check("contracts: a new profile is dealt the three easiest", ids == ["c_pop", "c_waves", "c_headshots"], str(ids))
	_check("contracts: kills count towards 'Pop 100 zombies'", Board.record(&"kills", 60).is_empty() and Board.progress(hand[0]) == 60)
	var done: Array = Board.record(&"kills", 60)
	_check("contracts: reaching the goal completes it once", done.size() == 1 and Board.is_done(hand[0]) and Board.record(&"kills", 500).is_empty() and Board.completed_count() == 1)
	_check("contracts: a finished contract stays on the board until the run ends", Board.active().size() == 3)
	var dealt: Array = Board.roll_over()
	var after := []
	for entry in Board.active():
		after.append(String(entry["id"]))
	_check("contracts: roll-over replaces it with a different one", dealt.size() == 1 and after.size() == 3 and not after.has("c_pop") and after.has("c_waves"), str(after))
	var worst := 0
	var duplicates := false
	for i in 60:
		for entry in Board.active():
			Board.record(Board.template(entry).stat, 100000, StringName(String(entry["weapon"])))
		Board.roll_over()
		var now := {}
		for entry in Board.active():
			duplicates = duplicates or now.has(entry["id"])
			now[entry["id"]] = true
		worst = maxi(worst, Board.active().size())
	_check("contracts: after 60 rounds there are still exactly three, never two of a kind", worst == 3 and Board.active().size() == 3 and not duplicates)
	var pay := 0
	for template in Board.templates():
		pay += template.sparks
	print("[probe]       %d contract templates, %d Sparks on average" % [Board.templates().size(), pay / maxi(1, Board.templates().size())])


# --- migration ---------------------------------------------------------------------

func _migration() -> void:
	for name in ["legacy_early", "legacy_level9", "legacy_mid", "legacy_max"]:
		var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("%s/%s.expected.json" % [FIXTURES, name]))
		var f := FileAccess.open(SCRATCH, FileAccess.WRITE)
		f.store_string(FileAccess.get_file_as_string("%s/%s.json" % [FIXTURES, name]))
		f.close()
		profile.load_profile()
		var xp_before: int = progression.xp()
		Legacy.apply_if_pending()
		var lost := []
		var owned := 0
		for it in game_data.cosmetics():
			var has: bool = cosmetics.is_owned_anywhere(it)
			owned += 1 if has else 0
			if expected["owned"].has(String(it.id)) and not has:
				lost.append(String(it.id))
		var weapons_lost := []
		for id in expected["weapons"]:
			if not game_data.is_weapon_unlocked(game_data.weapon(StringName(id))):
				weapons_lost.append(id)
		var unequipped := []
		for key in expected["equipped"]:
			var parts := String(key).split("@")
			var worn = cosmetics.equipped(StringName(parts[0]), StringName(parts[1]) if parts.size() > 1 else &"")
			if worn == null or String(worn.id) != String(expected["equipped"][key]):
				unequipped.append(key)
		var report: Dictionary = profile.section("economy").get("legacy", {})
		_check("migration: %s keeps all %d cosmetics it owned (owns %d now)" % [name, expected["owned"].size(), owned], lost.is_empty(), str(lost))
		_check("migration: %s keeps its %d weapons and %d equipped items" % [name, expected["weapons"].size(), expected["equipped"].size()],
			weapons_lost.is_empty() and unequipped.is_empty(), "%s %s" % [weapons_lost, unequipped])
		_check("migration: %s level %d -> %d (XP %d -> %d), %d Sparks back pay" % [name, expected["level"], progression.level(), xp_before, progression.xp(), int(report.get("sparks", 0))],
			progression.xp() >= xp_before and wallet.balance() == int(report.get("sparks", -1)) and wallet.balance() > 0)
		var balance: int = wallet.balance()
		profile.load_profile()
		Legacy.apply_if_pending()
		_check("migration: %s is migrated once (saved as version %d)" % [name, profile.SAVE_VERSION], wallet.balance() == balance and not profile.section("economy").has("legacy_pending"))


# --- Level rewards moved to the Shop (MovedRewards) -------------------------------
func _moved_rewards() -> void:
	var moved = load("res://scripts/economy/moved_rewards.gd")
	for batch in moved.BATCHES:
		var items: Dictionary = moved.BATCHES[batch]
		var bad: Array = []
		for id in items:
			var it = cosmetics.item(id)
			if it == null or it.price <= 0 or it.requirement != null:
				bad.append(id)
		_check("moved: batch %s's %d items exist, sell in the Shop and need no level" % [batch, items.size()], bad.is_empty(), str(bad))
		_fresh_profile()
		_check("moved: batch %s grants nothing to a new profile" % batch, moved.apply(items).is_empty())
		_fresh_profile()
		progression.add_xp(progression.xp_for_level(30))
		var expect: Array = []
		for id in items:
			if int(items[id]) <= 30:
				expect.append(id)
		var kept: Array = moved.apply(items)
		var owned := kept.all(func(id) -> bool: return cosmetics.is_owned_anywhere(cosmetics.item(id)))
		_check("moved: batch %s keeps a level-30 save's %d earned items, once" % [batch, expect.size()],
			kept.size() == expect.size() and owned and moved.apply(items).is_empty(), "%s vs %s" % [kept, expect])


# --- update 24 gear ----------------------------------------------------------

func _gear() -> void:
	var rules = wallet.rules
	var bad_shop := []
	for id in GEAR_SHOP:
		var it = cosmetics.item(id)
		if it == null or it.price <= 0 or it.requirement != null or not rules.is_clean_price(it.price) or it.price < rules.price_for(it.rarity):
			bad_shop.append(id)
	_check("gear: %d update 24 items sell in the Shop on the price rule, with no requirement" % GEAR_SHOP.size(), bad_shop.is_empty(), str(bad_shop))
	_fresh_profile()
	var bad_earned := []
	for id in GEAR_EARNED:
		var it = cosmetics.item(id)
		if it == null or it.price != 0 or it.requirement == null or it.requirement.kind == 1 or cosmetics.is_for_sale(it) \
				or cosmetics.is_owned_anywhere(it):
			bad_earned.append(id)
	_check("gear: %d update 24 items are earned (never sold, no level), not owned by a new profile" % GEAR_EARNED.size(), bad_earned.is_empty(), str(bad_earned))
	progression.add_xp(progression.xp_for_level(progression.MAX_LEVEL))
	var leaked := GEAR_EARNED.filter(func(id) -> bool: return cosmetics.is_owned_anywhere(cosmetics.item(id)))
	_check("gear: reaching level %d alone unlocks none of them" % progression.MAX_LEVEL, leaked.is_empty(), str(leaked))
	_fresh_profile()
	_check("gear: every look is known to its renderer", _gear_unknown_looks().is_empty(), str(_gear_unknown_looks()))


## Update 24 items whose look (finish pattern, optic and reticle, charm model,
## kill effect, tracer style, glove pattern, banner style, decal art, cell
## pattern) the renderer does not know.
func _gear_unknown_looks() -> Array:
	var sights = load("res://scripts/weapons/sights/weapon_sights.gd")
	var looks = load("res://scripts/player/weapon_cosmetics.gd")
	var tracers = load("res://scripts/cosmetics/tracer_styles.gd")
	var effects = load("res://scripts/cosmetics/kill_effects.gd")
	var banners = load("res://scripts/cosmetics/banner_view.gd")
	var charms: Node = (load("res://art/models/cosmetic_charms.glb") as PackedScene).instantiate()
	var unknown := []
	for id in GEAR_SHOP + GEAR_EARNED:
		var it = cosmetics.item(id)
		var ok := true
		match String(it.slot):
			"weapon_finish": ok = ResourceLoader.exists(String(it.params.get("shader", ""))) and int(it.params["shader_params"]["pattern"]) <= 11
			"weapon_sight": ok = sights.OPTICS.has(String(it.params["optic"])) and sights.PATTERNS.has(String(it.params["reticle"]))
			"weapon_charm": ok = charms.find_child("Charm_" + String(it.params["charm"]), true, false) != null
			"kill_effect": ok = String(it.params["effect"]) in effects.EFFECTS
			"tracer": ok = tracers.PATTERNS.has(String(it.params["style"]))
			"gloves": ok = looks.PATTERNS.has(String(it.params["pattern"]))
			"banner": ok = int(it.params["style"]) >= banners.GEAR_FIRST
			"weapon_decal": ok = ResourceLoader.exists(String(it.params["art"]))
			"weapon_cell": ok = looks.CELL_FX.has(String(it.params["fx"]))
		if not ok:
			unknown.append(id)
	charms.free()
	return unknown


# --- the level cap of 100 (CapRaise, update 30) -------------------------------------

func _cap() -> void:
	var raise = load("res://scripts/economy/cap_raise.gd")
	var rules = progression.rules
	var top: int = progression.MAX_LEVEL
	_check("cap: the cap is 100; level 50 takes 558,600 XP, level 51 580,000, level 100 1,812,350",
		top == 100 and progression.xp_for_level(50) == 558600 and progression.xp_for_level(51) == 580000 and progression.xp_for_level(100) == 1812350,
		"%d: %d, %d, %d" % [top, progression.xp_for_level(50), progression.xp_for_level(51), progression.xp_for_level(100)])
	var moved := []
	for lvl in range(1, 50):
		if rules.level_cost(lvl) != 1800 + 400 * (lvl - 1):
			moved.append(lvl)
	_check("cap: no level below 50 costs one XP more or less than before the cap rose (1,800 + 400 a level)", moved.is_empty(), str(moved))
	_check("cap: from level 50 each level costs 150 XP more than the last (21,400, 21,550 ... 28,750 at 99)",
		[rules.level_cost(50), rules.level_cost(51), rules.level_cost(99)] == [21400, 21550, 28750],
		str([rules.level_cost(50), rules.level_cost(51), rules.level_cost(99)]))
	_check("cap: the level and its progress follow banked XP past 50 (1,000,000 XP is level 69)",
		progression.level_for_xp(1000000) == 69 and progression.level_for_xp(558599) == 49 and progression.level_for_xp(5001500) == 100
		and is_equal_approx(progression.progress_for_xp(580000 + 10775), 0.5) and progression.progress_for_xp(1812350) == 1.0)
	_check("cap: CapRaise's last step is the present cap", int(raise.STEPS[-1]["cap"]) == top)

	_fresh_profile()
	raise.apply_if_pending()
	_check("cap: a new profile is paid nothing, keeps no record and is offered no card",
		wallet.balance() == 0 and raise.record().is_empty() and not raise.wants_card() and raise.last_cap() == top)

	# A save at the old cap of 50 that banked XP up to level 60.
	_cap_save({"level_cap": 50, "xp": progression.xp_for_level(60)})
	var want := _cap_sparks(51, 60)
	raise.apply_if_pending()
	var rec: Dictionary = raise.record()
	_check("cap: a save that saw cap 50 and holds the XP of level 60 moves to 60 and is paid levels 51-60: 3,475 Tokens",
		progression.level() == 60 and want == 3475 and wallet.balance() == want and int(rec.get("from", 0)) == 50
		and int(rec.get("level_before", 0)) == 50 and int(rec.get("level", 0)) == 60 and int(rec.get("sparks", 0)) == want,
		"level %d, paid %d of %d, %s" % [progression.level(), wallet.balance(), want, rec])
	raise.apply_if_pending()
	raise.apply()
	raise.apply()
	_check("cap: asking again pays nothing (apply_if_pending once more, apply() twice)", wallet.balance() == want and wallet.lifetime_earned() == want, str(wallet.balance()))
	profile.load_profile()
	raise.apply_if_pending()
	raise.apply()
	_check("cap: nor after the game restarts", wallet.balance() == want and raise.last_cap() == top, str(wallet.balance()))
	var offered: bool = raise.wants_card()
	raise.mark_card_shown()
	var again: bool = raise.wants_card()
	profile.load_profile()
	_check("cap: the LEVEL CAP 100 card is offered to it once", offered and not again and not raise.wants_card())

	# A save from before update 12 (it never saw a cap): 40 straight to 100's rules.
	_cap_save({"xp": progression.xp_for_level(45)})
	want = _cap_sparks(41, 45)
	raise.apply_if_pending()
	rec = raise.record()
	var teacup = game_data.weapon(&"teacup_twister")
	_check("cap: a save from before the first rise with the XP of level 45 is paid levels 41-45 (1,425) and keeps the Teacup Twister",
		progression.level() == 45 and want == 1425 and wallet.balance() == want and int(rec.get("from", 0)) == 40
		and (rec.get("kept", []) as Array).has("teacup_twister") and game_data.is_weapon_unlocked(teacup) and not (rec.get("weapons", []) as Array).has("teacup_twister"),
		"paid %d of %d, %s" % [wallet.balance(), want, rec])
	raise.apply()
	_check("cap: and is paid once", wallet.balance() == want)

	# Below the old cap: nothing to pay, but the news is for it too.
	_cap_save({"level_cap": 50, "xp": progression.xp_for_level(30)})
	raise.apply_if_pending()
	_check("cap: a level-30 save is paid nothing and is offered the card",
		progression.level() == 30 and wallet.balance() == 0 and raise.wants_card() and int(raise.record().get("sparks", -1)) == 0)

	# Far more XP than the new cap needs.
	_cap_save({"level_cap": 50, "xp": 5001500})
	want = _cap_sparks(51, top)
	raise.apply_if_pending()
	raise.apply()
	_check("cap: a save with 5,001,500 XP moves to 100 and is paid levels 51-100: 22,375 Tokens, once",
		progression.level() == top and want == 22375 and wallet.balance() == want and progression.xp_to_next() == 0, "paid %d of %d" % [wallet.balance(), want])

	# A pre-economy save: CapRaise leaves it to LegacyGrant, which pays once.
	var f := FileAccess.open(SCRATCH, FileAccess.WRITE)
	f.store_string(FileAccess.get_file_as_string("%s/legacy_max.json" % FIXTURES))
	f.close()
	profile.load_profile()
	raise.apply_if_pending()
	var by_cap: int = wallet.balance()
	Legacy.apply_if_pending()
	var back_pay: int = wallet.balance()
	Legacy.apply()
	raise.apply()
	_check("cap: a pre-economy save is paid by LegacyGrant alone (level %d, %d Tokens), a second LegacyGrant.apply() pays nothing, and it is offered the card" % [progression.level(), back_pay],
		by_cap == 0 and back_pay > 0 and wallet.balance() == back_pay and int(raise.record().get("sparks", -1)) == 0 and raise.wants_card() and raise.last_cap() == top,
		"%d, %d, %d" % [by_cap, back_pay, wallet.balance()])
	_fresh_profile()


## The Tokens the level rule pays for levels `from`..`to`.
func _cap_sparks(from: int, to: int) -> int:
	var total := 0
	for lvl in range(from, to + 1):
		total += wallet.rules.level_sparks(lvl)
	return total


## Loads a version-3 save holding only this progression section.
func _cap_save(progress: Dictionary) -> void:
	var f := FileAccess.open(SCRATCH, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": profile.SAVE_VERSION, "sections": {"progression": progress}}))
	f.close()
	profile.load_profile()
