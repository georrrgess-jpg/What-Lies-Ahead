class_name KaleidoscopeMarble
extends Node3D
## One heavy glass marble of the Kaleidoscope (scripts/weapons/modes/kaleidoscope_mode.gd).
##
## It flies at WeaponData.projectile_speed with a slight drop
## (projectile_gravity), spinning, and trails three strands of coloured light
## that coil round its path like light split through a prism (STRANDS,
## widening and fading to the tail). It shatters on the first zombie or
## scenery it meets, or at the end of its fuse (projectile_fuse):
##
##   direct  the zombie it struck takes damage + direct_hit_bonus (the bonus
##           times headshot_multiplier on the head)
##   nova    every other zombie within splash_radius of the burst, in sight
##           of it, takes damage falling off to splash_edge_scale at the rim,
##           and is pushed out (splash_push)
##   shards  SHARDS prismatic shards fan out round the burst and ricochet
##           once (KaleidoscopeShard)
##
## The burst itself is drawn by KaleidoscopeNova. Hits go through the
## WeaponController like any shot (confirms, statuses, heavy and boss scales).

const MASK_WORLD := 1
const MASK_ENEMIES := 4
## Radius of the drawn marble (m), and its spin (rad/s).
const RADIUS := 0.075
const SPIN := 14.0
## Trail: history points, strands round the path, their coil (radians per
## metre flown) and radius at the marble and at the tail, the width at the
## marble, and the opacity.
const TRAIL := 22
const STRANDS := 3
const COIL := 5.0
const COIL_RADIUS := Vector2(0.02, 0.17)
const STRAND_WIDTH := Vector2(0.05, 0.02)
const STRAND_ALPHA := 0.85
## Near the camera the marble is drawn smaller and without its trail.
const NEAR_EYE := 1.6
const SHATTER_SOUND := &"kd_shatter"
const NOVA_SOUND := &"kd_nova"
## How far the direct zombie's own body may stand off the burst point to
## count as in the nova (on top of splash_radius).
const BODY_REACH := 0.4
const SHARDS := 6
const SHADER := "res://art/shaders/kaleidoscope_marble.gdshader"

var weapon: WeaponData
var controller: WeaponController
var velocity := Vector3.ZERO
var _age := 0.0
var _flown := 0.0
var _ball: MeshInstance3D
var _trail: MeshInstance3D
var _trail_mesh: ImmediateMesh
var _history := PackedVector3Array()
var _laid := PackedFloat32Array()
var _query: PhysicsRayQueryParameters3D
var _cast_from := Vector3.ZERO
var _spin_axis := Vector3.RIGHT
var _hue := 0.0

static var _mesh: SphereMesh
static var _material: ShaderMaterial


## Fires a marble of `w` from `from` along `dir`; its first step is cast from
## `eye` (so a zombie right at the muzzle is struck).
static func launch(parent: Node, from: Vector3, dir: Vector3, eye: Vector3, w: WeaponData, owner_controller: WeaponController) -> KaleidoscopeMarble:
	var m := KaleidoscopeMarble.new()
	m.weapon = w
	m.controller = owner_controller
	m.velocity = dir.normalized() * w.projectile_speed
	m._cast_from = eye
	parent.add_child(m)
	m.global_position = from
	return m


func _ready() -> void:
	if _mesh == null:
		_mesh = SphereMesh.new()
		_mesh.radius = 1.0
		_mesh.height = 2.0
		_mesh.radial_segments = 20
		_mesh.rings = 10
		_material = ShaderMaterial.new()
		_material.shader = load(SHADER)
	_ball = MeshInstance3D.new()
	_ball.mesh = _mesh
	_ball.material_override = _material
	_ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ball.scale = Vector3.ONE * RADIUS
	add_child(_ball)
	_trail_mesh = ImmediateMesh.new()
	_trail = MeshInstance3D.new()
	_trail.mesh = _trail_mesh
	_trail.top_level = true
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_trail)
	_trail.global_transform = Transform3D.IDENTITY
	_query = PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.FORWARD, MASK_WORLD | MASK_ENEMIES)
	_query.exclude = [controller.player.get_rid()]
	_spin_axis = velocity.cross(Vector3.UP).normalized() if velocity.cross(Vector3.UP).length() > 0.01 else Vector3.RIGHT
	_hue = randf()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(controller) or not is_instance_valid(controller.player):
		queue_free()
		return
	_age += delta
	if _age >= weapon.projectile_fuse:
		_shatter(global_position, Vector3.UP, null)
		return
	velocity.y -= weapon.projectile_gravity * delta
	var from := global_position
	var to := from + velocity * delta
	_query.from = from if _age > delta else _cast_from
	_query.to = to
	var hit := get_world_3d().direct_space_state.intersect_ray(_query)
	if not hit.is_empty():
		var z := hit["collider"] as Zombie
		_shatter(hit["position"], hit["normal"] if z == null else -velocity.normalized(), z if z and not z.is_dead() else null)
		return
	_flown += from.distance_to(to)
	global_position = to


func _process(delta: float) -> void:
	_ball.rotate(_spin_axis, SPIN * delta)
	var cam := get_viewport().get_camera_3d()
	var near := clampf(cam.global_position.distance_to(global_position) / NEAR_EYE, 0.25, 1.0) if cam else 1.0
	_ball.scale = Vector3.ONE * RADIUS * near
	_draw_trail(cam, near < 0.7)


