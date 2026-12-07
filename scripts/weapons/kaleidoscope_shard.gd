class_name KaleidoscopeShard
extends Node3D
## A prismatic glass shard thrown out of a Kaleidoscope marble's burst
## (KaleidoscopeMarble). A burst fans SHARDS of them round itself, each in
## its own colour of the spectrum: a shard takes the nearest zombie inside
## its slice of the fan (SEEK_RANGE, in sight), or flies straight out along
## its slice, a little up. It ricochets once off scenery (bending toward a
## zombie near its new path) and breaks on the first zombie it touches for
## DAMAGE (RICOCHET_BONUS more after its ricochet), or at RANGE. The zombie
## the marble struck is left to the marble. Hits go through
## WeaponController.ring_hit; no headshots.

const MASK_WORLD := 1
const MASK_ENEMIES := 4
const SPEED := 24.0
const RANGE := 11.0
const DAMAGE := 22.0
const RICOCHET_BONUS := 0.25
const SEEK_RANGE := 8.0
## How far up a shard with no zombie in its slice is thrown (radians).
const LIFT := 0.12
## A ricochet bends toward a zombie inside this cone (degrees) and range (m).
const BEND_CONE := 35.0
const BEND_RANGE := 8.0
## Touching distance to a zombie (m).
const REACH := 0.18
const TRAIL := 7
const WIDTH := 0.045
const GLINT_SOUND := &"kd_glint"
## Shard colours are snapped to this step round the spectrum (one material each).
const HUE_STEP := 1.0 / 12.0

var weapon: WeaponData
var controller: WeaponController
var velocity := Vector3.ZERO
var color := Color.WHITE
var _skip: Zombie
var _travelled := 0.0
var _ricochets := 0
var _body: MeshInstance3D
var _trail: MeshInstance3D
var _trail_mesh: ImmediateMesh
var _history := PackedVector3Array()
var _query: PhysicsRayQueryParameters3D

static var _mesh: PrismMesh
static var _mats := {}


## Throws `count` shards out of a burst at `at` (scenery `normal`, the
## `struck` zombie left out), coloured round the spectrum from `hue`.
static func fan(parent: Node, at: Vector3, normal: Vector3, struck: Zombie, count: int, w: WeaponData, owner: WeaponController, hue: float) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var tree := parent.get_tree()
	var phase := randf() * TAU
	var taken: Array[Zombie] = []
	if struck:
		taken.append(struck)
	var space := (parent as Node3D).get_world_3d().direct_space_state
	for i in count:
		var a := phase + TAU * i / count
		var out := Vector3(cos(a), 0.0, sin(a))
		var target := _pick(tree, space, at, out, TAU / count, taken)
		var dir: Vector3
		if target:
			taken.append(target)
			dir = (_chest(target) - at).normalized()
		else:
			dir = (out + Vector3.UP * LIFT).normalized()
			# Off a wall, the slices facing into it bounce straight back out.
			if normal.dot(Vector3.UP) < 0.7 and dir.dot(normal) < 0.0:
				dir = dir.bounce(normal).normalized()
		var s := KaleidoscopeShard.new()
		s.weapon = w
		s.controller = owner
		s.velocity = dir * SPEED
		s.color = Color.from_hsv(fposmod(snappedf(hue + float(i) / count, HUE_STEP), 1.0), 0.7, 1.0)
		s._skip = struck
		parent.add_child(s)
		s.global_position = at


## The nearest live zombie inside the slice `width` radians wide round `out`,
## within SEEK_RANGE and in sight of `at`.
static func _pick(tree: SceneTree, space: PhysicsDirectSpaceState3D, at: Vector3, out: Vector3, width: float, taken: Array[Zombie]) -> Zombie:
	var best: Zombie = null
	var best_d := SEEK_RANGE
	for node in tree.get_nodes_in_group("zombies"):
		var z := node as Zombie
		if z == null or z.is_dead() or taken.has(z):
			continue
		var to := _chest(z) - at
		var flat := Vector3(to.x, 0.0, to.z)
		if flat.length() < 0.05 or to.length() > best_d:
			continue
		if flat.normalized().angle_to(out) > width * 0.5:
			continue
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(at, _chest(z), MASK_WORLD)).is_empty():
			continue
		best = z
		best_d = to.length()
	return best


