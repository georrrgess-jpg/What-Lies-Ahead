class_name RarityCode
extends RefCounted
## The Rarity Code: what each cosmetic rarity means, so a rarity is something
## a player can see and feel, not only a price (docs/ECONOMY.md "The Rarity
## Code"). Every item is held to it by tools/rarity_audit.gd
## (`python3 tools/dev/check.py rarity`).
##
##   Common     PAINT     a clean paint job: solid colours or a simple print. Still.
##   Rare       PATTERN   a printed pattern or a special material. Still.
##   Epic       ALIVE     something on it moves.
##   Legendary  REACTIVE  alive, and it answers your kills, and keeps a kill tally.
##   Mastery    EARNED    only earned by mastering a weapon; never sold.
##   Mythic     MYTHIC    everything above, plus an aura and the red-gold flow.
##
## Slots with a model the player looks at (finishes, cells, charms, sights,
## decals, gloves, operators) are measured from their params: motion() says
## what moves on an item, or "" when it is still. Kill effects, tracers and
## banners always move, so for them the ladder is scale (see SLOT_RULES).

## CosmeticItem.rarity_name() of each rarity.
const RARITY_NAMES := ["Common", "Rare", "Epic", "Legendary", "Mastery", "Mythic"]
## The word on a rarity's chip, by CosmeticItem.Rarity.
const WORDS := ["PAINT", "PATTERN", "ALIVE", "REACTIVE", "EARNED", "MYTHIC"]
## One line: what is true of every item of the rarity.
const MEANINGS := [
	"A clean paint job: solid colours or a simple print. Still.",
	"A printed pattern or a special material: chrome, pearl, glitter, wood. Still.",
	"Something on it moves: an animated pattern, a spinning charm, a pulsing cell, a moving reticle.",
	"Alive, and it answers your play: it flares on your kills and keeps a tally of them.",
	"Only earned by mastering a weapon. Never sold.",
	"Everything above, plus an aura and the Mythic red-gold flow wherever it is shown.",
]
## Why it costs what it costs (the Rarity Guide).
const PRICE_NOTES := [
	"250 Arcade Tokens in the Shop.",
	"750 Arcade Tokens: you pay for the pattern or the material.",
	"1,500 Arcade Tokens and up: you pay for the motion.",
	"3,000 Arcade Tokens and up: you pay for the reaction and the tally.",
	"Not for sale: mastery ranks only.",
	"The rarest prizes: Endless records, the top milestones and one Shop showpiece.",
]

## What makes an item each rarity, per slot: [common, rare, epic, legendary].
const SLOT_RULES := {
	"weapon_finish": ["Solid paint or a simple two-tone print", "A pattern or a special material (chrome, pearl, wood, glitter)", "An animated pattern, or a glint that sweeps across it", "Animated, and it flares across the weapon on your kills"],
	"weapon_cell": ["One steady colour", "A rich steady colour or two-tone glow", "The glow moves: it pulses, flickers, swirls or flows", "Alive, and it flares white-hot on your kills"],
	"weapon_charm": ["A trinket that swings", "A detailed trinket that swings", "Something on it turns or spins", "It turns, and it jolts on your kills"],
	"weapon_sight": ["A plain dot or cross", "A shaped or themed reticle", "The reticle moves: it turns, pings, orbits or breathes", "A moving reticle that flashes on your kills"],
	"weapon_decal": ["A plain sticker", "A printed picture or emblem", "A foil or glint slides across it", "Holographic, and it flashes on your kills"],
	"gloves": ["Plain or simple stripes", "A pattern or a special material", "The pattern or its light moves", "A living material that flares across your hands on kills"],
	"avatar": ["A plain outfit", "A patterned outfit", "Its sleeves move with light or pattern", "Special materials, and its hands flare on your kills"],
	"kill_effect": ["A simple pop", "A themed prop or pattern", "A multi-stage show", "A set piece with its own sound, and a kill tally"],
	"tracer": ["A simple line", "A themed trail", "A trail with a show of its own", "A set piece, and a kill tally"],
	"banner": ["A simple drifting pattern", "A themed scene", "A layered animated scene", "A showpiece scene, and a kill tally"],
	"title": ["Plain lettering", "Lettering in its rarity colour", "The lettering shimmers", "Gold foil lettering with a shine, and a kill tally"],
}

