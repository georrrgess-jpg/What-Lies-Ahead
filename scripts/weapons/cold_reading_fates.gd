class_name ColdReadingFates
extends RefCounted
## What the Cold Reading's three fated cards do when they land
## (ColdReadingCard calls these; the numbers are ColdReadingMode's):
##
##   sun    a gold flare: SUN_DAMAGE at its heart, falling to SUN_EDGE of it at
##          SUN_RADIUS, on every zombie in sight of the burst, and a burn on
##          each one it leaves standing (FlareFunBurn, quiet and short)
##   moon   every zombie within MOON_RADIUS goes moonstruck (ColdReadingMoonstruck)
##   star   one hard hit (STAR_HEAD times on the head); the card flies on
##
## The effects are a ring on the floor and a quick glow (the Sun's is a
## carnival sun with rays, art/shaders/cold_reading_flare.gdshader), scaled by
## the flashes setting: the zombies stay readable through them.

const FLARE_SHADER := preload("res://art/shaders/cold_reading_flare.gdshader")
const SUN_SOUND := &"crd_sun_burst"
const MOON_SOUND := &"crd_moon_hush"
const STAR_SOUND := &"crd_star_hit"
const EMBERS: Array[Color] = [Color(1.0, 0.86, 0.35), Color(1.0, 0.6, 0.15), Color(1.0, 0.95, 0.7)]
const MOTES: Array[Color] = [Color(0.72, 0.84, 1.0), Color(1.0, 1.0, 1.0), Color(0.5, 0.6, 1.0)]
## Seconds a Star's line hangs in the air.
const LINE_TIME := 0.45
## The Sun's flare: how far its longest rays reach (metres), how long it
## lasts (seconds) and how far it turns in that time (radians).
const FLARE_REACH := 1.9
const FLARE_TIME := 0.34
const FLARE_TURN := 0.5

static var _flare_mesh: QuadMesh
static var _line_mesh: BoxMesh
static var _line_mat: StandardMaterial3D


## The Sun bursts at `at` (`struck` = the zombie the card hit, if any).
static func sun(mode: ColdReadingMode, at: Vector3, dir: Vector3, struck: Zombie) -> void:
	var w := mode.controller
	var level := w.player.get_parent()
	var gold: Color = ColdReadingMode.COLORS[ColdReadingMode.SUN]
	for z in _near(w, at, ColdReadingMode.SUN_RADIUS, struck):
		var k := 1.0 if z == struck else 1.0 - _distance(z, at) / ColdReadingMode.SUN_RADIUS
		var away := z.global_position - at
		away.y = 0.0
		away = away.normalized() if away.length() > 0.05 else dir
		var point := at if z == struck else _chest(z) - away * z.data.capsule_radius * z.data.body_scale
		var killed := w.ring_hit(mode.data, z, point, away, ColdReadingMode.SUN_DAMAGE * lerpf(ColdReadingMode.SUN_EDGE, 1.0, k), false)
		if not killed:
			FlareFunBurn.ignite(z, mode.data, false, ColdReadingMode.SUN_BURN_DPS, ColdReadingMode.SUN_BURN_TIME)
	WeaponFx.flash(level, at, gold, 0.6, 0.14)
	_flare(level, at)
	WeaponFx.shockwave(level, at, gold, ColdReadingMode.SUN_RADIUS)
	WeaponFx.burst(level, at, Vector3.UP, EMBERS, 22, 5.5, 0.5, 0.06, 150.0, Vector3(0, 1.5, 0))
	Sfx.play_at(SUN_SOUND, at, 1.0, randf_range(0.96, 1.04), 13.0)
	if is_instance_valid(w.player):
		w.player.add_shake(clampf(0.3 - w.player.global_position.distance_to(at) * 0.02, 0.04, 0.26))


## The Moon hushes everything round `at` (`struck` = the zombie the card hit, if any).
static func moon(mode: ColdReadingMode, at: Vector3, struck: Zombie) -> void:
	var w := mode.controller
	var level := w.player.get_parent()
	var silver: Color = ColdReadingMode.COLORS[ColdReadingMode.MOON]
	for z in _near(w, at, ColdReadingMode.MOON_RADIUS, struck):
		ColdReadingMoonstruck.cast(z, ColdReadingMode.MOON_TIME, ColdReadingMode.MOON_IMMUNE, ColdReadingMode.MOON_HEAVY_SLOW)
	WeaponFx.flash(level, at, silver, 1.1, 0.3)
	WeaponFx.shockwave(level, at, silver, ColdReadingMode.MOON_RADIUS, 0.8)
	WeaponFx.burst(level, at, Vector3.UP, MOTES, 14, 1.6, 0.9, 0.045, 180.0, Vector3(0, 0.6, 0))
	Sfx.play_at(MOON_SOUND, at, 0.0, 1.0, 13.0)