static func _chest(z: Zombie) -> Vector3:
	return z.global_position + Vector3.UP * 1.05 * z.data.body_scale


func _ready() -> void:
	if _mesh == null:
		_mesh = PrismMesh.new()
		_mesh.size = Vector3(0.05, 0.16, 0.03)
	_body = MeshInstance3D.new()
	_body.mesh = _mesh
	_body.material_override = _material(color)
	_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_body)
	_trail_mesh = ImmediateMesh.new()
	_trail = MeshInstance3D.new()
	_trail.mesh = _trail_mesh
	_trail.top_level = true
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_trail)
	_trail.global_transform = Transform3D.IDENTITY
	_query = PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.FORWARD, MASK_WORLD | MASK_ENEMIES)
	_query.exclude = [controller.player.get_rid()]


func _physics_process(delta: float) -> void:
	if not is_instance_valid(controller) or not is_instance_valid(controller.player):
		queue_free()
		return
	var from := global_position
	var to := from + velocity * delta
	_query.from = from
	_query.to = to + velocity.normalized() * REACH
	var hit := get_world_3d().direct_space_state.intersect_ray(_query)
	if not hit.is_empty():
		var z := hit["collider"] as Zombie
		if z:
			if z != _skip and not z.is_dead():
				controller.ring_hit(weapon, z, hit["position"], velocity.normalized(), DAMAGE * (1.0 + RICOCHET_BONUS * _ricochets), false)
				_break(hit["position"])
				return
			# The marble's own zombie: pass through it.
			var skip := _query.exclude
			skip.append(z.get_rid())
			_query.exclude = skip
		elif _ricochets < 1:
			_ricochet(hit["position"], hit["normal"])
			return
		else:
			_break(hit["position"])
			return
	_travelled += from.distance_to(to)
	global_position = to
	if _travelled >= RANGE:
		_break(to)


func _process(_delta: float) -> void:
	if velocity.length() > 0.1:
		var dir := velocity.normalized()
		var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
		# The prism's point (+Y) leads.
		_body.global_transform = Transform3D(Basis.looking_at(dir, up) * Basis(Vector3.RIGHT, -PI * 0.5), global_position)
	_draw_trail()


func _ricochet(at: Vector3, normal: Vector3) -> void:
	_ricochets += 1
	var dir := velocity.normalized().bounce(normal).normalized()
	dir = _bend(at, dir)
	velocity = dir * SPEED
	global_position = at + normal * 0.05
	Sfx.play_at(GLINT_SOUND, at, -8.0, randf_range(1.0, 1.25), 10.0)
	WeaponFx.burst(get_parent(), at, normal, [color, Color.WHITE], 4, 2.5, 0.2, 0.025, 70.0)


## Bends a ricochet toward the zombie nearest its new path (BEND_CONE, BEND_RANGE).
func _bend(at: Vector3, dir: Vector3) -> Vector3:
	var best := dir
	var best_angle := deg_to_rad(BEND_CONE)
	for node in get_tree().get_nodes_in_group("zombies"):
		var z := node as Zombie
		if z == null or z.is_dead() or z == _skip:
			continue
		var to := _chest(z) - at
		if to.length() > BEND_RANGE:
			continue
		var angle := dir.angle_to(to)
		if angle < best_angle:
			best = to.normalized()
			best_angle = angle
	return best


func _break(at: Vector3) -> void:
	WeaponFx.burst(get_parent(), at, -velocity.normalized(), [color, Color.WHITE, color.lightened(0.4)], 6, 2.5, 0.25, 0.03, 120.0)
	queue_free()


func _draw_trail() -> void:
	if _history.is_empty():
		_history.resize(TRAIL)
		_history.fill(global_position)
	for i in range(TRAIL - 1, 0, -1):
		_history[i] = _history[i - 1]
	_history[0] = global_position
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	WeaponFx.begin_ribbons(_trail_mesh, WeaponFx.ribbon_material())
	var c := color
	c.a = 0.75
	WeaponFx.add_ribbon(_trail_mesh, _history, WIDTH, c, cam.global_position)
	WeaponFx.end_ribbons(_trail_mesh)


## An unshaded, glowing glass material per shard colour.
static func _material(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c.lerp(Color.WHITE, 0.35)
		_mats[key] = m
	return _mats[key]