## Slots measured from their params (the rest move by nature: scale ladder).
const MEASURED := [&"weapon_finish", &"weapon_cell", &"weapon_charm", &"weapon_sight", &"weapon_decal", &"gloves", &"avatar"]
## Slots whose Legendary items react to a kill in game (RarityReaction).
const REACTIVE_SLOTS := [&"weapon_finish", &"weapon_cell", &"weapon_charm", &"weapon_sight", &"weapon_decal", &"gloves", &"avatar"]

## Finish shaders that draw one of several designs (`pattern`): only these
## patterns move (the others are still prints; a glint that only twinkles
## with the view is a material, not motion).
const PATTERN_MOTION := {
	"finish_s2_pattern": {12: "bubbles rise in the jukebox tubes"},
	"finish_gear": {0: "bubbles rise and the foam fizzes", 1: "fireflies drift and blink over the meadow", 2: "lightning wanders in the glass", 3: "the rings spin", 4: "the floss swirls"},
	"finish_city": {0: "embers breathe in the ash", 2: "the stripes scroll under a sweeping beacon", 3: "the neon tube flickers", 4: "the muzzle glows with heat", 5: "a pulse runs along the emergency strips", 6: "the light bar strobes red and blue"},
	"finish_world": {7: "the tin toy's lights blink and its gears turn", 8: "the bones glow and fade", 9: "the candle flickers in the carving"},
}
## Finish shaders with nothing that moves (all their designs are prints).
const STILL_SHADERS := ["finish_camo", "finish_crafted", "finish_graphic", "finish_textile", "skin_digicamo", "skin_comic"]
## What moves on the single-design animated finish shaders (others: "its pattern moves").
const SHADER_MOTION := {
	"skin_candy": "the stripes creep round the weapon", "skin_marble": "the veins drift through the stone",
	"finish_snowglobe": "snow drifts down inside the glass", "finish_aurora": "curtains of light ripple",
	"finish_biolume": "glowing plankton drifts", "finish_clockwork": "the gears turn", "finish_data_rain": "code rains down",
	"finish_equalizer": "the equalizer bars dance", "finish_fireworks": "fireworks burst across it",
	"finish_ghost_train": "carriage windows rush past", "finish_holo_tiger": "the holographic tiger prowls",
	"finish_hot_rod": "the flames lick back along it", "finish_insert_coin": "the arcade screen plays",
	"finish_jackpot": "the slot reels spin", "finish_kaleido": "the kaleidoscope turns", "finish_kintsugi": "the gold seams glow",
	"finish_koi_pond": "koi swim through the pond", "finish_lava_lamp": "wax blobs rise and fall",
	"finish_marquee": "the marquee bulbs chase", "finish_pinball": "the pinball plays the table",
	"finish_quicksilver": "liquid metal ripples", "finish_solar": "the sun's surface churns", "finish_sonar": "sonar pings sweep it",
	"finish_stained_glass": "light moves through the glass", "finish_storm": "lightning crawls through the clouds",
	"finish_teacups": "the teacups spin", "finish_thermal": "the heat map shifts", "finish_treasure_map": "the map draws itself",
	"finish_warp": "the stars stream past", "finish_last_light": "the last light burns and flows",
	"finish_celestial_midway": "the night sky turns and stars cross it", "skin_caustics": "water light ripples",
	"skin_circuit": "current runs through the circuits", "skin_frost": "frost creeps and glitters", "skin_galaxy": "the galaxy swirls",
	"skin_glitch": "the paint glitches", "skin_gold": "a shine rolls across the gold", "skin_holo_foil": "the holo foil shifts",
	"skin_hologram": "the hologram flickers and scans", "skin_lava": "lava flows through the cracks", "skin_wireframe": "the wireframe scans",
	"mastery_gold": "a shine rolls across the gold", "mastery_diamond": "the facets sparkle and turn", "mastery_prismatic": "the colours flow",
}
## Words that tell a player what moves (an Epic or better description says one).
const MOTION_WORDS := ["move", "spin", "turn", "drift", "swirl", "pulse", "puls", "flow", "flicker", "rise", "rising", "fall",
	"ripple", "crawl", "run", "sweep", "roll", "shimmer", "sparkl", "twinkl", "flash", "beat", "breath", "wave", "chase", "cycl",
	"march", "scroll", "blink", "glint", "shift", "dance", "orbit", "ping", "swim", "creep", "flare", "burst", "fizz", "bubbl",
	"stream", "rain", "flutter", "twirl", "rush", "churn", "boil", "glow", "strob", "wander", "slide", "bob", "spark", "scan",
	"animat", "alive", "tick", "beam", "shine", "dart", "circl", "loop", "travel", "chas", "streak", "racing", "round and round",
	"rippl", "danc", "bloom", "lick", "climb", "stutter", "chomp", "jump", "flick", "throb", "swing", "sway", "wink", "step"]
