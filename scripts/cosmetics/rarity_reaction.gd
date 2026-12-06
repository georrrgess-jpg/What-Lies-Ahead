class_name RarityReaction
extends Node
## A Legendary (or Mythic) cosmetic answering a kill made with the weapon
## wearing it (the Rarity Code's REACTIVE, scripts/cosmetics/rarity_code.gd):
##   finish  a gold shine sweeps the weapon from the grip to the muzzle with a
##           flash (a finish with its own shader reaction, params.pulse, has
##           FinishPulse instead)
##   gloves / operator  the same sweep across the hands and forearms
##   cell    the glow flares white-hot and settles
##   charm   it jolts: a kick, a quick turn and a pop (WeaponCharm.jolt)
##   sight   the reticle flashes (the lens shader's `flare`)
##   decal   the sticker flashes
## While the weapon is inspected it also shows the kill tally of the
## weapon's Legendary pieces on a small gold plate beside it (KillTally).
## Added to the weapon model by WeaponCosmetics.apply (attach()); in menus no
## kills come, so it only waits. Settings "Reduce motion" turns the reactions
## off (and holds the passive sheens still); the tally keeps counting.

const SWEEP_TIME := 0.6
const FLASH_TIME := 0.16
const FLARE_TIME := 0.55

## The weapon whose kills it answers.
var weapon_id: StringName
## The Legendary items on this weapon (and its arms) that keep a tally.
var tallied: Array[CosmeticItem] = []
var _weapon_parts: Array[MeshInstance3D] = []
var _arm_parts: Array[MeshInstance3D] = []
var _decal_parts: Array[MeshInstance3D] = []
var _cell := false
var _charm := false
var _sight := false
var _sweeps: Array = []      # [material, meshes, time left, from (model space), to]
var _flare := 0.0
var _flare_mats: Array = []  # [StandardMaterial3D, energy, albedo]
var _plate: Label3D
var _shown := 0


## Adds the reaction node to `model` when its loadout holds a Legendary or
## Mythic piece (replacing an older one); also keeps the passive rarity
## passes in step with "Reduce motion".
static func attach(model: Node3D, weapon: WeaponData, loadout: Dictionary) -> void:
	RarityFx.hold_still(Settings.reduce_motion())
	var old := model.find_child("RarityReaction", true, false)
	if old:
		old.free()
	var node := RarityReaction.new()
	node.name = "RarityReaction"
	node.weapon_id = weapon.id if weapon else &""
	var finish: CosmeticItem = loadout.get("finish")
	var arms: CosmeticItem = loadout.get("arms")
	var any := false
	for key in ["finish", "cell", "decal", "charm", "sight", "arms"]:
		var it: CosmeticItem = loadout.get(key)
		if it and RarityCode.reacts(it):
			any = true
			node.tallied.append(it)
	if not any:
		node.free()
		return
	node._cell = _reacts(loadout.get("cell"))
	node._charm = _reacts(loadout.get("charm"))
	node._sight = _reacts(loadout.get("sight"))
	var finish_sweep := _reacts(finish) and RarityCode.reaction(finish) == "shimmer"
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or String(mi.name).ends_with("Holo"):
			continue
		if String(mi.name) == "DecalSkin" and _reacts(loadout.get("decal")):
			node._decal_parts.append(mi)
			continue
		var names := _surface_names(mi)
		if _reacts(arms) and ("Glove" in names or "Sleeve" in names):
			node._arm_parts.append(mi)
		elif finish_sweep and ("Shell" in names or "Trim" in names):
			node._weapon_parts.append(mi)
	model.add_child(node)


static func _reacts(it: Variant) -> bool:
	return it is CosmeticItem and RarityCode.reacts(it)


static func _surface_names(mi: MeshInstance3D) -> Array[String]:
	var out: Array[String] = []
	for i in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(i)
		if m:
			out.append(String(m.resource_name))
	return out


func _ready() -> void:
	Events.enemy_killed.connect(_on_enemy_killed)
	set_process(true)


func _exit_tree() -> void:
	for s in _sweeps:
		for mi: MeshInstance3D in s[1]:
			if is_instance_valid(mi):
				mi.material_overlay = null
	_sweeps.clear()
	_restore_cell()


func _on_enemy_killed(_enemy: Node, by_weapon: StringName, _headshot: bool, _points: int) -> void:
	# "Reduce motion": no reaction at all (the tally still counts).
	if by_weapon != weapon_id or not _on_screen() or Settings.reduce_motion():
		return
	if _charm:
		var charm := get_parent().find_child("WeaponCharm", true, false) as WeaponCharm
		if charm:
			charm.jolt()
	if not _weapon_parts.is_empty():
		_sweep(_weapon_parts)
	if not _arm_parts.is_empty():
		_sweep(_arm_parts)
	if not _decal_parts.is_empty():
		_sweep(_decal_parts)
	if _cell:
		_start_flare()
	if _sight:
		_flare = FLARE_TIME


