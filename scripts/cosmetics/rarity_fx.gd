class_name RarityFx
extends RefCounted
## The light passes that make the Rarity Code visible on a model
## (art/shaders/rarity_sheen.gdshader, see scripts/cosmetics/rarity_code.gd):
##   - an Epic finish that is a still print wears params.sheen (a colour): a
##     glint that sweeps along the weapon every few seconds;
##   - an arm look (gloves, operator) with params.flow (a speed) has bands of
##     light running along its sleeves, in its accent colour (or flow_color);
##   - reaction_material() is the gold sweep of a Legendary item's kill
##     reaction (RarityReaction).
## WeaponCosmetics adds the passes when it builds a material, so the Locker,
## the Shop and the game all show the same thing.

const SHADER := "res://art/shaders/rarity_sheen.gdshader"
## The kill reaction's colour: the Legendary rarity gold, a little paler.
const REACTION_GOLD := Color("ffd36b")

static var _passes := {}


## Adds a finish's sheen pass to its material (`m`, shared by every weapon
## wearing the finish). Nothing for finishes without params.sheen.
static func dress_finish(m: Material, finish: CosmeticItem) -> void:
	if m == null or not finish.params.has("sheen"):
		return
	m.next_pass = _pass("sheen|" + String(finish.id), Color(String(finish.params["sheen"])), 1.6, 0.05, 0.22, 2.5, 0.75)


## Adds an arm look's flowing light to one of its arm materials.
static func dress_arm(m: Material, look: CosmeticItem, mat_name: String) -> void:
	var flow := float(look.params.get("flow", 0.0))
	if m == null or flow <= 0.0 or mat_name == "GloveTip":
		return
	var tint := Color(String(look.params["flow_color"])) if look.params.has("flow_color") else look.color(4, Color.WHITE)
	m.next_pass = _pass("flow|" + String(look.id), tint, 5.0, 0.12, 0.5 * flow, 1.2, 0.55)


static func _pass(key: String, tint: Color, density: float, width: float, speed: float, gap: float, strength: float) -> ShaderMaterial:
	if not _passes.has(key):
		var m := ShaderMaterial.new()
		m.shader = WeaponCosmetics.shader(SHADER)
		m.render_priority = 1
		m.set_shader_parameter("color", tint)
		m.set_shader_parameter("density", density)
		m.set_shader_parameter("width", width)
		m.set_shader_parameter("speed", speed)
		m.set_shader_parameter("gap", gap)
		m.set_shader_parameter("strength", strength)
		_passes[key] = m
	return _passes[key]


## A fresh material for one kill reaction sweep (not shared: its uniforms move).
static func reaction_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WeaponCosmetics.shader(SHADER)
	m.render_priority = 2
	m.set_shader_parameter("color", REACTION_GOLD)
	m.set_shader_parameter("strength", 1.6)
	m.set_shader_parameter("sweep", 0.0)
	return m


## Holds every passive pass still while Settings "Reduce motion" is on.
static func hold_still(still: bool) -> void:
	for key in _passes:
		(_passes[key] as ShaderMaterial).set_shader_parameter("still", 1.0 if still else 0.0)


const TITLE_SHADER := "res://art/shaders/ui_title_shimmer.gdshader"
static var _title_materials := {}


## Gives a title's lettering (`label`) its rarity treatment: Epic shimmers,
## Legendary is gold foil that shimmers; other rarities (and Mythic, which
## MythicFx dresses) are left as they are.
static func dress_title(label: CanvasItem, title: CosmeticItem) -> void:
	var r := int(title.rarity) if title else -1
	if r != CosmeticItem.Rarity.EPIC and r != CosmeticItem.Rarity.LEGENDARY:
		for m in _title_materials.values():
			if label.material == m:
				label.material = null
		return
	if not _title_materials.has(r):
		var m := ShaderMaterial.new()
		m.shader = load(TITLE_SHADER)
		m.set_shader_parameter("foil", 1.0 if r == CosmeticItem.Rarity.LEGENDARY else 0.0)
		_title_materials[r] = m
	var mat: ShaderMaterial = _title_materials[r]
	mat.set_shader_parameter("still", 1.0 if Settings.reduce_motion() else 0.0)
	label.material = mat