## Animated cell modes (CellGlow) and moving cell patterns (cell_fx).
const CELL_ANIMATE := {
	"rainbow": "the glow cycles through the rainbow", "pulse": "the glow pulses between its colours",
	"flicker": "the glow flickers like failing neon", "countdown": "it blinks faster and faster to a white flash",
	"steps": "the glow steps through its colours", "gradient": "the glow flows through its colours", "lubdub": "the glow beats like a heart",
}
const CELL_FX := {
	"bubbles": "bubbles rise in the cell", "lava": "lava blobs rise and fall", "stripes": "the stripes turn like a barber pole",
	"rainbow": "a rainbow road streams through it", "siren": "a siren light turns", "scan": "a scan line sweeps",
	"sparkle": "sparkles twinkle in the glow", "caustics": "water light ripples", "slosh": "the liquid sloshes",
	"warp": "stars stream past", "plasma": "plasma swirls", "snow": "snow falls in the cell", "chase": "the bulbs chase",
	"pixels": "pixels glitch", "arcs": "arcs of lightning crawl", "curtains": "aurora curtains ripple", "arcade": "the arcade screen plays",
	"kintsugi": "gold seams glow", "koi": "koi swim round the cell", "fireflies": "fireflies drift and blink",
	"hypno": "the spiral turns", "orbit": "electrons orbit the core", "cotton": "the floss swirls",
}
## Sight reticles that move on their own (sight_reticle.gdshaderinc).
const RETICLE_MOTION := {
	"radar": "the radar sweep turns", "spiral": "the spiral turns", "sonar": "a sonar ping spreads",
	"orbit": "two moons orbit the dot", "brackets": "the brackets breathe in and out",
}
## params.reticle_motion (WeaponSights: the lens moves any reticle).
const RETICLE_MOVES := {
	"breathe": "the reticle breathes and glows", "turn": "the reticle turns slowly", "glint": "a glint runs across the reticle",
}

static var _moving_shaders := {}


## The rarity's word for the chip ("ALIVE").
static func word(r: int) -> String:
	return WORDS[r] if r >= 0 and r < WORDS.size() else ""


## "EPIC · ALIVE".
static func chip_text(r: int) -> String:
	var rarity_name := CosmeticItem.rarity_name(r).to_upper()
	return rarity_name if word(r) == rarity_name else "%s  ·  %s" % [rarity_name, word(r)]


