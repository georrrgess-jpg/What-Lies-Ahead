class_name LoopDeLoopArc
extends Node3D
## A Loop-de-Loop Loop Round in flight (LoopDeLoopMode): from where the round
## struck it swerves out toward its target's side and swoops up and over in
## an upright loop-the-loop across the shot, face on to the shooter (LOOP_RADIUS), then dives down a curve into its target, a
## bright hot-pink streak with a white-hot head and a fading neon trail. On
## arrival it hits the target for its damage (WeaponController.ring_hit, no
## headshot) with a neon spark burst and a flash. The dive follows the target
## if it moves; if the target is gone (or there was none) the round finishes
## its loop and fizzles in a pop of sparks.

## Metres a second along the path, and the loop's radius.
const SPEED := 17.0
const LOOP_RADIUS := 0.95
## How high the dive's curve rises over the straight line to the target (share of its length, capped).
const ARCH := 0.22
const ARCH_MAX := 1.6
## Trail length behind the head (m), its widths, and the seconds it fades after arrival.
const TRAIL := 3.6
const WIDTH := 0.2
const CORE_WIDTH := 0.05
const FADE := 0.18
const PINK := Color(1.0, 0.24, 0.72)
const CYAN := Color(0.3, 0.95, 1.0)
const CORE := Color(1.0, 0.92, 1.0)
const SPARKS := [Color(1.0, 0.24, 0.72), Color(0.3, 0.95, 1.0), Color(1.0, 0.95, 0.6), Color(1.0, 1.0, 1.0)]
const HIT_SOUND := &"ld_loop_hit"
const FIZZLE_SOUND := &"ld_fizzle"
const SAMPLES := 44

static var _head_mesh: SphereMesh
static var _head_mat: StandardMaterial3D

var _controller: WeaponController
var _weapon: WeaponData
var _target: Zombie
var _damage := 0.0
var _points := PackedVector3Array()
var _along := PackedFloat32Array()
var _aim_at := Vector3.ZERO
var _dive_from := 0
var _s := 0.0
var _fade := -1.0
var _im: ImmediateMesh
var _trail: MeshInstance3D
var _head: MeshInstance3D


## A chest-height point on `z`, where a Loop Round aims.
static func chest(z: Zombie) -> Vector3:
	return z.global_position + Vector3.UP * 1.05 * z.data.body_scale


## Flies a Loop Round from `from` (where it struck, travelling along `dir`)
## into `target` (null: it loops and fizzles) for `damage_scale` times the
## weapon's damage.
static func launch(controller: WeaponController, weapon: WeaponData, from: Vector3, dir: Vector3, target: Zombie, damage_scale: float) -> void:
	var level := controller.player.get_parent()
	if level == null or not level.is_inside_tree():
		return
	var a := LoopDeLoopArc.new()
	a._controller = controller
	a._weapon = weapon
	a._target = target
	a._damage = weapon.damage * damage_scale
	level.add_child(a)
	a._build(from, dir)


func _build(from: Vector3, dir: Vector3) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	var end := chest(_target) if _target else from + flat.normalized() * 3.0 + Vector3.UP * 0.4
	var toward := Vector3(end.x - from.x, 0.0, end.z - from.z)
	# The loop turns in the upright plane across the shot (so the shooter sees
	# it face on), heading off to the target's side first.
	var across := flat.cross(Vector3.UP).normalized() if flat.length() > 0.2 else Vector3.RIGHT
	var h := across if across.dot(toward) >= 0.0 else -across
	var c := from + Vector3.UP * LOOP_RADIUS
	var loop_n := SAMPLES / 2
	for i in loop_n + 1:
		var th := TAU * i / loop_n
		_points.append(c + h * LOOP_RADIUS * sin(th) - Vector3.UP * LOOP_RADIUS * cos(th))
	_dive_from = _points.size() - 1
	# The dive: a curve that leaves the loop's foot along h and arches into the target.
	var span := from.distance_to(end)
	var lift := minf(ARCH_MAX, span * ARCH)
	var p1 := from + h * span * 0.35 + Vector3.UP * lift
	var p2 := end + Vector3.UP * lift * 0.6
	for i in range(1, SAMPLES - loop_n + 1):
		var t := float(i) / (SAMPLES - loop_n)
		_points.append(_bezier(from, p1, p2, end, t))
	_aim_at = end
	_measure()
	_im = ImmediateMesh.new()
	_trail = MeshInstance3D.new()
	_trail.mesh = _im
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail.top_level = true
	add_child(_trail)
	_trail.global_transform = Transform3D.IDENTITY
	_head = MeshInstance3D.new()
	_head.mesh = _head_shape()
	_head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_head)
	_head.global_position = from


