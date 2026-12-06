class_name SightPreview
extends Control
## The view through a sight, drawn for menus: its window in a lit metal bezel,
## a soft backdrop behind coated glass with vignetting and reflections, and its
## reticle in the middle (the same patterns as the lens in game;
## art/shaders/sight_preview.gdshader). The bezel wears the rarity: dark
## housing for Common and Rare, chrome for Epic, gold from Legendary; Epic and
## above move gently (the glass sheen drifts, the reticle breathes) unless
## Reduce motion is on. Iron sights are a glossy notch and post over the
## out-of-focus view. Give it a size and an item:
##
##   var preview := SightPreview.new()
##   preview.custom_minimum_size = Vector2(220, 160)
##   preview.item = Cosmetics.item(&"sight_holo_ring")

const SHADER := "res://art/shaders/sight_preview.gdshader"
const IRON := Color(0.2, 0.16, 0.33)
## Bezel colours by rarity tier (Common, Rare, Epic, Legendary and up).
const BEZELS := [Color(0.2, 0.16, 0.33), Color(0.26, 0.22, 0.42), Color(0.55, 0.58, 0.72), Color(0.85, 0.62, 0.22)]

## The sight shown (a "weapon_sight" CosmeticItem; null or iron sights draws the notch and post).
var item: CosmeticItem:
	set(value):
		item = value
		_refresh()

var _glass: ColorRect
var _material: ShaderMaterial
## The iron sights' notch and post, drawn over the backdrop.
var _front: Control
var _paint := IconPaint.new()
var _time := 0.0


func _init(it: CosmeticItem = null) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material = ShaderMaterial.new()
	_material.shader = load(SHADER)
	_glass = ColorRect.new()
	_glass.material = _material
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_glass)
	_front = Control.new()
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_front.draw.connect(_draw_iron)
	add_child(_front)
	item = it


func _refresh() -> void:
	var optic := WeaponSights.optic_name(item) != ""
	_material.set_shader_parameter("iron", 0.0 if optic else 1.0)
	_material.set_shader_parameter("clock", 0.0)
	_time = 0.0
	_front.queue_redraw()
	set_process(optic and _tier() >= 2)
	if not optic:
		return
	_material.set_shader_parameter("pattern", WeaponSights.pattern_index(item))
	_material.set_shader_parameter("reticle_color", WeaponSights.reticle_color(item))
	_material.set_shader_parameter("accent_color", item.color(1, Color(0.07, 0.71, 0.64)))
	_material.set_shader_parameter("frame_color", BEZELS[_tier()])
	_material.set_shader_parameter("lens_round", 1.0 if bool(WeaponSights.setting(item, "round", false)) else 0.0)
	_material.set_shader_parameter("edge_shadow", float(WeaponSights.setting(item, "edge_shadow", 0.0)))
	_material.set_shader_parameter("extent", float(WeaponSights.setting(item, "preview_scale", 2.6)))


## 0 Common, 1 Rare, 2 Epic, 3 Legendary and above.
func _tier() -> int:
	return mini(int(item.rarity), 3) if item else 0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if Settings.reduce_motion():
		_material.set_shader_parameter("clock", 0.0)
		return
	_time += delta
	_material.set_shader_parameter("clock", _time)


## Iron sights: the rear notch with the front post standing in it, glossy
## steel with glowing dots.
func _draw_iron() -> void:
	if WeaponSights.optic_name(item) != "":
		return
	var p := _paint
	p.begin(_front, false, size * 0.5, minf(size.x, size.y) * 0.5)
	var glow := Color(0.35, 0.95, 1.0)
	var steel := IRON.lightened(0.12)
	var base := 0.55
	p.shape(PackedVector2Array([Vector2(-0.12, base - 0.78), Vector2(0.12, base - 0.78), Vector2(0.15, base + 0.2), Vector2(-0.15, base + 0.2)]), steel.lightened(0.1), 0.8, 0.6)
	var rear := PackedVector2Array([Vector2(-0.95, base + 0.3), Vector2(-0.95, base - 0.5), Vector2(-0.28, base - 0.5), Vector2(-0.28, base - 0.1),
		Vector2(0.28, base - 0.1), Vector2(0.28, base - 0.5), Vector2(0.95, base - 0.5), Vector2(0.95, base + 0.3)])
	p.shape(rear, steel, 0.9, 0.6)
	for side in [-1.0, 1.0]:
		var dot := Vector2(side * 0.6, base - 0.3)
		p.bloom(dot, 0.25, glow, 0.6)
		p.ball(dot, 0.07, glow, 1.0, 0.5, 0.0)
	p.bloom(Vector2(0, base - 0.64), 0.28, glow, 0.7)
	p.ball(Vector2(0, base - 0.64), 0.08, glow, 1.0, 0.5, 0.0)