## What moves on `it`, as a short phrase ("the floss swirls"), or "" when it is still.
static func motion(it: CosmeticItem) -> String:
	var p := it.params
	match String(it.slot):
		"weapon_finish":
			return _finish_motion(it)
		"weapon_cell":
			if p.has("fx"):
				return String(CELL_FX.get(String(p["fx"]), "a pattern moves in the glow"))
			if p.has("animate"):
				return String(CELL_ANIMATE.get(String(p["animate"]), "the glow moves"))
		"weapon_charm":
			if float(p.get("spin", 0.0)) > 0.0:
				return "its %s spins" % _charm_spinner(String(p.get("charm", "")))
			if float(p.get("twirl", 0.0)) > 0.0:
				return "it twirls on its ring"
		"weapon_sight":
			if p.has("reticle_motion"):
				return String(RETICLE_MOVES.get(String(p["reticle_motion"]), "the reticle moves"))
			return String(RETICLE_MOTION.get(String(p.get("reticle", "")), ""))
		"weapon_decal":
			if p.get("foil", false):
				return "a rainbow foil sheen slides across it"
			if p.has("shader") and _shader_moves(String(p["shader"])):
				return "a glint sweeps across the sticker" if String(p["shader"]).ends_with("decal_glint.gdshader") else "a holographic shine slides across it"
		"gloves", "avatar":
			if p.has("shader") and _shader_moves(String(p["shader"])):
				return String(SHADER_MOTION.get(String(p["shader"]).get_file().get_basename(), "the material shimmers"))
			if float(p.get("flow", 0.0)) > 0.0:
				return "light runs along the sleeves"
			if String(p.get("pattern", "")) == "flames":
				return "the flames flicker up the sleeves"
		"kill_effect":
			return "it plays on every kill"
		"tracer":
			return "it streaks behind every shot"
		"banner":
			return "the banner is animated"
		"title":
			return "the lettering shimmers" if it.rarity >= CosmeticItem.Rarity.EPIC else ""
	return ""


static func _finish_motion(it: CosmeticItem) -> String:
	var p := it.params
	if p.has("sheen"):
		return String(p.get("sheen_text", "a glint sweeps across it"))
	if not p.has("shader"):
		return ""
	var shader_name := String(p["shader"]).get_file().get_basename()
	var sp: Dictionary = p.get("shader_params", {})
	if PATTERN_MOTION.has(shader_name):
		return String(PATTERN_MOTION[shader_name].get(int(sp.get("pattern", 0)), ""))
	if shader_name in STILL_SHADERS:
		return ""
	for knob in ["speed", "drift", "fall"]:
		if sp.has(knob) and is_zero_approx(float(sp[knob])):
			return ""
	if not _shader_moves(String(p["shader"])):
		return ""
	return String(SHADER_MOTION.get(shader_name, "its pattern moves"))


## The part of a spinning charm that turns, for the signboard line.
static func _charm_spinner(charm: String) -> String:
	match charm:
		"Pinwheel": return "pinwheel"
		"LavaLamp": return "lamp"
		"Carousel": return "carousel"
		"DiscoBall": return "mirror ball"
		"FerrisWheel": return "wheel"
		"Ufo": return "saucer"
		"Teacup": return "cup"
	return "top"


## True when a shader's code reads TIME (cached).
static func _shader_moves(path: String) -> bool:
	if not _moving_shaders.has(path):
		var sh := load(path) as Shader
		var code := sh.code if sh else ""
		_moving_shaders[path] = code.contains("TIME")
	return _moving_shaders[path]


## True when a finish is a special material or a printed pattern (the Rare bar).
static func is_special(it: CosmeticItem) -> bool:
	var p := it.params
	return p.has("shader") or p.has("sheen") or float(p.get("metallic", 0.0)) >= 0.5 or float(p.get("roughness", 0.45)) >= 0.8


## How a Legendary (or Mythic) item answers a kill in game, "" if it does not:
## "pulse" (the finish's own shader reaction), "shimmer" (a gold sweep across the
## weapon or the hands), "flare" (a cell), "jolt" (a charm), "flash" (a sight or a
## decal); kill effects and tracers are the reaction themselves ("show").
static func reaction(it: CosmeticItem) -> String:
	match String(it.slot):
		"weapon_finish":
			return "pulse" if it.params.get("pulse", false) else "shimmer"
		"gloves", "avatar":
			return "shimmer"
		"weapon_cell":
			return "flare"
		"weapon_charm":
			return "jolt"
		"weapon_sight", "weapon_decal":
			return "flash"
		"kill_effect", "tracer":
			return "show"
	return ""


## True for items that keep a kill tally (KillTally): Legendary and Mythic.
static func keeps_tally(it: CosmeticItem) -> bool:
	return it != null and (it.rarity == CosmeticItem.Rarity.LEGENDARY or it.rarity == CosmeticItem.Rarity.MYTHIC)


