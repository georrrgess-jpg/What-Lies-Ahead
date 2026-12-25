class_name StringTheoryFx
extends RefCounted
## The String Theory's crack (scripts/weapons/modes/string_theory_mode.gd): a
## flashbulb pop at the tip, a ring of light racing out of it, sparks in the
## lamp colours and a puff of glass. The heavy's crack is bigger and sets two
## more pops off back along the cord. Short, bright and non-gory; the flash and
## the ring dim with Settings.flash_scale().

## The festoon's lamp colours (tip first: warm white, red, yellow, green, blue).
const LAMPS := [Color(1.0, 0.9, 0.66), Color(1.0, 0.17, 0.15), Color(1.0, 0.74, 0.1), Color(0.16, 0.9, 0.36), Color(0.2, 0.5, 1.0)]
const GLASS := [Color(1, 1, 1), Color(1.0, 0.96, 0.82), Color(0.82, 0.92, 1.0)]
const FLASH := Color(1.0, 0.93, 0.7)
const RING := Color(1.0, 0.88, 0.5)
## The heavy's two smaller pops: seconds between them, and metres back along the cord each one is.
const POP_GAP := 0.075
const POP_BACK := 1.0
## Radius (m) of the ring the heavy's crack throws along the floor (StringTheoryMode.POP_RADIUS).
const POP_RING := 2.2
## Seconds the ring takes to race out and fade.
const RING_TIME := 0.24

static var _ring_material: StandardMaterial3D
static var _quad: QuadMesh


## The crack at `at`, seen from `toward` (unit, to the player). `on_zombie`
## false is the crack in the air: the same, smaller.
static func crack(parent: Node, at: Vector3, toward: Vector3, heavy: bool, on_zombie: bool) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var k := 1.0 if on_zombie else 0.55
	WeaponFx.flash(parent, at, FLASH, (0.55 if heavy else 0.36) * k, 0.12)
	ring(parent, at, (1.5 if heavy else 0.9) * k)
	WeaponFx.burst(parent, at, toward, LAMPS, ((18 if heavy else 11) if on_zombie else 5), 5.0, 0.34, 0.04, 85.0)
	WeaponFx.burst(parent, at, Vector3.UP, GLASS, 8 if on_zombie else 4, 2.6, 0.5, 0.022, 70.0, Vector3(0, -7.0, 0))
	if on_zombie:
		WeaponFx.smoke(parent, at, FLASH, 0.5 if heavy else 0.36, 3)
	if not heavy:
		return
	WeaponFx.shockwave(parent, at, RING, POP_RING, 0.8)
	var back := Vector3(toward.x, 0.0, toward.z) * POP_BACK
	for i in 2:
		var timer := parent.get_tree().create_timer(POP_GAP * (i + 1))
		timer.timeout.connect(pop.bind(parent, at + back * (i + 1), toward))


## One of the heavy's smaller pops back along the cord.
static func pop(parent: Node, at: Vector3, toward: Vector3) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	WeaponFx.flash(parent, at, FLASH, 0.26, 0.1)
	ring(parent, at, 0.5)
	WeaponFx.burst(parent, at, toward, LAMPS, 5, 3.6, 0.3, 0.032, 85.0)


## A ring of light that faces the camera, racing out to `radius` metres from `at`.
static func ring(parent: Node, at: Vector3, radius: float) -> void:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2.ONE * 2.0
	# Its own copy of the material: each ring fades by itself.
	var m := _material().duplicate() as StandardMaterial3D
	m.albedo_color = Color(RING, 0.9 * Settings.flash_scale())
	var r := MeshInstance3D.new()
	r.mesh = _quad
	r.material_override = m
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(r)
	r.global_position = at
	r.scale = Vector3.ONE * radius * 0.2
	var tw := r.create_tween().set_parallel(true)
	tw.tween_property(r, "scale", Vector3.ONE * radius, RING_TIME).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, RING_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(r.queue_free)


## The ring's material: an additive, camera-facing band of light.
static func _material() -> StandardMaterial3D:
	if _ring_material != null:
		return _ring_material
	var n := 96
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := ((Vector2(x, y) + Vector2(0.5, 0.5)) / n * 2.0 - Vector2.ONE).length()
			var band := clampf(1.0 - absf(d - 0.82) / 0.13, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, band * band))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.albedo_color = RING
	_ring_material = m
	return m