# --- the shatter ----------------------------------------------------------------

## Shatters at `at`: the direct hit on `struck`, the nova on the zombies round
## it, the shards, and the burst's light and sound.
func _shatter(at: Vector3, normal: Vector3, struck: Zombie) -> void:
	var level := get_parent()
	var dir := velocity.normalized() if velocity.length() > 0.1 else Vector3.FORWARD
	if struck:
		var head := struck.is_head_hit(at, at - dir * 0.6)
		var bonus := weapon.direct_hit_bonus * (weapon.headshot_multiplier if head else 1.0)
		controller.ring_hit(weapon, struck, at, dir, weapon.damage + bonus, head)
	# The burst sits a little off what it struck, so the nova clears the surface.
	var burst := at + normal * 0.12
	_nova(burst, struck, dir)
	KaleidoscopeNova.spawn(level, burst, weapon.splash_radius)
	KaleidoscopeShard.fan(level, burst, normal, struck, SHARDS, weapon, controller, _hue)
	Sfx.play_at(SHATTER_SOUND, at, 1.0, randf_range(0.95, 1.06), 16.0)
	Sfx.play_at(NOVA_SOUND, at, -2.0, randf_range(0.97, 1.04), 18.0)
	var p := controller.player
	if is_instance_valid(p):
		p.add_shake(clampf(0.4 - p.global_position.distance_to(at) * 0.025, 0.05, 0.3))
	queue_free()


## The nova's splash: falloff to the rim, scenery shields, the direct target excluded.
func _nova(at: Vector3, struck: Zombie, dir: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	var r := maxf(0.1, weapon.splash_radius)
	for node in get_tree().get_nodes_in_group("zombies"):
		var z := node as Zombie
		if z == null or z == struck or z.is_dead():
			continue
		var chest := z.global_position + Vector3.UP * 1.05 * z.data.body_scale
		var d := minf(at.distance_to(chest), at.distance_to(z.global_position + Vector3.UP * 0.4))
		d = maxf(0.0, d - BODY_REACH * z.data.body_scale)
		if d > r:
			continue
		var q := PhysicsRayQueryParameters3D.create(at, chest, MASK_WORLD)
		if not space.intersect_ray(q).is_empty():
			continue
		var k := 1.0 - d / r
		var away := z.global_position - at
		away.y = 0.0
		var push := away.normalized() if away.length() > 0.05 else dir
		controller.melee_hit(weapon, z, chest, push, weapon.damage * lerpf(weapon.splash_edge_scale, 1.0, k), weapon.splash_push * (0.4 + 0.6 * k))


# --- drawing --------------------------------------------------------------------

## Three strands of the spectrum coiling round the marble's path.
func _draw_trail(cam: Camera3D, hidden: bool) -> void:
	if _history.is_empty() or hidden:
		_history.resize(TRAIL)
		_history.fill(global_position)
		_laid.resize(TRAIL)
		_laid.fill(_flown)
	for i in range(TRAIL - 1, 0, -1):
		_history[i] = _history[i - 1]
		_laid[i] = _laid[i - 1]
	_history[0] = global_position
	_laid[0] = _flown
	_trail_mesh.clear_surfaces()
	if cam == null or hidden:
		return
	var eye := cam.global_position
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, WeaponFx.ribbon_material())
	for s in STRANDS:
		_strand(eye, s)
	_trail_mesh.surface_end()


func _strand(eye: Vector3, s: int) -> void:
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var prev_c := Color()
	var prev_p := Vector3.ZERO
	var phase := TAU * s / STRANDS
	for i in TRAIL - 1:
		var a := _history[i]
		var b := _history[i + 1]
		var along := (a - b).normalized() if a.distance_squared_to(b) > 0.000001 else velocity.normalized()
		var side := along.cross(Vector3.UP)
		side = side.normalized() if side.length_squared() > 0.0025 else Vector3.RIGHT
		var up := side.cross(along).normalized()
		var f := float(i) / float(TRAIL - 2)
		var turn := _laid[i] * COIL + phase
		var p := a + (side * cos(turn) + up * sin(turn)) * lerpf(COIL_RADIUS.x, COIL_RADIUS.y, sqrt(f))
		var tangent := (p - prev_p).normalized() if i > 0 else along
		var width := lerpf(STRAND_WIDTH.x, STRAND_WIDTH.y, f)
		var half := tangent.cross(eye - p).normalized() * width * 0.5
		var c := _spectrum(_hue + float(s) / STRANDS + f * 0.35)
		c.a = STRAND_ALPHA * pow(1.0 - f, 1.3)
		var l := p - half
		var r := p + half
		if i > 0:
			_vert(prev_l, 0.0, prev_c)
			_vert(prev_r, 1.0, prev_c)
			_vert(r, 1.0, c)
			_vert(prev_l, 0.0, prev_c)
			_vert(r, 1.0, c)
			_vert(l, 0.0, c)
		prev_l = l
		prev_r = r
		prev_c = c
		prev_p = p


func _vert(at: Vector3, v: float, color: Color) -> void:
	_trail_mesh.surface_set_color(color)
	_trail_mesh.surface_set_uv(Vector2(0.0, v))
	_trail_mesh.surface_add_vertex(at)


## A bright colour `h` (0-1, wrapping) round the spectrum.
static func _spectrum(h: float) -> Color:
	return Color.from_hsv(fposmod(h, 1.0), 0.75, 1.0)