## True when the item's Legendary reaction plays on the weapon or the hands.
static func reacts(it: CosmeticItem) -> bool:
	return keeps_tally(it) and it.slot in REACTIVE_SLOTS


## The signboard line: what this item does for its rarity
## ("ALIVE: the floss swirls"; "REACTIVE: flares on your kills · 1,284 kills").
static func does_line(it: CosmeticItem, kills := -1) -> String:
	var r := int(it.rarity)
	var measured := it.slot in MEASURED
	var rule := slot_rule(it.slot, r)
	match r:
		CosmeticItem.Rarity.COMMON:
			return "PAINT: %s" % ("a clean paint job, still" if measured else rule)
		CosmeticItem.Rarity.RARE:
			if not measured:
				return "PATTERN: %s" % rule
			var material := it.slot == &"weapon_finish" and not it.params.has("pattern") and not it.params.has("shader")
			return "PATTERN: %s" % ("a special material, still" if material else "a printed pattern, still")
		CosmeticItem.Rarity.EPIC:
			var moves := motion(it)
			return "ALIVE: %s" % (moves if measured and moves != "" else rule)
		CosmeticItem.Rarity.MASTERY:
			return "EARNED: a mastery reward, never sold"
	var line := "%s: %s" % [word(r), _reaction_text(it)]
	if kills >= 0:
		line += "  ·  %s kills" % thousands(kills)
	return line


## The slot's rule for a rarity, lower-cased for a line ("a layered animated scene").
static func slot_rule(slot: StringName, r: int) -> String:
	var rules: Array = SLOT_RULES.get(String(slot), [])
	if r < 0 or r >= rules.size():
		return MEANINGS[r].to_lower() if r >= 0 and r < MEANINGS.size() else ""
	var s: String = rules[r]
	return s.substr(0, 1).to_lower() + s.substr(1)


static func _reaction_text(it: CosmeticItem) -> String:
	match reaction(it):
		"pulse": return "flares on your kills"
		"shimmer": return "a gold shine sweeps it on your kills" if it.slot == &"weapon_finish" else "a gold shine sweeps your hands on kills"
		"flare": return "flares white-hot on your kills"
		"jolt": return "jolts on your kills"
		"flash": return "flashes on your kills"
		"show": return "plays on every kill it makes"
	return "keeps a tally of your kills"


## 1284 -> "1,284".
static func thousands(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


## Every way `it` breaks the code (empty when it keeps it).
static func violations(it: CosmeticItem) -> Array[String]:
	var out: Array[String] = []
	var r := int(it.rarity)
	var measured := it.slot in MEASURED
	var moves := motion(it) != ""
	var desc := it.description.strip_edges()
	if desc.length() < 12:
		out.append("no description")
	match r:
		CosmeticItem.Rarity.COMMON, CosmeticItem.Rarity.RARE:
			if measured and moves:
				out.append("%s but it moves (%s)" % [CosmeticItem.rarity_name(r), motion(it)])
			if it.slot == &"weapon_finish" and r == CosmeticItem.Rarity.COMMON and float(it.params.get("metallic", 0.0)) >= 0.8:
				out.append("Common but chrome (metallic %.2f)" % float(it.params["metallic"]))
			if it.slot == &"weapon_finish" and r == CosmeticItem.Rarity.RARE and not is_special(it):
				out.append("Rare but a plain paint job (no pattern, no special material)")
		CosmeticItem.Rarity.EPIC, CosmeticItem.Rarity.LEGENDARY, CosmeticItem.Rarity.MYTHIC:
			if measured and not moves:
				out.append("%s but nothing on it moves" % CosmeticItem.rarity_name(r))
			if measured and moves and not _says_motion(desc):
				out.append("the description does not say what moves")
			if r != CosmeticItem.Rarity.EPIC and it.slot in REACTIVE_SLOTS and reaction(it) == "":
				out.append("no kill reaction")
		CosmeticItem.Rarity.MASTERY:
			if it.price > 0:
				out.append("a Mastery item for sale")
	return out


static func _says_motion(desc: String) -> bool:
	var low := desc.to_lower()
	for w: String in MOTION_WORDS:
		if low.contains(w):
			return true
	return false
