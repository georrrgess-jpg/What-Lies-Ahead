class_name AscensionPlaque
extends Node
## The Ascension plaque (docs/ASCENSION.md): while a weapon that holds stars
## is inspected, a small gold-rimmed plate floats above it with its stars,
## its billing and its lifetime kills. Added to the weapon model by
## WeaponCosmetics.apply (attach()), next to RarityReaction, above whose kill
## tally it sits. In menus nothing inspects, so it does nothing there. The
## plate is drawn into a small viewport, once each time an inspect begins.

const SIZE := Vector2i(340, 124)
## Size of one plate pixel (a fixed-size sprite: the plate stays about a
## sixth of the screen wide however the weapon turns).
const PIXEL := 0.005
## Plate pixels between the anchor and the plate's lower edge: clear of the
## weapon, and of RarityReaction's tally line when the weapon shows one.
const LIFT := 8.0
const LIFT_OVER_TALLY := 48.0
const STAR_SIZE := 34.0

## The weapon whose stars it shows.
var weapon_id: StringName
var _sprite: Sprite3D
var _viewport: SubViewport
var _stars: StarRow
var _billing: Label
var _kills: Label
var _showing := false


## Adds the plaque to `model` when `weapon` holds a star (replacing an older one).
static func attach(model: Node3D, weapon: WeaponData) -> void:
	var old := model.find_child("AscensionPlaque", true, false)
	if old:
		old.free()
	if weapon == null or Mastery.stars(weapon.id) <= 0:
		return
	var node := AscensionPlaque.new()
	node.name = "AscensionPlaque"
	node.weapon_id = weapon.id
	model.add_child(node)


func _ready() -> void:
	# Only a first-person view inspects.
	set_process(_view() != null)


func _process(_delta: float) -> void:
	var view := _view()
	var weight := view.inspect_weight() if view else 0.0
	if weight <= 0.01:
		if _sprite:
			_sprite.visible = false
		_showing = false
		return
	if _sprite == null:
		_build()
	if not _showing:
		_showing = true
		_refresh()
	_sprite.visible = true
	_sprite.modulate.a = clampf(weight * 1.4 - 0.2, 0.0, 1.0)


## The plate's text as it stands now, drawn once.
func _refresh() -> void:
	_stars.set_weapon(weapon_id)
	var great := Mastery.is_all_time_great(weapon_id)
	_billing.text = (Mastery.ALL_TIME_GREAT if great else Mastery.billing(Mastery.stars(weapon_id))).to_upper()
	_kills.text = "%s KILLS" % ProgStyle.num(Mastery.kills(weapon_id))
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


## Builds the plate (a small viewport drawn once) and the sprite that
## carries it above the weapon.
func _build() -> void:
	var model := get_parent() as Node3D
	_viewport = SubViewport.new()
	_viewport.size = SIZE
	_viewport.transparent_bg = true
	_viewport.disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	var plate := PanelContainer.new()
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plate.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.INK, 0.9), StarRow.gold(), 18, 4, 8))
	_viewport.add_child(plate)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", -2)
	plate.add_child(col)
	_stars = StarRow.make(STAR_SIZE)
	_stars.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# A still picture: the plate is drawn once, so nothing on it animates.
	_stars.process_mode = Node.PROCESS_MODE_DISABLED
	col.add_child(_stars)
	_billing = UiKit.label("", 28, StarRow.gold(), true)
	_billing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_billing)
	_kills = UiKit.label("", 20, UiKit.CREAM, true)
	_kills.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_kills)
	# Above the weapon's body (the Shell), towards the muzzle: where
	# RarityReaction puts its tally line, which this sits over.
	var shell := model.find_child("Shell", true, false) as MeshInstance3D
	var box := WeaponCosmetics.to_model(model, shell) * shell.mesh.get_aabb() if shell else AABB(Vector3.ZERO, Vector3.ONE * 0.1)
	_sprite = Sprite3D.new()
	_sprite.name = "AscensionPlate"
	_sprite.texture = _viewport.get_texture()
	_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sprite.no_depth_test = true
	_sprite.fixed_size = true
	_sprite.shaded = false
	_sprite.pixel_size = PIXEL
	_sprite.render_priority = 10
	var reaction := model.find_child("RarityReaction", true, false) as RarityReaction
	var lift := LIFT_OVER_TALLY if reaction and not reaction.tallied.is_empty() else LIFT
	_sprite.offset = Vector2(0.0, SIZE.y * 0.5 + lift)
	_sprite.position = Vector3(box.get_center().x, box.end.y + box.size.y * 0.15, box.get_center().z - box.size.z * 0.15)
	model.add_child(_sprite)


## The weapon view this plaque's model hangs in, or null in a showroom.
func _view() -> WeaponView:
	var n := get_parent()
	while n:
		if n is WeaponView:
			return n
		n = n.get_parent()
	return null