## The Star strikes `z` and flies on.
static func star(mode: ColdReadingMode, z: Zombie, at: Vector3, dir: Vector3) -> void:
	var head := z.is_head_hit(at)
	mode.controller.ring_hit(mode.data, z, at, dir, ColdReadingMode.STAR_DAMAGE * (ColdReadingMode.STAR_HEAD if head else 1.0), head)
	var level := mode.controller.player.get_parent()
	WeaponFx.flash(level, at, Color.WHITE, 0.5, 0.14)
	WeaponFx.burst(level, at, dir, [Color.WHITE, Color(0.8, 0.9, 1.0)], 8, 6.0, 0.3, 0.035, 40.0, Vector3(0, -2.0, 0))
	Sfx.play_at(STAR_SOUND, at, 0.0, randf_range(0.97, 1.05), 12.0)


## The Sun's flare at `at`: a sun with rays that shoot out, turn a little and fade.
static func _flare(parent: Node, at: Vector3) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	if _flare_mesh == null:
		_flare_mesh = QuadMesh.new()
		_flare_mesh.size = Vector2.ONE * 2.0
	var mat := ShaderMaterial.new()
	mat.shader = FLARE_SHADER
	mat.set_shader_parameter("strength", Settings.flash_scale())
	mat.set_shader_parameter("spin", randf() * TAU)
	var flare := MeshInstance3D.new()
	flare.mesh = _flare_mesh
	flare.material_override = mat
	flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(flare)
	flare.global_position = at
	flare.scale = Vector3.ONE * FLARE_REACH
	var turn := 0.0 if Settings.reduce_motion() else FLARE_TURN
	var from: float = mat.get_shader_parameter("spin")
	var tw := flare.create_tween().set_parallel(true)
	tw.tween_method(func(k: float) -> void: mat.set_shader_parameter("age", k), 0.0, 1.0, FLARE_TIME)
	tw.tween_method(func(k: float) -> void: mat.set_shader_parameter("spin", k), from, from + turn, FLARE_TIME)
	tw.chain().tween_callback(flare.queue_free)


## The white line a Star leaves from `from` to `to`: it thins out and fades.
static func star_line(parent: Node, from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	if parent == null or not parent.is_inside_tree() or length < 0.5:
		return
	if _line_mesh == null:
		_line_mesh = BoxMesh.new()
		_line_mesh.size = Vector3.ONE
		_line_mat = StandardMaterial3D.new()
		_line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_line_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_line_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_line_mat.albedo_color = Color(0.9, 0.95, 1.0, 0.5)
	var line := MeshInstance3D.new()
	line.mesh = _line_mesh
	line.material_override = _line_mat
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(line)
	var dir := (to - from) / length
	var b := Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT)
	# It starts a little way out, so it never hangs across the viewmodel.
	var start := minf(1.2, length * 0.3)
	line.global_transform = Transform3D(b.scaled_local(Vector3(0.022, 0.022, length - start)), from + dir * (start + (length - start) * 0.5))
	var tw := line.create_tween().set_parallel(true)
	tw.tween_property(line, "scale:x", 0.002, LINE_TIME).set_ease(Tween.EASE_IN)
	tw.tween_property(line, "scale:y", 0.002, LINE_TIME).set_ease(Tween.EASE_IN)
	tw.tween_property(line, "transparency", 1.0, LINE_TIME)
	tw.chain().tween_callback(line.queue_free)


## Every living zombie within `radius` of `at` that the burst can see (scenery
## shields the rest), and `struck` whatever the distance.
static func _near(w: WeaponController, at: Vector3, radius: float, struck: Zombie) -> Array[Zombie]:
	var out: Array[Zombie] = []
	var space := w.player.get_world_3d().direct_space_state
	for node in w.get_tree().get_nodes_in_group("zombies"):
		var z := node as Zombie
		if z == null or z.is_dead():
			continue
		if z != struck:
			if _distance(z, at) > radius:
				continue
			var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.2, _chest(z), WeaponController.MASK_WORLD)
			if not space.intersect_ray(query).is_empty():
				continue
		out.append(z)
	return out


static func _chest(z: Zombie) -> Vector3:
	return z.global_position + Vector3.UP * 1.05 * z.data.body_scale


## How far `at` is from `z` (its chest or its shins, whichever is nearer).
static func _distance(z: Zombie, at: Vector3) -> float:
	return minf(at.distance_to(_chest(z)), at.distance_to(z.global_position + Vector3.UP * 0.4))