## Starts a gold sweep over `parts`, from the back of their bounds to the front.
func _sweep(parts: Array[MeshInstance3D]) -> void:
	var model := get_parent() as Node3D
	var box := AABB()
	var first := true
	for mi in parts:
		var part := WeaponCosmetics.to_model(model, mi) * mi.mesh.get_aabb()
		box = part if first else box.merge(part)
		first = false
	var m := RarityFx.reaction_material()
	for mi in parts:
		mi.material_overlay = m
	var c := box.get_center()
	_sweeps.append([m, parts, SWEEP_TIME, Vector3(c.x, c.y, box.end.z), Vector3(c.x, c.y, box.position.z)])


func _start_flare() -> void:
	_restore_cell()
	for mi: MeshInstance3D in get_parent().find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or String(mi.name).ends_with("Holo"):
			continue
		for i in mi.mesh.get_surface_count():
			var base := mi.mesh.surface_get_material(i)
			var m := mi.get_surface_override_material(i) as StandardMaterial3D
			if base and base.resource_name == "Cell" and m:
				_flare_mats.append([m, m.emission_energy_multiplier])
	_flare = FLARE_TIME


func _restore_cell() -> void:
	for e in _flare_mats:
		(e[0] as StandardMaterial3D).emission_energy_multiplier = e[1]
	_flare_mats.clear()


func _process(delta: float) -> void:
	var model := get_parent() as Node3D
	var xf := model.global_transform
	for i in range(_sweeps.size() - 1, -1, -1):
		var s: Array = _sweeps[i]
		s[2] = float(s[2]) - delta
		var m: ShaderMaterial = s[0]
		var k := 1.0 - maxf(float(s[2]), 0.0) / SWEEP_TIME
		m.set_shader_parameter("sweep", k * 1.25 - 0.1)
		m.set_shader_parameter("flash", clampf(1.0 - k * SWEEP_TIME / FLASH_TIME, 0.0, 1.0) * 0.6)
		m.set_shader_parameter("strength", 1.6 * (1.0 - k * k))
		m.set_shader_parameter("sweep_from", xf * (s[3] as Vector3))
		m.set_shader_parameter("sweep_to", xf * (s[4] as Vector3))
		if float(s[2]) <= 0.0:
			for mi: MeshInstance3D in s[1]:
				if is_instance_valid(mi) and mi.material_overlay == m:
					mi.material_overlay = null
			_sweeps.remove_at(i)
	if _flare > 0.0:
		_flare = maxf(_flare - delta, 0.0)
		var k := _flare / FLARE_TIME
		var boost := 1.0 + 3.0 * k * k
		for e in _flare_mats:
			(e[0] as StandardMaterial3D).emission_energy_multiplier = float(e[1]) * boost
		_set_lens_flare(k)
		if _flare <= 0.0:
			_restore_cell()
	_update_plate()


## A Legendary sight's lens flashes (k 0-1).
func _set_lens_flare(k: float) -> void:
	if not _sight:
		return
	for mi: MeshInstance3D in get_parent().find_children("*", "MeshInstance3D", true, false):
		for i in mi.get_surface_override_material_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			if m and m.shader and m.shader.resource_path == WeaponSights.LENS_SHADER:
				m.set_shader_parameter("flare", k)


# --- the tally plate (inspect) -------------------------------------------------

## Shows the kill tally beside the weapon while it is inspected (only in a
## WeaponView: menus have no inspect).
func _update_plate() -> void:
	var view := _view()
	var weight := view.inspect_weight() if view else 0.0
	if weight <= 0.01:
		if _plate:
			_plate.visible = false
		return
	if _plate == null:
		_plate = _make_plate()
	var total := 0
	for it in tallied:
		total = maxi(total, KillTally.kills(it))
	if total != _shown or _plate.text == "":
		_shown = total
		_plate.text = "✦ %s KILLS ✦" % RarityCode.thousands(total)
	_plate.visible = true
	_plate.modulate.a = clampf(weight * 1.4 - 0.2, 0.0, 1.0)
	_plate.outline_modulate.a = _plate.modulate.a


func _make_plate() -> Label3D:
	var model := get_parent() as Node3D
	# Just above the weapon's body (the Shell), towards the muzzle.
	var shell := model.find_child("Shell", true, false) as MeshInstance3D
	var box := WeaponCosmetics.to_model(model, shell) * shell.mesh.get_aabb() if shell else AABB(Vector3.ZERO, Vector3.ONE * 0.1)
	var l := Label3D.new()
	l.name = "TallyPlate"
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.0045
	l.font_size = 40
	l.outline_size = 14
	l.font = UiKit.display_font()
	l.modulate = Color("ffd36b")
	l.outline_modulate = Color(0.16, 0.06, 0.0)
	l.render_priority = 10
	l.position = Vector3(box.get_center().x, box.end.y + box.size.y * 0.15, box.get_center().z - box.size.z * 0.15)
	model.add_child(l)
	return l


func _view() -> WeaponView:
	var n := get_parent()
	while n:
		if n is WeaponView:
			return n
		n = n.get_parent()
	return null


## Whether the model this node dresses is shown (not a holstered weapon).
func _on_screen() -> bool:
	var model := get_parent() as Node3D
	return model != null and model.is_visible_in_tree()