func _process(delta: float) -> void:
	if _fade >= 0.0:
		_fade += delta
		_paint(1.0 - _fade / FADE)
		if _fade >= FADE:
			queue_free()
		return
	_follow()
	_s += SPEED * delta
	var total := _along[_along.size() - 1]
	if _s >= total:
		_s = total
		_arrive()
		return
	_head.global_position = _at(_s)
	_paint(1.0)


## The dive bends onto where the target is now (more as it nears it).
func _follow() -> void:
	if _target == null or not is_instance_valid(_target) or _target.is_dead():
		return
	var now := chest(_target)
	var moved := now - _aim_at
	if moved.length() < 0.02:
		return
	var n := _points.size() - 1 - _dive_from
	for i in range(1, n + 1):
		var k := float(i) / n
		_points[_dive_from + i] += moved * k * k
	_aim_at = now
	_measure()


func _arrive() -> void:
	var at := _points[_points.size() - 1]
	var level := get_parent()
	_head.visible = false
	_fade = 0.0
	if _target and is_instance_valid(_target) and not _target.is_dead() and is_instance_valid(_controller):
		var dir := (_points[_points.size() - 1] - _points[_points.size() - 2]).normalized()
		_controller.ring_hit(_weapon, _target, at, dir, _damage, false)
		WeaponFx.burst(level, at, -dir, SPARKS, 16, 5.0, 0.45, 0.04, 120.0, Vector3(0, -6.0, 0))
		WeaponFx.flash(level, at, PINK, 0.7, 0.14)
		Sfx.play_at(HIT_SOUND, at, -2.0, randf_range(0.95, 1.06))
	else:
		WeaponFx.burst(level, at, Vector3.UP, SPARKS, 10, 3.0, 0.35, 0.03, 160.0, Vector3(0, -6.0, 0))
		Sfx.play_at(FIZZLE_SOUND, at, -6.0, randf_range(0.95, 1.06))


## The trail: the last TRAIL metres of path behind the head, a wide pink
## ribbon fading to cyan at its tail with a thin white core.
func _paint(alpha: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	var pts := PackedVector3Array()
	var s0 := maxf(0.0, _s - TRAIL)
	var steps := 14
	for i in steps + 1:
		pts.append(_at(lerpf(s0, _s, float(i) / steps)))
	WeaponFx.begin_ribbons(_im, WeaponFx.ribbon_material(2.0, 0.0))
	var half := PackedVector3Array(pts.slice(0, steps / 2 + 1))
	WeaponFx.add_ribbon(_im, half, WIDTH * 0.7, Color(CYAN, 0.35 * alpha), eye)
	WeaponFx.add_ribbon(_im, pts, WIDTH, Color(PINK, 0.85 * alpha), eye)
	WeaponFx.add_ribbon(_im, PackedVector3Array(pts.slice(steps / 2)), CORE_WIDTH, Color(CORE, alpha), eye)
	WeaponFx.end_ribbons(_im)


## The point `s` metres along the path.
func _at(s: float) -> Vector3:
	for i in range(1, _along.size()):
		if _along[i] >= s:
			var seg := _along[i] - _along[i - 1]
			var k := (s - _along[i - 1]) / seg if seg > 0.0001 else 1.0
			return _points[i - 1].lerp(_points[i], k)
	return _points[_points.size() - 1]


func _measure() -> void:
	_along.resize(_points.size())
	_along[0] = 0.0
	for i in range(1, _points.size()):
		_along[i] = _along[i - 1] + _points[i].distance_to(_points[i - 1])


static func _bezier(a: Vector3, b: Vector3, c: Vector3, d: Vector3, t: float) -> Vector3:
	var u := 1.0 - t
	return a * u * u * u + b * 3.0 * u * u * t + c * 3.0 * u * t * t + d * t * t * t


## The round's head: a small white-hot additive ball.
static func _head_shape() -> SphereMesh:
	if _head_mesh == null:
		_head_mesh = SphereMesh.new()
		_head_mesh.radius = 0.07
		_head_mesh.height = 0.14
		_head_mesh.radial_segments = 10
		_head_mesh.rings = 6
		_head_mat = StandardMaterial3D.new()
		_head_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_head_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_head_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_head_mat.albedo_color = Color(CORE, 0.95)
		_head_mesh.material = _head_mat
	return _head_mesh
